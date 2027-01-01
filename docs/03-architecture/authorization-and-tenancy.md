# Authorization and tenancy

Goal: a user of school A can never read or write school B data (FR-SCH-003, AT-001), and a role can do only what [the permission matrix](../02-requirements/roles-and-permissions.md#4-permission-matrix) allows, even if the browser is replaced by a hand-written HTTP client (NFR-SEC-002). Decision record: [ADR-0007](../decisions/0007-tenant-isolation.md).

## 1. Where the checks live

| Layer | Job | Can it be the only check? |
|-------|-----|---------------------------|
| Database: RLS policies, constraints, workflow functions | The real authorization. Tenant boundary, role, scope, state, no self-review | Yes |
| Server functions (Edge Functions) | Only for actions the database cannot do. They re-check the caller before using a privileged key | No. They must call a database check first |
| Web app | Hides buttons and menus the role cannot use. Validates input early for speed | Never |

The source relied on RLS plus many definer helpers, with policy bugs (for example `for all` on the timetable for the academic role). This design keeps RLS but adds rules that prevent the classes of error found in the source ([section 6](#6-security-definer-rules-and-pitfalls)).

## 2. Tenant key on every row

Every table that belongs to a school has `school_id uuid not null references schools(id)`. Only these tables have no `school_id`: `schools` itself (its `id` is the tenant), the platform admin list, lookup tables with no school data (`review_chains`), and person-scoped tables that belong to a person and not to one school (`profiles`, `profile_contacts`, `recovery_codes`, `device_tokens`). The data section lists them in [04-data/README.md](../04-data/README.md) section 2.

### Composite keys carry the tenant

Tenant isolation fails quietly when a child row points at a parent in another school. The source had this problem with `attendance` (primary key `stream_id, day`) and the child `absent_students` (foreign key `school_id, stream_id, day`). The design fixes it as a rule:

1. Every parent table has `unique (school_id, id)` in addition to the primary key `id`.
2. Every child table references the parent with a **composite** foreign key `(school_id, parent_id) references parent (school_id, id)`.
3. A child can therefore never belong to a different school than its parent, even if a policy is wrong.

Example, working names:

```text
streams(id pk, school_id, level_id, ..., unique (school_id, id))
attendance_sessions(id pk, school_id, stream_id, day, ...,
    unique (school_id, id),
    unique (school_id, stream_id, day),                       -- BR-010
    foreign key (school_id, stream_id) references streams (school_id, id))
attendance_marks(school_id, session_id, revision_no, student_id, status, ...,
    foreign key (school_id, session_id) references attendance_sessions (school_id, id),
    foreign key (school_id, student_id) references students (school_id, id))
```

## 3. Resolving who the caller is and what they may do

### Identity comes from the session, never from arguments

Helper functions read `auth.uid()` (the signed-in user). No policy or function accepts a user id or school id as proof of identity. A `school_id` argument is allowed only as a **selector** ("which of my schools do I mean") and is always checked against the caller's memberships.

### Roles are read from tables, not from the token

| Approach | Problem | Decision |
|----------|---------|----------|
| Put roles in the JWT (custom claim) | A token lives up to its expiry. A suspended user or a removed role stays effective until then. Mismatch with "revocation takes effect within 5 minutes" (NFR-SEC-010) and with role scopes that change daily (duty roster, delegations) | Not used for authorization |
| Read `role_assignments` in each policy | Always current. Costs a lookup per statement | **Chosen**. Mitigated by an index and by wrapping helper calls as `(select helper())` so Postgres evaluates once per statement instead of once per row |
| Read roles from `user_metadata` | The user can edit it | **Forbidden**. Never use `user_metadata` for any decision |

The token contributes only the user id (`sub`) and the authenticator assurance level (`aal`, for two-factor, see [identity-and-auth.md](identity-and-auth.md)).

### Helper functions (all in schema `private`)

| Function | Returns | Notes |
|----------|---------|-------|
| `my_school_ids()` | set of school ids where the caller has an **active** membership and the school status allows sign-in | Used in every tenant policy |
| `has_role(school, role, scope...)` | boolean | True if an active assignment exists whose validity dates cover the **school's today** and whose scope matches. Delegations count only for the record types named (BR-031) |
| `is_class_teacher_of(stream)` | boolean | Assignment scope check (BR-007) |
| `teaches_slot(slot, date)` | boolean | Timetabled teacher or cover teacher (BR-007, FR-LES-011) |
| `my_school_today(school)` | date | `now()` in the school time zone ([ADR-0014](../decisions/0014-time-zone-handling.md)), only for a school the caller belongs to. The unguarded `school_today(school)` exists for definer code and is **not** granted to users (it would answer for any school id) |
| `can_review_now(school, type, excluded, submitted_at)` | boolean | True if the caller is an eligible reviewer of the item at this moment. Used by the head teacher's read policies so that the override is informed ([roles-and-permissions.md](../02-requirements/roles-and-permissions.md) rule 4) |
| `school_deadline(school, from, minutes)` | timestamptz | Internal. Adds school minutes (school days, opening hours) to an instant. Not granted to users |
| `review_level_for(record, at_time)` | integer level or null | Pure function of stored data. See [section 5](#5-the-review-function) |
| `aal_ok(required)` | boolean | True if the session assurance meets the need |

### Multi-school users (FR-USR-005, R2)

A person with memberships in two schools is allowed by `my_school_ids()` to see both. There is no server-side "current school" session variable, because PostgREST connections are pooled and such state is easy to leak. The client sends the selected `school_id` in each query filter and each function call. The policy still checks membership. A wrong `school_id` returns nothing. The UI makes the switch explicit (FR-USR-005).

## 4. Policy pattern

Each table gets policies per command. Examples in pseudo-SQL (final SQL is in `docs/04-data/schema.draft.sql`):

```sql
-- Tenant floor, applied on every school table (restrictive so it cannot be widened by other policies)
create policy tenant_floor on streams as restrictive
  for all to authenticated
  using (school_id in (select private.my_school_ids()))
  with check (school_id in (select private.my_school_ids()));

-- Role rule (permissive), one per command and role group
create policy streams_select on streams for select to authenticated
  using (true);  -- any member of the school, floor above still applies

create policy streams_write on streams for insert to authenticated
  with check (private.has_role(school_id, 'school_admin') or private.has_role(school_id, 'chief_academic'));
```

Rules:
1. **Restrictive tenant floor + permissive role rules.** A later permissive policy can add access within the school but never across schools.
2. **Default deny.** RLS is enabled and forced (`force row level security`) on every table, and no policy means no access. `anon` gets nothing.
3. **Least privilege per command.** No `for all` policies for roles. Insert, update, delete are separate, so a change to one cannot widen another. (The source `for all` on the timetable is the model of what not to do.)
4. **`with check` always set** on insert and update, so a user cannot move a row to another tenant or to a state they may not set.
5. **Column rules by function, not by policy.** RLS is row based. Where only some columns may change (for example status fields), the table grants `update` on specific columns, or all writes go through a workflow function ([section 5](#5-the-review-function)).
6. **Views use `security_invoker = true`**, so that the caller's RLS applies. A view without it runs with the owner's rights and leaks across tenants. This is the most common Supabase pitfall and a CI lint checks it.
7. **Need-to-know columns.** Absentee names are read from a view that joins only when the caller holds one of the roles in the matrix for absentee names. Counts are readable by more roles than names.
8. **Head sees approved only.** The policy for `head_teacher` on attendance includes `status = 'approved'`. Pending and returned items are exposed only as counts in a separate summary view that carries no figures (FR-ATT-009).

### Policy test rule

Every table with `school_id` must appear in the tenant test matrix. The CI meta-test fails if a table has RLS disabled, no tenant floor, or is missing from the test list. Tests run under a non-privileged role (never the owner, which bypasses RLS). See [ADR-0007](../decisions/0007-tenant-isolation.md).

## 5. The review function

All state transitions from [state-machines.md](../02-requirements/state-machines.md) run in functions, one per transition family, for example `submit_attendance`, `review_attendance`, `request_revision`, `review_lesson`, `review_document`, `followup_*`.

What every review function does, inside one transaction:

```mermaid
flowchart TD
    A["Call review_attendance(session, decision, reason, expected_revision)"] --> B["Resolve caller: auth.uid() to membership in the record's school"]
    B --> C{"Caller has a role that reviews this record type?"}
    C -->|"no"| X1["Reject: not allowed"]
    C -->|"yes"| D{"Caller is author or teacher concerned?"}
    D -->|"yes"| X2["Reject: no self review (BR-004)"]
    D -->|"no"| E["Compute eligible level: review_level_for(record, now)"]
    E --> F{"Caller's level is at or above the eligible level?"}
    F -->|"no"| X3["Reject: not yet eligible"]
    F -->|"yes"| G{"Status and revision equal expected values?"}
    G -->|"no"| X4["Reject: already reviewed (BR-029)"]
    G -->|"yes"| H{"Decision is return and reason has 10 or more characters?"}
    H -->|"no, and it is return"| X5["Reject: reason needed (BR-005)"]
    H -->|"ok"| I["Update status, write review_events row with level and basis, write audit row, queue notification"]
```

Key points:
- **No edit path.** The function takes a decision and a reason. It has no parameters for figures, topics or names (BR-005). The reviewer cannot change data, because the function has nothing to change it with.
- **Compare and set.** `update ... where id = $1 and status = 'submitted' and revision_no = $2` and check the row count. The first valid review wins (BR-029).
- **Eligibility is computed, not stored.** `review_level_for` takes the record and the current time and returns the lowest level that may act, from four inputs only: delegations, timeout since `submitted_at` (counted in school time by `private.school_deadline`: school days from `working_days`, minutes between `day_start` and `day_end`, see [state-machines.md section 5](../02-requirements/state-machines.md#5-fallback-approver-design)), exclusion of the author or teacher concerned, vacancy. Staff attendance is **not** an input (BR-028, FR-STF-005). Because it is a pure function it needs no scheduled job to "escalate" and can be unit tested with fixed times. A scheduled job only sends the alert when a deadline passes.
- **The level used and why** are stored in `review_events` (delegation, timeout, exclusion, vacant, override) and shown in audit (BR-030).
- **Level 4 override** by `head_teacher` needs a comment of at least 10 characters and marks the event `override`.

## 6. SECURITY DEFINER rules and pitfalls

A `security definer` function runs with the rights of its owner, which bypass RLS. The workflow functions must be definers because a reviewer has no `update` right on the table, and policies cannot express "status may only change along the state machine". That power is safe only under these rules (NFR-SEC-003). A register lists every definer function and is reviewed before each release.

| # | Rule | Why |
|---|------|-----|
| 1 | `set search_path = ''` (empty) on every definer function, and every object is schema-qualified (`public.streams`, `pg_catalog.now()`) | Without it, a user who can create objects in a schema earlier on the path can plant a function or table that the definer then runs or reads |
| 2 | The caller is `auth.uid()`. No `p_user_id` parameter | A parameter lets any caller impersonate |
| 3 | First statement checks tenant and role, and stops with an error if it fails | A definer that skips RLS must redo the checks |
| 4 | No dynamic SQL built by string concatenation. If unavoidable, use `format` with `%I` and `%L` | SQL injection inside an all-powerful function |
| 5 | `revoke execute on function ... from public` (and from `anon`), then `grant execute ... to authenticated` only for functions meant to be called | New functions are executable by `public` by default |
| 6 | Helper functions used in policies live in `private`, which is not exposed through the gateway. `authenticated` may execute **only** an allow-list of private helpers, and each of them either keys on `auth.uid()` or checks the school id against the caller's schools. A helper that takes a school id and does not check it (`roll_on`, `school_today`, `is_school_day`, `school_deadline`, `role_holders`, `review_eligibility`) is not granted, because an exposed `private` schema would otherwise let a user of school B read the roll of school A | A helper that is reachable by URL becomes an oracle ("does this user hold this role?"). Not exposing the schema is the first defence, the allow-list is the second |
| 7 | Definer functions return only what the matrix allows the caller to see. They do not `select *` from a table the caller could not read | A definer can leak columns that RLS would hide |
| 8 | The function owner is a dedicated non-login role without `bypassrls` where possible. Otherwise `force row level security` on the tables and explicit owner policies | Limits damage if a function is exploited |
| 9 | Each function has a test for the denied path, not only the allowed path | Authorization bugs are in the denied path |
| 10 | Triggers that write audit rows are definers in `private` with the same rules | A trigger running as the user could not write an append-only log |

**Register columns:** function name, schema, purpose, callers (roles), tables touched, reviewed on (date), test id. Stored as a table in the repository and checked by a CI lint: every `security definer` function in the migrations has an entry, an empty search path and a revoke from `public`.

**The lint exists in the draft.** Section 22 of [schema.draft.sql](../04-data/schema.draft.sql) fails the migration if any function in `public` or `private` is executable by `anon` or `PUBLIC`, or if `authenticated` can execute a `private` function outside the allow-list of section 20. Tests T1.8, T1.14 to T1.18 and T2.9c to T2.9f pin it (including a probe that simulates a platform default granting execute to `anon`). Default privileges: on Supabase the platform adds schema-scoped defaults that grant execute on new functions to `anon` and `authenticated`. A global `alter default privileges ... revoke` does not cancel them, so the migration revokes them with the schema-scoped form for `public` and `private`, and the lint catches any function that still ends up executable. The register (who calls what, reviewed on) is still to be built. PostgREST exposes only the schemas configured for the API, and `private` must never be one of them (deployment check in the SQL checks stage of [environments-and-ci.md](../06-delivery/environments-and-ci.md)).

## 7. Platform administrator

| Question | Design |
|----------|--------|
| What is `platform_admin`? | A row in `platform_admins` (not a membership). Has no `school_id` |
| What may it do? | Create a school and invite the first `school_admin`. Change school status (pilot, active, suspended, archived). Read platform metadata (school name, status, counts). FR-SCH-001, FR-SCH-005, FR-SCH-006 |
| What may it not do? | Read school content. No RLS policy grants it rows in school tables |
| Support access | A time-boxed grant issued by the school's `school_admin` to platform staff (FR-SCH-005). The grant is a row in `support_grants` (school, grantee, read-only flag, **scopes**, expiry, **confirmation**). Three locks: the grantee must be in `platform_admins` (trigger, and again at read time with an aal2 session), the grant names tables (only structure tables and `attendance_summaries`, never students, marks, staff attendance, lesson records or memberships), and it has no effect until `head_teacher` or `deputy_head` confirms it (`confirm_support_grant`, a different person from the issuer). Policies allow `select` on the named tables only while the grant is valid. Grants cannot exceed 7 days. Issue, confirmation and revocation are audited. Tests T14 |
| Privileged keys | The operator's database owner and the platform service key can read everything by nature of hosting. This is an operator trust issue handled by process: named people, key custody, break-glass use logged outside the database, and the data processing agreement (NFR-PRI-004). See [security-and-threat-model.md](security-and-threat-model.md) |
| Two-factor | Mandatory (FR-AUT-005) |

## 8. Assignment scope and validity

`role_assignments(membership_id, role, scope_kind, stream_id, subject_id, valid_from, valid_to)`.

- `scope_kind` is one of `school`, `stream`, `subject_in_stream`, `date_range` (roles table, column "Scope of an assignment").
- An exclusion constraint prevents overlapping identical assignments (BR-003, merged).
- A check rejects an assignment with no valid date range (FR-USR-007).
- A trigger prevents removal of the last active `school_admin` (BR-008). Only `school_admin` can insert assignments at all (policy), and the insert policy refuses an assignment for the caller's own membership, so a `school_admin` cannot grant themselves `deputy_head` or any other role (FR-USR-007, test T12.13a). Granting a reviewer role to anyone notifies `head_teacher`, `deputy_head` and the other `school_admin` holders and writes the audit row. The earlier text, "prevents non-admins from assigning roles to themselves", described a case the insert policy already made impossible and is removed.
- Residual risk: two colluding `school_admin` holders, or one `school_admin` and a friend with an existing membership, can still grant a reviewer role. The alert and the audit row make it visible to leadership. A confirmation step for leadership roles would add latency at small schools and a bootstrap problem (no leader exists yet), so it is not in R1 (threat E1 in [security-and-threat-model.md](security-and-threat-model.md)).
- `duty_teacher` assignments are generated from the duty roster rows, so the roster is the only source.
- A deactivated membership has all assignments closed in the same transaction (FR-USR-009, BR-039).

## 9. Authorization test plan (summary)

| Test | Expectation |
|------|-------------|
| User of school A selects from each table | Zero rows of school B |
| User of school A inserts a row with school B `school_id` | Rejected |
| Child row pointing at a parent of another school | Rejected by composite FK |
| Class teacher submits for a stream they are not assigned to | Rejected (BR-007) |
| Subject teacher calls a review function | Rejected |
| Author approves own record | Rejected (BR-004) |
| Two reviewers approve the same item | One succeeds, one gets "already reviewed" (BR-029) |
| Head reads a pending attendance session | No row. Count only |
| `anon` role calls any table or function | Denied |
| Token issued before a role was removed | The next request is denied |
| Definer function called with a forged user argument | No such argument exists (lint) |

The full list maps to AT-001 onward in [acceptance-criteria.md](../02-requirements/acceptance-criteria.md) and is built in [07-quality](../07-quality/acceptance-test-catalogue.md).
