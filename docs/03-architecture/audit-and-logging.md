# Audit and logging

Requirements: FR-AUD-001, FR-AUD-002, NFR-PRI-006, NFR-OPS-001, BR-019, BR-030, BR-009. Decision record: [ADR-0015](../decisions/0015-soft-delete-and-audit.md).

Three different things are often called "logs". They have different readers, retention and content rules.

| Kind | Reader | Lives in | Retention | May contain personal data? |
|------|--------|----------|-----------|----------------------------|
| **Audit log** | School leadership, auditors, the operator on a dispute | Database table `audit_log` | 5 years default (BR-019) | Identifiers only |
| **Business history** | Users (for example "who returned this and why") | `review_events`, `followup_events`, record revisions | As the record | Reason text written by users (see below) |
| **Operational logs** | Developers and the operator | Platform logs, error monitoring | Platform default, 7 days on Pro (provider pricing page, retrieved 2027-01-01), 1 day on Free | **No** |

## 1. Audit log

### What is recorded (FR-AUD-001)

| Group | Events |
|-------|--------|
| Accounts | account created, profile changed (which fields, not values), suspended, reactivated, deactivated, temporary password issued, password reset completed, factor enrolled, factor removed, recovery code used, sign-in failed repeatedly (count only) |
| Roles | role assigned, revoked, changed, delegation created, ended |
| Workflow | submitted, approved, returned, revision requested, revision decided, with the **level used and the basis** (delegation, timeout, exclusion, vacant, override) |
| Overrides | level 4 override by `head_teacher` with the comment id |
| Follow-up | created, explanation recorded, promise recorded or rescheduled, make-up reported, confirmed, rejected, waived, closed |
| Settings | school settings changed (for example `lesson_entry_mode`, SLAs, quiet hours) |
| Data access | exports (which report, range, filter hash), support access granted and used, merges, data subject request actions |
| System | scheduled jobs run (retention, evening report), migrations applied (outside the table, in the migration history) |

Not recorded: every read. Reading student names is frequent and auditing each read creates a large second copy of behaviour data. Exports and support access are recorded because they are the risky reads. If a lawyer requires read logging (OQ-006), it is added for the absentee-name views only.

### Columns (working)

| Column | Type | Meaning |
|--------|------|---------|
| `id` | bigint identity | Order of writing |
| `school_id` | uuid or null | Tenant. Null only for platform events |
| `at` | timestamptz | Server time |
| `actor_profile_id` | uuid or null | Who. Null for the system |
| `actor_kind` | text | `user`, `system`, `platform_admin`, `support_grant` |
| `event` | text | A code from a fixed list, for example `attendance.approved` |
| `entity_type`, `entity_id` | text, uuid | What it concerned |
| `detail` | jsonb | Small, **allow-listed** structure: status from and to, level used, basis, changed field names, counts. No names, no free text, no phone numbers, no emails |
| `request_id` | uuid or null | Link to the idempotency receipt, for support |
| `ip_hash` | text or null | Salted hash of the client IP, for investigation without holding raw addresses. Optional, decision pending (privacy review) |

### Rules

1. **Append-only.** No role has `update` or `delete` on `audit_log`. Only the audit writer function (definer, in `private`) inserts. The retention job is the single deleter and works by partition drop (see below), not row by row.
2. **Identifiers only (NFR-PRI-006).** The `detail` structure is built by the writer from typed arguments. A CI test inserts a record whose name is a unique marker and asserts that the marker appears nowhere in `audit_log`.
3. **Fixed event list.** The `event` column has a check against the list. A new event needs a code change and review, so the log cannot become a dumping ground.
4. **Readers.** `school_admin` and `head_teacher` read their own school's rows (matrix: audit log R). Search by date, actor, event type (FR-AUD-002). `platform_admin` reads only `school_id is null` events. Nobody else.
5. **Atomic with the change.** The audit row is written in the same transaction as the action it describes. A rolled-back action leaves no audit row and a committed action always has one.
6. **Tamper evidence (later, R2).** Each row stores a hash over its content and the previous row's hash within the school, so an edit by someone with database owner rights is detectable. The chain head is exported weekly to storage the database owner does not control. This is a *could* (C), stated for the security review.
7. **Partitioned by month** so that retention is a partition drop and queries by date are fast. 5-year default retention (BR-019) is provisional pending the lawyer (OQ-006).

### What audit is not

It is not a backup and not a way to undo actions. Undo is done by new actions (revision, reinstatement).

## 2. Business history: reasons and comments

`review_events` and `followup_events` hold user-written reasons ("return reason", "explanation", "Head comment"). These are part of the business record, visible to the roles that can see the record, and they **can contain personal data by accident** (a teacher writes a name). Rules:

- Free text limited in length (500 characters).
- The UI shows a reminder "Do not write student names or health details".
- The advisory keyword check for diagnoses (BR-012) runs on these fields too.
- These texts are not copied into audit, notifications, push messages or operational logs.

## 3. Soft delete, versions and what "delete" means

| Object | Rule |
|--------|------|
| Reference data (streams, subjects, topics, timetable slots) | Soft delete by `deleted_at`. Rows stay because records point at them |
| Staff memberships | Deactivated, never deleted (BR-039). Roles closed |
| Students | Status (active, transferred, withdrawn, graduated, deceased) and enrolment end dates. Deleted only by the retention job or a data subject request |
| Attendance and lesson records | Not deleted. A correction is a **revision** (BR-009). Every version is kept until retention |
| Documents | Versions. `Superseded` rows stay |
| Audit and history rows | Never updated. Removed only by partition drop after retention |

A database trigger blocks `delete` on tables that must not lose rows, for all roles except the retention job role. Hard deletion is therefore always an explicit, logged, scheduled or requested operation.

## 4. Operational logs: what must never appear

| Never in logs, error reports or traces | Use instead |
|-----------------------------------------|-------------|
| Student or staff names | Internal ids (UUID) |
| Phone numbers, email addresses | Masked form: last 3 digits, or the profile id |
| Passwords, temporary passwords, one-time codes, recovery codes, refresh tokens, access tokens, API keys | Nothing. Redact the whole header or field |
| Attendance marks, absentee lists, reasons, comments | Counts and ids |
| Request bodies of submit and review functions | Function name, request id, duration, status |
| Signed file URLs | File id |
| Full IP address (where avoidable) | Coarse or hashed form |

Controls:
1. **Application code**: a single logging wrapper in the web app and in server functions. It accepts an allow-list of fields (`event`, `request_id`, `status`, `duration_ms`, `school_id`, `profile_id`). Anything else is dropped. Direct `console.log` of objects is blocked by a lint rule in production builds.
2. **Error monitoring**: the monitoring client is configured to drop request bodies, cookies, local storage, user email and input values, and to scrub URLs of query strings. The user is identified by a hashed id at most. A synthetic test throws an error while a marker name is on screen and checks that the marker is absent in the report (NFR-OPS-001). The vendor and region are not chosen here. Any vendor must pass that test and, if it stores personal data despite scrubbing, is treated as a sub-processor.
3. **Database slow query logs**: parameters are not logged (statement logging with bound values off).
4. **Gateway and provider logs**: the provider stores request logs for 7 days on the paid plan. These include request URLs. Since the design never puts names in URLs or query strings (filters use ids and dates, and search text goes in POST bodies), URLs are safe. This is a design rule: **no personal data in URLs**, enforced by review.
5. **Log drains and exports** are not enabled in R1. They would create another copy.

## 5. Support access to logs and data

- A support engineer sees operational logs only. Reading school data needs a support grant from the school (FR-SCH-005), which is time-boxed, read-only by default, and appears in the audit log and in the school's own audit view.
- Break-glass access by the operator with the database owner rights is logged outside the database (provider's organisation audit log, where available on the plan, otherwise the operator's own ticket record) and reported to the school on the next business day. The provider's platform audit log is a Team plan feature (pricing page, retrieved 2027-01-01), so on a Pro plan the operator keeps its own record.

## 6. Test plan (summary)

| Test | Expectation |
|------|-------------|
| Try `update` and `delete` on `audit_log` as every role | Denied |
| Roll back an approval | No audit row |
| Approve an item as a fallback | Audit row shows level and basis |
| Marker name in a student and in a return reason | Not present in `audit_log`, notifications, outbox, error report |
| Insert an event code outside the list | Rejected |
| `head_teacher` reads audit of another school | Zero rows |
| Hard delete of an attendance session as a user | Denied by trigger |
