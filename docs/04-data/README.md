# Data

The data model of SmartSchool as a validated draft: 50 tables, 8 views, one ordered SQL file and a test file that was run against a real PostgreSQL server. This section turns the working names of [03-architecture](../03-architecture/README.md) into real names and columns. When this section and an older architecture page differ, section 5 below lists the difference and this section wins until the page is fixed.

## 1. Files

| File | What it is |
|------|------------|
| [er-overview.md](er-overview.md) | All 50 tables and their foreign keys in one diagram, plus the domain index. |
| [er-tenancy-identity.md](er-tenancy-identity.md) | Schools, people, memberships, role assignments, delegations, support grants. |
| [er-academic-structure.md](er-academic-structure.md) | Years, terms, levels, streams, subjects, syllabus, timetable, holidays, duty roster. |
| [er-students-enrolment.md](er-students-enrolment.md) | Students, enrolment history, status events, guardians, flag dismissals and the settings of the derived measures. |
| [derived-student-measures.md](derived-student-measures.md) | Definition of every derived student measure: formula, window, counted statuses, thresholds and their settings keys, who may read it. |
| [er-attendance.md](er-attendance.md) | Attendance sessions, marks, approved summaries, staff attendance, absent-student follow-up. |
| [er-teaching.md](er-teaching.md) | Lesson records and exercises. |
| [er-followup-compensation.md](er-followup-compensation.md) | Missed-lesson cases and their history. |
| [er-documents.md](er-documents.md) | Lesson plans and schemes of work with versions. |
| [er-communications.md](er-communications.md) | Announcements, duty reports, notifications, delivery queue, device tokens. |
| [er-audit.md](er-audit.md) | Review chains and events, audit log, idempotency receipts, evening report. |
| [data-dictionary.md](data-dictionary.md) | Every table and column with type, null, key, meaning and privacy class. |
| [state-diagrams-reference.md](state-diagrams-reference.md) | Where each state of [state-machines.md](../02-requirements/state-machines.md) lives in the SQL, which function moves it, and which test proves it. |
| [retention-and-archive.md](retention-and-archive.md) | What happens to each table over time, the archive job, deletion and exit. |
| [migration-strategy.md](migration-strategy.md) | Tooling, versioning, rollback, seeding, import from the source schema. |
| [schema.draft.sql](schema.draft.sql) | The canonical draft: types, tables, helpers, triggers, workflow functions, RLS, views, grants, storage policies, self-check. |
| [rls-tests.sql](rls-tests.sql) | 581 checks for tenant isolation, roles, state machines, fallback approvers, school-time deadlines, support grants, storage, audit, the student entity and the derived measures. |

Reading order: [er-overview.md](er-overview.md), the domain you need, then [data-dictionary.md](data-dictionary.md). Engineers changing the SQL read [state-diagrams-reference.md](state-diagrams-reference.md) and the header of [schema.draft.sql](schema.draft.sql).

## 2. The model in one page

| Fact | Value |
|------|-------|
| Tables | 50 (10 tenancy and identity, 12 academic structure, 7 students, 5 attendance, 2 teaching, 2 follow-up, 2 documents, 5 communications, 5 audit and control). `audit_log` is partitioned by month and has 15 partitions plus a default one created at migration time. |
| Columns | 446 in the dictionary, equal to the columns of the validated schema |
| Views | `attendance_counts`, `attendance_absentees`, `lesson_followup_status`, `student_attendance_days`, `student_term_attendance`, `student_attendance_signals`, `student_at_risk`, `student_enrolment_terms`, all `security_invoker`. No materialized view |
| Enumerated types | 26 (roles, states, statuses, sex M or F, and others) |
| Policies | 293 on public tables, generated for the tenant floor and written by hand for roles, plus 6 on `storage.objects` |
| Workflow functions | 20 in `public`, callable by `authenticated`. They are the only way to change a status column |
| Definer functions | 75, each with an empty `search_path`, none executable by `public` or `anon`. In schema `private`, `authenticated` may execute only the 23 allow-listed helpers of section 20 of the schema |
| Triggers | 56 (updated-at, validation, audit, last-admin guard, delete guard, reviewer-role alert, support grant validation, student status events, settings row per school) |

Conventions that hold for every table:

1. **Tenant key.** School-owned tables have `school_id`. Every parent has `unique (school_id, id)` and every child uses a composite foreign key, so a row can never point into another school ([authorization-and-tenancy.md](../03-architecture/authorization-and-tenancy.md) section 2).
2. **Person-scoped tables** have no `school_id`: `profiles`, `profile_contacts`, `platform_admins`, `recovery_codes`, `device_tokens`. **Reference data** has none either: `review_chains`.
3. **Derived, not stored:** attendance totals (counted from marks), the roll on a date (from enrolments), the current term and school day (from terms and holidays), the term and form of an enrolment (from its stream and dates), overdue follow-ups (from the clock), "not entered" periods (no record), and every per-student measure: attendance rate, absence streak, repeated absence, weekday pattern, trend and the at-risk flag ([derived-student-measures.md](derived-student-measures.md)). No column holds a typed count, an "overdue" flag or a student measure, and no materialized view exists.
4. **Status changes only through functions.** No role has `update` on a status column. The review functions accept a decision and a reason, never content (BR-005). Every function takes a request id, writes its review row and audit row in the same transaction, and returns the stored response when the same request arrives again.
5. **No delete for users.** No table grants `delete` to `authenticated`. A trigger on protected tables is the second lock. Closing a row (`valid_to`, `removed_at`, `deleted_at`, status) replaces deletion. Removal is done by the retention functions ([retention-and-archive.md](retention-and-archive.md)).
6. **Audit holds identifiers only.** The `detail` column accepts only allow-listed keys and the `event` column only a fixed list.

## 3. What was validated, and how

This is the honest statement. The same text is in the header of [schema.draft.sql](schema.draft.sql).

| Item | Result |
|------|--------|
| Server | PostgreSQL 19.0 (`select version()` printed `PostgreSQL 19.0 on x86_64-pc-linux-gnu`), from the npm package `embedded-postgres`, a fresh cluster per run, run as a superuser |
| Stub instead of Supabase | Roles `anon`, `authenticated`, `service_role`. Schemas `auth` and `storage`. `auth.users(id, email, created_at)`. `auth.uid()` and `auth.role()` reading `request.jwt.claim.sub` and `request.jwt.claim.role`. `storage.buckets(id, name, public)`. `storage.objects(id, bucket_id, name, owner, created_at)` with RLS enabled. `pgcrypto` extension |
| Schema run | `schema.draft.sql` ran without error as one script on the empty cluster with the stub. It ends with a self-check that fails the migration when a table lacks forced RLS or a tenant floor, or a view lacks `security_invoker` |
| Test run | `rls-tests.sql` ran after the schema: **581 checks passed, 0 failed**. Each person is a `set role authenticated` plus `request.jwt.claim.sub` (and `request.jwt.claim.aal` for two-factor). A failed check raises an exception that stops the run, a passed check prints `PASS` |
| Command | `pgrun.sh docs/04-data/schema.draft.sql docs/04-data/rls-tests.sql` (the runner is local tooling outside the repository and is not committed) |
| Mutation checks | Deliberate breakages were applied to copies of the schema and each was caught. First round: the no-self-review check removed, the head policy widened to all marks, a table without the tenant floor, a view without `security_invoker`. Second round (after the review of the first version), each new rule was removed in turn and the named test failed: head marks policy (T6.15a), lesson head policy back to `approved_at` (T7.41a), self-grant check (T12.13a), support grant confirmation (T14.5), grantee check (T14.2d), `using (true)` structure policies (T14.6c), waiver states (T20.7), waiver self-exclusion (T20.3), deputy confirm rule (T20.11), deputy staff entry (T10.15), school_admin staff rows (T10.21), elapsed-hour deadlines (T18.14), and a private helper granted to `authenticated` (migration self-check, T1.14) |
| Mermaid | Every diagram in this section parses with the Mermaid parser used by the repository validator (parse only, no rendering) |

Coverage of the test file by group:

| Group | Checks | Proves |
|-------|--------|--------|
| T1 structure | 18 | The T1.14 to T1.18 checks pin the allow-list of private helpers, close the cross-tenant helpers and simulate a platform default grant. RLS forced everywhere, four restrictive floor policies per tenant table, no `FOR ALL`, no policy for `anon`, views are invokers, every definer has an empty search path, no function is executable by `public` or `anon`, no user or profile id argument, users cannot delete, audit partitions are locked |
| T2 isolation | 21 | Seven people of school A read zero rows of school B in every table (plus the policy expressions all execute), cross-school inserts and updates fail, composite keys reject cross-school children, `anon` is blocked (AT-001) |
| T3 attendance | 28 | Stream scope (AT-002), derived totals per sex (AT-003), a mark for a student off the roll is rejected, incomplete marks cannot be submitted, stored summaries must add up, typed totals are impossible |
| T4 review | 40 | Wrong roles cannot approve, no self-review, levels 2 to 4 closed while level 1 is available, head sees approved data only (AT-004), compare-and-set, idempotent retry, return with reason, reasons kept out of audit |
| T5 revisions | 14 | A correction waits while the approved figures stay in force, rejection and withdrawal keep them, every marks set is kept |
| T6 fallback | 20 | Exclusion of the author, delegation, timeout per level (forced with a school override and a submission 10 days back), the head reads the marks only once eligible, head override with a comment, override flagged in review events and audit |
| T7 lessons | 58 | Entry modes (AT-005), teacher scope, topic and date validation, review, revisions, chief self-review goes to the deputy by exclusion, vacancy, delegation with a delegate |
| T8 follow-up | 29 | Explanation, promise, reschedule limit, derived overdue, teacher report, second-party confirmation, head close, two-party waiver |
| T9 documents and storage | 35 | Database-generated paths, forged path and foreign uploads rejected, read only by those who may read the document, no rename or delete, versions supersede, paper-only attestation |
| T10 to T17 | 160 | Staff attendance (including entry by the deputy and counts for `school_admin`), announcements and duty reports, temporary password and two-factor gates, role assignment without self-grant and the reviewer alert, platform admin limits, last admin, contacts, audit append-only and marker checks, support grants (platform staff, named tables, second-leader confirmation), constraints, retention functions, the remaining follow-up paths (reject report, confirmation without a teacher report) |
| T18 school-time deadlines | 18 | A Friday submission, a holiday, Saturday as a working day, opening hours, the default SLA values, levels 2 and 3 on Saturday and Monday, the end of the calendar |
| T19 absent-student follow-up | 14 | FR-ATT-007: only for a student absent in an approved session, roles that read and write, class teacher read only, tenant isolation |
| T20 follow-up fixes | 12 | Waiver after a promise and for an overdue case, neither party is the teacher concerned, the deputy confirms only when no chief is available |
| T21 student entity | 113 | ADR-0018: name parts and the generated full name, class teacher sees only the own stream, guardian contact limited by role (subject teachers, academic masters and storekeeper read none), the status state machine and its illegal transitions, enrolment ended by a leaving event, readmission, append-only events, status not writable by users, audit without names, the overlap rule of BR-017 still holds, every derived measure with known numbers, thresholds per school (a change in school A leaves school B unchanged), excused days in or out of the rate, dismissal of a flag, cross-school isolation of every new table and view, a student who left is not flagged, pseudonymisation removes guardians, the other readers by policy (head teacher, deputy head, chief academic, a duty teacher, a storekeeper), only approved marks counting (submitted days and an unapproved revision are excluded), and a dismissed flag returning after a later approved absence |

Not validated, stated plainly:

- **Real Supabase.** GoTrue user rows, the real `storage` schema and `storage.foldername`, bucket limits, PostgREST schema exposure, the JWT claim format of hosted projects (the draft reads both `request.jwt.claim.aal` and `request.jwt.claims`), the `extensions` schema.
- **Performance.** No load test. The 17 indexes beyond the keys were chosen from query shapes. About 375,000 mark rows per school per year ([ADR-0010](../decisions/0010-student-and-enrolment-model.md)) make the marks policy and views the first place to measure.
- **Owner role.** The run used the superuser as owner of the definer functions. The rule of a dedicated non-login owner without `bypassrls` (authorization-and-tenancy.md section 6 rule 8) is open, see OQ-027.
- **Supabase default privileges.** The schema-scoped `alter default privileges` for `anon` and `authenticated` on functions and the function lint of section 22 cannot be shown on the stub, which has no platform defaults. Test T1.17 simulates such a default and shows that the lint condition finds the function. The first CI run on real Supabase must confirm it (R-17 in [risk-register.md](../07-quality/risk-register.md)).
- **Jobs.** The scheduler that runs retention, partition creation and receipt cleanup does not exist yet. The functions do, the schedule does not.
- **Calendar.** The tests take every date from the database clock and the school time zone, so they do not depend on the calendar year. They were run on one calendar day only, so a run on a different weekday (for example a Monday, where "the previous school day" crosses a weekend) is not yet proven. Run them on several weekdays in CI. The review deadline tests no longer depend on the time of day: T6 forces each level with an SLA override and a submission 10 days back, and T18 computes a Friday in the past and passes explicit timestamps.

## 4. Cross-check between SQL, dictionary and diagrams

A small script (local tooling, not committed) reads [schema.draft.sql](schema.draft.sql), [data-dictionary.md](data-dictionary.md) and every ER file, and fails when:

- a table exists in the SQL but not in the dictionary, or the reverse,
- a table is defined in no domain diagram or in two,
- a table is missing from [er-overview.md](er-overview.md),
- the columns of a table in its ER block differ from its dictionary rows,
- a dictionary row has no description or an unknown privacy class,
- the views in the SQL differ from the views in the dictionary.

Result of the last run: 50 tables in the SQL, 50 in the dictionary, 50 defined in domain diagrams, 50 in the overview, 8 views in both, 446 dictionary rows, no error. The 446 rows were also compared with the column list of the validated schema (names, order, type and nullability): no difference. A negative run (a renamed table in a copy) produced the expected errors. The dictionary and ER files were generated from the catalog of the validated schema and then edited in the generator, so the three cannot drift silently. After this first generation they are maintained by hand and the script is the guard.

## 5. Decisions that differ from earlier pages

| # | Earlier text | This section | Why |
|---|--------------|--------------|-----|
| 1 | Working name `attendance_marks` carries `revision_no` for review | `attendance_marks.revision_no` is the marks set. The compare-and-set token is a separate `submission_no` on sessions, lesson records, staff attendance and document versions | A returned and resubmitted record keeps its marks set but must still invalidate an old review |
| 2 | "Approve revision" and "withdraw" only on the Revising state | A reviewer may also reject a revision, which returns the record to Approved with the old figures. Added to [state-machines.md](../02-requirements/state-machines.md) | A wrong correction needs an exit that does not delete the approved figures |
| 3 | Only `schools`, the platform admin list and lookup tables have no `school_id` | Person-scoped tables have none either (section 2). Noted in [authorization-and-tenancy.md](../03-architecture/authorization-and-tenancy.md) | A person and a device belong to no single school |
| 4 | Matrix: staff accounts readable as "names only" or "-" for some roles | Every staff member can read memberships and profile names of the school. Contact data is a separate table with a strict policy | The timetable, lesson lists and announcements show colleague names to every role |
| 5 | Matrix: `class_teacher` has CRU on the student roll of the stream | The class teacher changes enrolments of the own stream. New students are created by `school_admin` (roll import, FR-STU-003) | A teacher creating students would need a visibility rule for students who have no enrolment yet. Confirm with the pilot (OQ-029) |
| 6 | FEAT list: "guardians optional minimal" | No guardians table | NFR-PRI-002 and OQ-015 say no guardian data in R1 and R2. The table would be empty and a privacy risk |
| 7 | Review levels are measured in school hours and days | School hours since submission (3, 8, 16 for attendance, 8 and 16 for lessons and documents, 8 for staff attendance), counted by `private.school_deadline` from `working_days`, `day_start`, `day_end`, terms and holidays. The first draft counted elapsed hours (3, 24, 48) | Elapsed hours opened the next level on Saturday for a Friday submission. Decided in OQ-026. The function is still pure: `review_eligibility` takes the time as an argument |
| 8 | Back-date beyond the limit needs `deputy_head` approval (FR-ATT-011) | The draft refuses with `backdate_limit` and has no approval path yet | See OQ-025 |
| 9 | `teaches_slot` includes the cover teacher | A lesson record needs `teacher_membership_id` equal to the slot teacher. Cover comes with `timetable_covers` in R2 | FR-ORG-009 and FR-LES-011 are R2. See OQ-028 |
| 10 | Summary table updated on approval (ADR-0011) | `attendance_summaries` exists and is also the count-only read model for roles without names | Roles such as `chief_academic` may read counts but not names, and a view over marks cannot do that with `security_invoker` |
| 11 | A paper-only plan is "Approved only by chief_academic" | `create_document_version` with `p_paper_only` by `chief_academic` creates an approved version with no review row, audited as `document.paper_only_marked` | It is an attestation by the reviewing role, not a review of content. A second person cannot review a flag |
| 12 | `review_level_for` returns one level | `private.review_eligibility` returns every level with who may act and why, and `private.review_gate` picks the caller's level | The same data also drives the notification to everyone who may act now |
| 13 | Roles file rule 4: the head sees approved data only | The head also reads an item under review from the moment it is eligible for the head (`private.can_review_now`), for attendance marks, lesson records and staff attendance. A lesson with a pending revision is hidden from the head until then | The head is the last-resort approver and must not approve blind. The old lesson policy tested `approved_at`, which stays set during a revision and exposed the unreviewed text |
| 14 | Support grant: "select on every school table" | A grant is limited to platform staff, named structure tables and `attendance_summaries`, and needs a second leader's confirmation. The tables that had `using (true)` select policies are now member-only | The first draft let one administrator expose child names to any profile |
| 15 | Staff attendance rows readable by `school_admin` | Counts only (`staff_attendance_counts`). `deputy_head` may enter a discipline master's own row | The matrix says "counts", and one discipline master could not be recorded by anyone |
| 16 | 44 tables | 45: `absentee_followups` (FR-ATT-007) | The matrix, screens and AT-083 already assumed the follow-up |
| 17 | Student record is thin (ADR-0010): `full_name`, status written by `school_admin`, no guardians, no history, no per-student measures | 50 tables (ADR-0018): name parts with a generated `full_name`, `student_status_events` with a state machine that alone moves `students.status`, `guardians` and `student_guardians`, `student_flag_dismissals`, `student_measure_settings`, and five views. Term and form stay derived from stream and dates, not stored on `enrolments`. Punctuality is not measured | The owner made the student the central entity. One model, with history kept as events and every measure computed |

## 6. Known gaps and open items

| Gap | Where tracked |
|-----|---------------|
| Approval path for entries older than `backdate_days` | OQ-025 |
| Dedicated owner role for definer functions | OQ-027 |
| Cover teachers and swaps | OQ-028, FR-ORG-009 |
| Class teacher creating students | OQ-029 |
| Report functions (teaching report, topic coverage, period status, evening report content) are not in the draft, only their inputs are. The period display status of [state-machines.md](../02-requirements/state-machines.md) section 6 is derived in queries to be written with the report design | [reports-and-pdf.md](../03-architecture/reports-and-pdf.md) |
| Textbook module (release R3) has no tables yet | FR-BOK-001, FR-BOK-002, [textbooks.md](../09-roadmap/textbooks.md) |
| Second confirmation by `head_teacher` for school deletion (FR-SCH-004) has no column or function yet. The support grant already has its limit, its named tables and its confirmation (`confirm_support_grant`) | OQ-030, R2 migration |
| Not-yet-modelled items of the matrix: `school_settings` columns (OQ-032), access export (FR-PRV-003), allowed school status transitions | OQ-032, R1 and R2 migrations |
| Audit hash chain (R2 could) | [audit-and-logging.md](../03-architecture/audit-and-logging.md) section 1 rule 6 |
| Scheduler for partitions, receipts (30 days), tokens (60 days), archive | [retention-and-archive.md](retention-and-archive.md) |
| Offline sync columns beyond `updated_at` and `submission_no` (tombstone feed, base revision) | [offline-first-and-sync.md](../03-architecture/offline-first-and-sync.md), R2 |

## 7. How to run it again

1. Start a PostgreSQL 15 or later server (the views use `security_invoker`, which needs 15). Create the stub objects listed in section 3, or run on a Supabase local stack where they exist.
2. Run `schema.draft.sql` as one script. It creates schema `private`, so the role needs `create` on the database.
3. Run `rls-tests.sql` on the same connection. It creates schema `tests`, creates fixtures, and must run as a role that can `set role authenticated`. A superuser does. Because it runs in one transaction the database is unchanged afterwards.
4. Expect the last line `RLS TESTS: 581 passed, 0 failed`. Any other outcome stops with `TEST FAILED [id name]`.

On a Supabase local stack two edits are expected: remove the block in T0 of the test file that grants privileges on `storage.objects` (real Supabase already grants them), and create `btree_gist` in the `extensions` schema.
