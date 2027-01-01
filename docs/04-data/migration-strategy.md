# Migration strategy

How the schema in [schema.draft.sql](schema.draft.sql) becomes a versioned, repeatable database, how it changes afterwards, and how data from the source system (if any exists) would be imported. Requirements: NFR-MNT-001 (one ordered schema source, no patch files) and NFR-MNT-002.

## 1. Tooling

| Item | Decision | Source |
|------|----------|--------|
| Migration files | SQL files under `supabase/migrations/<timestamp>_<name>.sql`, created with `supabase migration new`, applied locally with `supabase migration up` or `supabase db reset`, deployed with `supabase db push` | [Supabase: Deploy database migrations](https://supabase.com/docs/guides/deployment/database-migrations), retrieved 2027-01-01, confidence High |
| Applied-state tracking | Supabase records applied migrations in `supabase_migrations.schema_migrations` and pushes only the ones not yet applied, in order | same page, High |
| Seed data | `supabase/seed.sql`, loaded by `supabase db reset`, and by `db push --include-seed` when wanted | same page, High |
| No dashboard changes to the remote database | "Never change the remote database directly" or `db push` fails with sync errors | same page, High |
| Tool-neutral fallback | Every migration is plain SQL, so it also runs with any runner (`psql -f` in order). This is how the validation in [README.md](README.md) section 3 ran it | this project |
| Declarative schema files and `db diff` | Not used to author migrations. Reviewed SQL is written by hand, because the policies and functions carry the security design and a generated diff hides intent | decision, see alternatives |

Recommended reading of the tool choice: it follows ADR-0005 (Supabase). If the hosting decision in [ADR-0006](../decisions/0006-hosting-and-data-residency.md) moves to self-hosted PostgreSQL, the migration files stay valid and only the runner changes.

## 2. Layout and versioning

1. **Baseline.** `schema.draft.sql` is split into a few baseline migrations in the order it already has, once it is accepted: `0001_types_and_helpers`, `0002_tables`, `0003_functions_and_triggers`, `0004_rls_and_grants`, `0005_storage`. The single file stays in the docs as the reference until the first production deployment, then the migrations directory becomes the source and this file is regenerated from a fresh database dump for review.
2. **Naming.** Timestamp from the CLI plus a verb and object: `add_guardians_table`, `widen_country_check`. One concern per migration.
3. **Immutability.** A migration that reached a shared environment is never edited. A fix is a new migration.
4. **Every migration passes the same gates in CI,** on a fresh database and on a database upgraded from the previous release:
   1. The script runs without error ([validated run](README.md#3-what-was-validated-and-how)).
   2. The self-check at the end of [schema.draft.sql](schema.draft.sql) (forced RLS, tenant floor, invoker views) is repeated after each migration, as a separate file so that later migrations do not have to copy it.
   3. [rls-tests.sql](rls-tests.sql) passes (581 checks at this draft).
   4. The cross-check of dictionary, ER diagrams and SQL passes ([README.md](README.md#4-cross-check-between-sql-dictionary-and-diagrams)).
   5. A lint lists every `security definer` function and fails when one lacks `set search_path = ''`, is executable by `public` or `anon`, or has a parameter named like a user id (tests T1.6 to T1.10 are that lint, run against the catalog).
5. **Release tags.** The release (R1, R2, R3) is recorded as a comment in the last migration of the release and in the migration file name prefix of the roadmap, not in the database.

## 3. Changing a table that has data: expand and contract

Because schools use the product during the school day, a migration must not need downtime.

| Step | Migration | Application |
|------|-----------|-------------|
| Expand | Add the new column or table, nullable or with a default. Add the new policy next to the old one | Still old code |
| Migrate | Backfill in batches with a function, not one statement, to avoid long locks | Old and new code both work |
| Switch | Deploy the code that uses the new shape | New code |
| Contract | Drop the old column or policy in a later migration, after one release | New code only |

Rules:

- Never `alter type ... add value` and use the value in the same migration (PostgreSQL limit inside a transaction). Add the value in one migration, use it in the next.
- Changing an enumerated type by removal is a table rewrite. Prefer adding a value and retiring the old one in code. `sex_code` (M or F) is the known case: widening it later is a migration of the type ([ADR-0010](../decisions/0010-student-and-enrolment-model.md) item 9).
- Adding a table means adding its tenant floor, its test row and its dictionary and ER entry in the same pull request. The self-check and the cross-check fail otherwise.
- Policies are dropped and recreated in one migration transaction, never left absent. A table must never be visible without its floor for the length of a deploy.
- `lock_timeout` is set low (for example 5 seconds) on migrations that alter busy tables, and a retry at a quiet time is preferred to a long lock. The Supabase guide only notes that a lock timeout error can happen and suggests raising `lock_timeout` in the migration file. Raising it is the exception here, because a long lock blocks attendance entry in the morning.
- Adding a value to `audit_event_ok` or to the `review_record_type` enum needs the migration, the function change and a test in the same change.

## 4. Rollback

| Situation | Action |
|-----------|--------|
| A migration fails to apply | The script runs in one transaction, so nothing is applied. Fix and run again |
| A migration applied and a problem is found in the same day | Forward fix (a new migration) in preference. A "down" script is written only for additive migrations where the reverse is a plain `drop` |
| Data was changed wrongly | Restore from backup into a **new** project, compare, and copy rows back with a reviewed script. Do not restore over production. Procedure: `docs/08-operations/backup-and-restore.md` (later pass) |
| A destructive migration (drop, type change) | Preceded by a backup and a restore drill. Supabase point-in-time recovery is a paid add-on, so the Pro plan daily backup of 7 days is the default safety net (backups page, retrieved 2027-01-01, see [file-storage.md](../03-architecture/file-storage.md) section 9) |
| Policies broken by a migration | The self-check and RLS tests fail the pipeline before deploy. If one reaches production, the fastest fix is a migration that restores the policy, and the school is told if data could have been exposed ([security-and-threat-model.md](../03-architecture/security-and-threat-model.md)) |

Down scripts are not the primary strategy because migrations that touch data are not reversible by SQL alone, and reverse scripts tend to be untested.

## 5. Seeding

| Data | Where | Content |
|------|-------|---------|
| Reference data for the platform | In a migration (it is part of the schema) | The 12 rows of `review_chains` (see the end of section 11 of the schema). Changing a chain is a migration and a test |
| A new school | Function `create_school(name, short_code, admin_profile_id)` called by the `platform_admin` | School row, settings with defaults, six levels Form I to Form VI (O and A stage), the first `school_admin` membership and role, an audit row (T12.16, T12.24) |
| Calendar of a school | Import screen or CSV, per school | Academic year, terms, holidays. The national calendar is not seeded because the Ministry calendar changes yearly (verify per year, see [tanzania-context.md](../01-vision-and-scope/tanzania-context.md)) |
| Syllabus | CSV import per subject and level (FR-ORG-004) | Topics and subtopics. Starter lists may be offered later, they are content, not schema |
| Test data for development | `supabase/seed.sql` for local use only | Two schools, a few people in every role. The fixtures of [rls-tests.sql](rls-tests.sql) can be the starting point. Production never loads it |

The first `school_admin` needs an account in the identity service first. The operator creates the user in Auth, then inserts the `profiles` row and calls `create_school`. The function does not create Auth users, which keeps service keys out of the database.

## 6. Importing from the source schema

The source SRS describes a "v5" schema file with these tables (from the SRS digest): `schools`, `profiles`, `user_roles`, `streams`, `duty_roster`, `subjects`, `topics`, `subtopics`, `timetable`, `holidays`, `attendance`, `absent_students`, `staff_attendance`, `staff_absences`, `lesson_records`, `lesson_followups`, `teaching_documents`, `announcements`, `audit_log`. No deployed instance of it is known. **If one exists** and its data must be kept, the mapping below is the starting point. If none exists, nothing is imported and this section is not needed (OQ-016 asks what the school keeps on paper).

Source table names and role names below come from the planning digest of the SRS appendix. They must be checked against the real file before any import is written.

| Source object | Target | Transformation and risk |
|---------------|--------|-------------------------|
| `schools` | `schools`, `school_settings` | Map name. Set `country = 'TZ'`, time zone from the source column if present, else the default. Unknown values need a person |
| `profiles` | `profiles`, `profile_contacts`, `memberships` | One person per auth user. Phone and email to contacts in E.164. A person at two schools in the source has two rows and must be merged by the operator (same phone) |
| `user_roles` | `role_assignments` | The source role `academic` is split: it becomes `chief_academic`, and the assistant duties need a person to decide who is `assistant_academic`. `admin` becomes `school_admin` (and `head_teacher` for the head, the source mixes them, see [roles-and-permissions.md](../02-requirements/roles-and-permissions.md) section 2). Old assignments have no dates: use the import date as `valid_from` |
| `streams` | `levels`, `academic_years`, `streams` | The source has no year, class table or student table. Create the current academic year and the levels, and one stream per source stream. The stored enrolment count is **discarded** |
| `subjects`, `topics`, `subtopics` | same names, plus `class_subjects` | Topics in the source are per form. Create `class_subjects` from the form on the topic |
| `timetable` | `periods`, `timetable_slots` | The source has no period grid table. Derive periods from distinct start and end times. Clashes that the old schema allowed will be rejected by the exclusion constraints and must be fixed by a person |
| `holidays`, `duty_roster` | same names | Direct. Duty rows that overlap for one person are rejected |
| `attendance` | `attendance_sessions` plus marks | **Not importable as marks.** The source has counts and free-text names, not students. Import only as approved historic summaries with `attendance_summaries` rows if the totals per sex and status are present, and `attendance_sessions` rows with no marks. Reports for that period show counts only. Free-text absentee names are **not** imported (privacy, no student identity) |
| `absent_students` | none, or `absentee_followups` | Names without identity cannot be matched to the roll, so the rows are dropped. Follow-up fields (contact, outcome, next action) are imported into `absentee_followups` only when the row can be matched to a student on the approved roll and to an approved session |
| `staff_attendance`, `staff_absences` | `staff_attendance` | Map presence. The source allowed self-entry, which the new constraint forbids, so rows with the same person as author need `entered_by` set to the import operator |
| `lesson_records` | `lesson_records`, `exercises` | Outcome and reason map directly. `entered_by` and teacher were one field in the source. Set both to that person. Records pending review in the source are imported as `draft` for the teacher to resubmit, not as approved |
| `lesson_followups` | `lesson_followups`, `followup_events` | State map: pending to recorded, explanation to explanation_received, promised to promised, compensated to compensated, closed to closed. Promise history is lost except the last value |
| `teaching_documents` and bucket `teaching` | `documents`, `document_versions`, bucket | Files move to the new path scheme `school/membership/document/version.ext` through a script that creates the version row first and uploads to the generated path. Old paths are not kept |
| `announcements` | `announcements` | Direct. Audience mapping as in the source roles |
| `audit_log` | none | Not imported. Old audit rows may hold names and free text, which the new log forbids. Keep the old database read-only for the audit period instead |

Import procedure:

1. Export the source tables to CSV in a private location, never to a shared drive.
2. Load into a staging schema of a scratch database, not into the target.
3. Run the mapping as SQL with a report of rows rejected by constraints (duplicates, clashes, overlaps). A person resolves the report.
4. Run the RLS tests and the cross-check on the scratch database after the load. They must still pass with the imported data present.
5. Import into the target through one migration file marked as data, in a maintenance window agreed with the school, after a backup.
6. Keep the source database read-only for 35 days and then delete it, following the retention rule for backups.

## 7. Risks and decisions for later

| Item | Note |
|------|------|
| Supabase CLI engine differences (`pg-delta` and `migra`) | The CLI documentation describes two diff engines. We do not use diffs to author migrations, so the choice only matters if someone runs `db pull` after an emergency change. Read the page again before relying on it |
| Partitioned table `audit_log` | A migration that adds a column to it must be applied to the parent only. Partitions inherit. Creating next year's partitions is a job, see [retention-and-archive.md](retention-and-archive.md) |
| Extension placement | `btree_gist` is created in `public` in the draft. On Supabase it belongs in the `extensions` schema, and the migration role needs `extensions` in its search path. Decide when the first real project is created |
| Migration role ownership | Definer functions are owned by the role that runs the migration. Changing the owner later is a privileged migration. Decide with OQ-027 before the first deployment |
| Timestamp naming vs release order | Several developers creating migrations on branches can produce timestamps that sort in the wrong order. The CI rejects a migration older than the newest applied one on the main branch |

## 8. Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| Declarative schema files with generated migrations | The generator hides the security-relevant statements (policies, grants) in a diff. Good for tables, risky for policies. Can be reconsidered for pure table changes |
| An ORM migration tool (Prisma, Drizzle, Knex) | The design lives in PostgreSQL (RLS, functions, triggers, exclusion constraints), which ORM schemas express badly. They would add a second source of truth |
| A single growing `schema.sql` (the source approach) | No history, no upgrade path, and the source showed how patches then drift from the base file |
| Down migrations for everything | Untested reverse scripts give false comfort. Forward fixes and restores are the rollback |

## Student entity migration (ADR-0018)

The student register is core, so the baseline contains the student tables. For a database that was created from the earlier draft (45 tables), the change is one migration, `add_student_entity`, in this order:

1. Add `first_name`, `middle_name`, `last_name` to `students`, fill them from `full_name` (first word, last word, the words between as middle name, a single word goes to `last_name` and `first_name` gets the same word until corrected), then drop `full_name` and add the generated column. The backfill is a guess for names with particles, so the migration prints the rows it could not split in three parts and a `school_admin` reviews them.
2. Create the enums `student_event_kind` and `guardian_relationship`. Add `readmission` to `enrol_reason` with `alter type ... add value` (runs outside a transaction block on older PostgreSQL versions, so it goes in its own migration file).
3. Create `student_status_events`, `guardians`, `student_guardians`, `student_flag_dismissals`, `student_measure_settings` with forced RLS and the policies of section 18.5 of the schema.
4. Backfill one event per existing student: `admission` dated on the first enrolment `valid_from`, plus a leaving event dated on `valid_to` of the last enrolment for students whose status is not `active`. The trigger is created after the backfill, and the backfill sets `from_status` and `to_status` itself, so the backfill is the only place that bypasses the state machine. Students with no enrolment get an `admission` event dated on `created_at`.
5. Insert one `student_measure_settings` row per existing school (defaults). New schools get the row from the trigger `schools_after_insert`.
6. Create the five views and grant select. Revoke the `update` privilege on `students.status`.
7. Run the self-check of section 22 and the test file.

Rollback: the new tables and views have no dependants outside this change, so a rollback drops them in reverse order and restores `full_name` as a normal column from the generated values. It is safe only before users record events, because events are append-only history.

Derived measures need no data migration: they are views over the marks and enrolments that already exist.
