# Data dictionary

Every table and column of [schema.draft.sql](schema.draft.sql), generated from the catalog of the validated schema (PostgreSQL 19.0, see [README.md](README.md) section 3) and then reviewed. Column meaning, nullability and privacy class per column. The script that checks that this file, the SQL and the ER diagrams list the same 50 tables is described in [README.md](README.md) section 4.

## How to read it

- **Null**: `no` means `not null`. **Key**: `PK` primary key, `FK` foreign key (composite with `school_id` unless noted), `UK` is not shown, unique constraints are in the SQL.
- **PII class** follows [privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md) section 2. The class of a column that only links rows (ids, timestamps) is `-`.
- Enumerated values are listed in the description. Rules enforced by `check`, exclusion constraints and triggers are summarised in the domain notes of each ER file and in the test ids of [rls-tests.sql](rls-tests.sql).

### Privacy classes

| Class | Meaning | Examples |
|-------|---------|----------|
| P1 | Staff contact and account data | Name, phone, email, job title, role assignments |
| P2 | Child identity and the people tied to the child | Student name, admission number, sex, date of birth, status history, guardian name and phone |
| P3 | Child behaviour | Attendance marks, conduct report categories and text |
| P4 | Staff performance | Lesson records, review decisions and reasons, follow-ups, staff attendance, documents |
| P5 | Operational, no personal data | Settings, timetable, syllabus, calendar, stream and session state, aggregate counts |
| P6 | Device and security | Tokens, receipts, audit rows, notifications, two-factor state |
| - | Not personal | Technical keys, timestamps, codes |

### Contents

| Domain | Tables |
|--------|--------|
| [Tenancy and identity](#tenancy-and-identity) | [delegations](#delegations), [memberships](#memberships), [platform_admins](#platform_admins), [profile_contacts](#profile_contacts), [profiles](#profiles), [recovery_codes](#recovery_codes), [role_assignments](#role_assignments), [school_settings](#school_settings), [schools](#schools), [support_grants](#support_grants) |
| [Academic structure](#academic-structure) | [academic_years](#academic_years), [class_subjects](#class_subjects), [duty_roster](#duty_roster), [holidays](#holidays), [levels](#levels), [periods](#periods), [streams](#streams), [subjects](#subjects), [subtopics](#subtopics), [terms](#terms), [timetable_slots](#timetable_slots), [topics](#topics) |
| [Students and enrolment](#students-and-enrolment) | [enrolments](#enrolments), [guardians](#guardians), [student_flag_dismissals](#student_flag_dismissals), [student_guardians](#student_guardians), [student_measure_settings](#student_measure_settings), [student_status_events](#student_status_events), [students](#students) |
| [Attendance](#attendance) | [absentee_followups](#absentee_followups), [attendance_marks](#attendance_marks), [attendance_sessions](#attendance_sessions), [attendance_summaries](#attendance_summaries), [staff_attendance](#staff_attendance) |
| [Lesson records and exercises](#lesson-records-and-exercises) | [exercises](#exercises), [lesson_records](#lesson_records) |
| [Missed-lesson follow-up and compensation](#missed-lesson-follow-up-and-compensation) | [followup_events](#followup_events), [lesson_followups](#lesson_followups) |
| [Documents](#documents) | [document_versions](#document_versions), [documents](#documents) |
| [Communications](#communications) | [announcements](#announcements), [device_tokens](#device_tokens), [duty_reports](#duty_reports), [notification_outbox](#notification_outbox), [notifications](#notifications) |
| [Audit, review control and idempotency](#audit-review-control-and-idempotency) | [audit_log](#audit_log), [client_requests](#client_requests), [evening_reports](#evening_reports), [review_chains](#review_chains), [review_events](#review_events) |

## Tenancy and identity

Diagram: [er-tenancy-identity.md](er-tenancy-identity.md).

### `delegations`

A reviewer hands review powers for named record types to a delegate for up to 90 days, or is declared unavailable with no delegate (BR-031, ADR-0003).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `delegator_membership_id` | uuid | no | FK | The reviewer who is away. | P1 |
| `delegate_membership_id` | uuid | yes | FK | Who receives the powers. Null means declared unavailable with no delegate. | P1 |
| `declared_by_membership_id` | uuid | no | FK | Who created the delegation: the reviewer or a leader declaring unavailability. References `memberships`. | - |
| `record_types` | review_record_type[] | no |  | Record types covered: attendance, lesson, document, staff_attendance. | - |
| `valid_from` | date | no |  | First day of the delegation. | - |
| `valid_to` | date | no |  | Last day. At most 90 days after valid_from. | - |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |

### `memberships`

A person in one school. Deactivated, never deleted (BR-039). The job title is a label and grants nothing (BR-002).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `profile_id` | uuid | no | FK | Reference to `profiles`. | - |
| `job_title` | text | yes |  | Free label such as "Mwalimu wa Taaluma". Grants nothing. | P1 |
| `status` | membership_status | no |  | active, suspended or deactivated. Anything but active closes all role assignments (FR-USR-009). Values: `active`, `suspended`, `deactivated`. | P1 |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |
| `deactivated_at` | timestamptz | yes |  | Set by trigger when the status becomes deactivated. | P1 |

### `platform_admins`

Persons who administer the platform. Not a school role, no school_id. They read school metadata only (FR-SCH-005).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `profile_id` | uuid | no | PK FK | Primary key and foreign key to profiles. | - |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |

### `profile_contacts`

Phone and email of a person, split from profiles so that names can be shown to colleagues without contact data (BR-037).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `profile_id` | uuid | no | PK FK | Primary key and foreign key to profiles. | - |
| `phone_e164` | text | yes |  | Phone in E.164 (+255...). Unique across accounts (BR-037). | P1 |
| `email` | text | yes |  | Lower case email. Unique across accounts. | P1 |
| `updated_at` | timestamptz | no |  | Last change time, maintained by a trigger. | - |

### `profiles`

A person. One account, any number of schools (through memberships). Holds the name and the sign-in state flags. Contact data is in profile_contacts.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK FK | Same value as auth.users.id. Primary key and foreign key. References `users`. | - |
| `full_name` | text | no |  | Name as shown to colleagues. | P1 |
| `locale` | text | no |  | Preferred language. | P1 |
| `mfa_required` | boolean | no |  | Set by trigger when a role listed in mfa_roles is assigned. The person then needs aal2 to use that role. | P6 |
| `must_change_password` | boolean | no |  | True while a temporary password is unchanged. Every school policy then returns nothing (BR-038). | P6 |
| `temp_expires_at` | timestamptz | yes |  | When the temporary password expires (48 hours). | P6 |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |
| `updated_at` | timestamptz | no |  | Last change time, maintained by a trigger. | - |

### `recovery_codes`

Hashed single-use two-factor recovery codes (identity-and-auth.md section 6). No policy and no grant: only definer code reads it.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `profile_id` | uuid | no | FK | Owner of the code. | P6 |
| `code_hash` | text | no |  | Salted hash of the code. The code itself is shown once and never stored. | P6 |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |
| `used_at` | timestamptz | yes |  | Set when used. | P6 |

### `role_assignments`

The only source of permissions. A role with a scope (school, stream, subject in stream, date range) and validity dates (ADR-0002, BR-003). duty_teacher is never stored here, it comes from duty_roster.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `membership_id` | uuid | no | FK | The staff membership concerned. References `memberships`. | - |
| `role` | app_role | no |  | One of the 11 school roles of roles-and-permissions.md. Not duty_teacher. Values: `school_admin`, `head_teacher`, `deputy_head`, `chief_academic`, `assistant_academic`, `senior_discipline`, `assistant_discipline`, `duty_teacher`, `class_teacher`, `subject_teacher`, `storekeeper`. | P1 |
| `scope_kind` | scope_kind | no |  | school, stream, subject_in_stream or date_range. class_teacher needs stream, subject_teacher needs subject_in_stream. Values: `school`, `stream`, `subject_in_stream`, `date_range`. | P1 |
| `stream_id` | uuid | yes | FK | Stream of the scope, when the scope has one. | - |
| `subject_id` | uuid | yes | FK | Subject of the scope, for subject_in_stream. | - |
| `valid_from` | date | no |  | First day the assignment counts, judged in the school time zone. | - |
| `valid_to` | date | yes |  | Last day, null while open. Closing is the way to revoke (no delete). | - |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |

### `school_settings`

Behaviour switches of one school: lesson entry mode, back-date limit, reschedule limit, quiet hours, retention windows, roles that need two-factor, working days and opening hours, SLA overrides.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `school_id` | uuid | no | PK FK | Primary key and tenant. One settings row per school. References `schools`. | - |
| `lesson_entry_mode` | lesson_entry_mode | no |  | Who may key lesson records and documents (FR-LES-007). Values: `teacher_self`, `academic_office`, `both`. | P5 |
| `backdate_days` | smallint | no |  | School days a routine record may be entered late (FR-ATT-011, FR-LES-010). | P5 |
| `reschedule_limit` | smallint | no |  | Reschedules allowed before deputy_head must approve (BR-024). | P5 |
| `quiet_hours_start` | time | no |  | Start of the daily quiet period for push and SMS. | P5 |
| `quiet_hours_end` | time | no |  | End of the quiet period. | P5 |
| `live_window_years` | smallint | no |  | Previous academic years kept in full detail (ADR-0011). | P5 |
| `audit_retention_years` | smallint | no |  | Years the audit log is kept (BR-019). | P5 |
| `mfa_roles` | app_role[] | no |  | Roles that need an aal2 session when the person is flagged mfa_required. Default school_admin (FR-AUT-005). | P5 |
| `working_days` | smallint[] | no |  | ISO weekdays (1 = Monday) that are school days. Default Monday to Friday. A school with Saturday classes adds 6 (OQ-018). | P5 |
| `day_start` | time | no |  | Opening time. School hours for review deadlines are counted from here (ADR-0003). Default 07:30. | P5 |
| `day_end` | time | no |  | Closing time, after day_start. One school day is day_end minus day_start, 8 school hours by default. | P5 |
| `sla_hours_override` | jsonb | no |  | Per school deadline in school hours as {"attendance":{"2":3}}. Empty means the defaults of review_chains. | P5 |
| `updated_at` | timestamptz | no |  | Last change time, maintained by a trigger. | - |

### `schools`

One row per tenant. Country is fixed to TZ (ADR-0007), time zone and locale are stored so that "today" is judged per school (ADR-0014).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `name` | text | no |  | Display name. | P5 |
| `short_code` | text | no |  | Short unique code, lower case letters, digits, hyphen. | P5 |
| `country` | character(2) | no |  | ISO country. Only TZ is accepted in R1 to R3 (OQ-003). | P5 |
| `timezone` | text | no |  | IANA zone name, validated by trigger. Default Africa/Dar_es_Salaam, UTC+3, no DST. | P5 |
| `locale` | text | no |  | Default language: sw-TZ or en-TZ. | P5 |
| `status` | school_status | no |  | pilot, active, suspended (nobody signs in), archived. Values: `pilot`, `active`, `suspended`, `archived`. | P5 |
| `legal_hold` | boolean | no |  | When true the archive job skips this school (ADR-0011 item 8). | P5 |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |
| `updated_at` | timestamptz | no |  | Last change time, maintained by a trigger. | - |

### `support_grants`

Time-boxed, read-only access that a school gives to platform staff, at most 7 days, limited to named structure tables and approved counts, and void until head_teacher or deputy_head confirms it (FR-SCH-005).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `grantee_profile_id` | uuid | no | FK | The supporter who may read. | P6 |
| `granted_by_membership_id` | uuid | no | FK | The school_admin who granted the access. References `memberships`. | - |
| `read_only` | boolean | no |  | Always true. The check rejects false. | - |
| `scopes` | text[] | no |  | Tables the supporter may read. Only structure tables and attendance_summaries can be named, never students, marks, staff or lesson tables (check constraint). | - |
| `confirmed_by_membership_id` | uuid | yes | FK | The head_teacher or deputy_head who confirmed the grant. Different from the person who granted it. Set only by confirm_support_grant. References `memberships`. | P4 |
| `confirmed_at` | timestamptz | yes |  | When the grant was confirmed. Until then it gives no access. | - |
| `starts_at` | timestamptz | no |  | Start of access. | - |
| `expires_at` | timestamptz | no |  | End of access. At most 7 days after the start. | - |
| `revoked_at` | timestamptz | yes |  | Set when the school revokes early. | - |

## Academic structure

Diagram: [er-academic-structure.md](er-academic-structure.md).

### `academic_years`

An academic year with start and end dates. Years of one school cannot overlap.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `name` | text | no |  | Label such as 2027. | - |
| `starts_on` | date | no |  | First day of the year. | - |
| `ends_on` | date | no |  | Last day of the year. | - |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |

### `class_subjects`

Which subject is taught at which level. Topics hang off this pair (FR-ORG-004).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `level_id` | uuid | no | FK | Reference to `levels`. | - |
| `subject_id` | uuid | no | FK | Reference to `subjects`. | - |

### `duty_roster`

Who is the teacher on duty in a date range (FR-ORG-006). The only source of the duty_teacher role.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `membership_id` | uuid | no | FK | The staff membership concerned. References `memberships`. | - |
| `starts_on` | date | no |  | First day on duty. | - |
| `ends_on` | date | no |  | Last day on duty. | - |

### `holidays`

Public, school and exam days when no entry is expected (FR-ORG-007).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `on_date` | date | no |  | The non-school day. | - |
| `name` | text | no |  | Name of the holiday. | - |
| `kind` | holiday_kind | no |  | public, school or exam. Values: `public`, `school`, `exam`. | - |

### `levels`

Form I to Form VI, with stage O (ordinary) or A (advanced) derived from the ordinal (FR-ORG-002).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `code` | text | no |  | F1 to F6. | - |
| `name` | text | no |  | Display name, Form I to Form VI. | - |
| `ordinal` | smallint | no |  | 1 to 6. | - |
| `stage` | level_stage | no |  | O for ordinals 1 to 4, A for 5 and 6. Values: `O`, `A`. | - |

### `periods`

The period grid of the school day (start and end time).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `period_no` | smallint | no |  | Order in the day. | - |
| `label` | text | no |  | Short label such as P1. | - |
| `starts_at` | time | no |  | Start time in the school time zone. | - |
| `ends_at` | time | no |  | End time. | - |

### `streams`

A stream of a level in an academic year (for example Form II A). Soft deleted by deleted_at.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `level_id` | uuid | no | FK | Level of the stream. | - |
| `academic_year_id` | uuid | no | FK | Year of the stream. Enrolments must agree with it. | - |
| `name` | text | no |  | Stream letter or name, for example A. | - |
| `is_active` | boolean | no |  | Inactive streams stay for history. | - |
| `deleted_at` | timestamptz | yes |  | Soft delete marker. Queries for the app filter on null. | - |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |

### `subjects`

Subjects of the school (FR-ORG-003).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `name` | text | no |  | Subject name. | - |
| `code` | text | yes |  | Optional short code. | - |
| `deleted_at` | timestamptz | yes |  | Soft delete marker. Queries for the app filter on null. | - |

### `subtopics`

Syllabus subtopics. Topic coverage is counted against these (BR-034).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `topic_id` | uuid | no | FK | Parent topic. | - |
| `title` | text | no |  | Subtopic title. | - |
| `position` | integer | no |  | Order within the topic. | - |
| `deleted_at` | timestamptz | yes |  | Soft delete marker. Queries for the app filter on null. | - |

### `terms`

Two or three terms per year (FR-ORG-001). The current term is derived from the date, there is no "current" flag.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `academic_year_id` | uuid | no | FK | The year the term lies in (trigger checks the dates). | - |
| `term_no` | smallint | no |  | 1, 2 or 3. | - |
| `starts_on` | date | no |  | First day of term. | - |
| `ends_on` | date | no |  | Last day of term. | - |

### `timetable_slots`

A weekly slot: stream, subject, teacher, period, weekday, effective dates. Exclusion constraints reject clashes of teacher, stream and room (FR-ORG-005).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `term_id` | uuid | no | FK | Reference to `terms`. | - |
| `stream_id` | uuid | no | FK | Reference to `streams`. | - |
| `subject_id` | uuid | no | FK | Reference to `subjects`. | - |
| `teacher_membership_id` | uuid | no | FK | The teacher concerned (who taught). Excluded from reviewing it. References `memberships`. | - |
| `period_id` | uuid | no | FK | Reference to `periods`. | - |
| `weekday` | smallint | no |  | ISO weekday, 1 is Monday. | - |
| `room` | text | yes |  | Optional room, used for clash detection. | - |
| `valid_from` | date | no |  | First date the slot applies. | - |
| `valid_to` | date | yes |  | Last date, null while open. | - |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |

### `topics`

Syllabus topics of a subject at a level, ordered.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `class_subject_id` | uuid | no | FK | Subject at a level the topic belongs to. | - |
| `title` | text | no |  | Topic title. | - |
| `position` | integer | no |  | Order within the subject and level. | - |
| `deleted_at` | timestamptz | yes |  | Soft delete marker. Queries for the app filter on null. | - |

## Students and enrolment

Diagram: [er-students-enrolment.md](er-students-enrolment.md).

### `enrolments`

History of which stream a student belongs to. An exclusion constraint allows at most one enrolment on any date (BR-017). The roll of a stream on a day is derived from this table (ADR-0010).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `student_id` | uuid | no | FK | Reference to `students`. | - |
| `stream_id` | uuid | no | FK | Reference to `streams`. | - |
| `academic_year_id` | uuid | no | FK | Reference to `streams`. | - |
| `valid_from` | date | no |  | First day in the stream. | P2 |
| `valid_to` | date | yes |  | Exclusive end, null while enrolled. | P2 |
| `reason` | enrol_reason | no |  | Why the enrolment started. Values: `admission`, `promotion`, `repeat`, `transfer_in`, `readmission`, `stream_change`, `correction`. | P2 |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |

### `guardians`

A parent or guardian of one or more students of the same school. Minimal contact: a name and one phone number (ADR-0018 point 5). Read by school_admin, head_teacher, deputy_head, the discipline masters and the class teacher of a student on the roll of the own stream. Not by subject teachers, the academic masters or the storekeeper (T21.12 to T21.18). Removed by pseudonymisation when no student is left (T21.85).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `full_name` | text | no |  | Name of the guardian, 2 to 120 characters. | P2 |
| `phone_e164` | text | yes |  | One phone number in international format (BR-037). Null when the school has none. | P2 |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |
| `updated_at` | timestamptz | no |  | Last change time, maintained by a trigger. | - |

### `student_flag_dismissals`

A teacher or master dismisses an at-risk flag with a written reason (ADR-0018 consequences). The flag is a prompt, not a fact about the child. The date is set by the database. The flag returns when a later absence is approved. No medical detail (BR-012). Deleted by pseudonymisation because the reason is free text.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `student_id` | uuid | no | FK | Reference to `students`. | - |
| `dismissed_on` | date | no |  | Day of the dismissal in the school time zone, set by a trigger, never by the caller. | P3 |
| `reason` | text | no |  | Why the flag is not acted on, 10 to 300 characters. May name people by accident, hence P3. | P3 |
| `dismissed_by_membership_id` | uuid | no | FK | Who dismissed it. References `memberships`. | P4 |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |

### `student_guardians`

Link between a student and a guardian: relationship, whether the guardian is the primary contact, and the reference of the consent the school holds on paper. One primary guardian at a time per student (partial unique index). The link is ended, not deleted, while the student is on roll. Deleted by pseudonymisation.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `school_id` | uuid | no | PK FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `student_id` | uuid | no | PK FK | Reference to `students`. | P2 |
| `guardian_id` | uuid | no | PK FK | Reference to `guardians`. Must belong to the same school (composite key). | P2 |
| `relationship` | guardian_relationship | no |  | mother, father, grandparent, sibling, aunt_uncle, guardian or other. Values: `mother`, `father`, `grandparent`, `sibling`, `aunt_uncle`, `guardian`, `other`. | P2 |
| `is_primary` | boolean | no |  | The first person to contact. At most one active primary per student. | P2 |
| `consent_ref` | text | yes |  | Reference of the paper form the school holds (form number or register line), not a scan. Set together with `consent_on`. | P2 |
| `consent_on` | date | yes |  | Date the guardian signed. Set together with `consent_ref`. | P2 |
| `ended_on` | date | yes |  | Date the link ended. A primary link cannot be ended (end it after naming another primary). | P2 |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |

### `student_measure_settings`

Thresholds of the derived student measures, one row per school, created with the school. The column names are the settings keys of [derived-student-measures.md](derived-student-measures.md). The views read them, no number is typed in a view. Only school_admin changes them, every change is audited by field name.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `school_id` | uuid | no | PK FK | Primary key and tenant. One row per school. References `schools`. | - |
| `consecutive_absence_days` | smallint | no |  | Consecutive marked days absent (any status except present) that raise the consecutive flag. Default 3, allowed 2 to 30. | P5 |
| `repeated_absence_window_days` | smallint | no |  | Size of the window, in the student's own marked days, for repeated unexcused absence. Default 20, allowed 5 to 90. | P5 |
| `repeated_absence_count` | smallint | no |  | Unexcused days in that window that raise the repeated flag. Default 5, allowed 2 to 40, not above the window. | P5 |
| `pattern_window_days` | smallint | no |  | Window for the weekday pattern. Default 40, allowed 10 to 120. | P5 |
| `pattern_min_absences` | smallint | no |  | Unexcused days needed in the pattern window before a pattern is reported. Default 4, allowed 3 to 20. | P5 |
| `pattern_share_pct` | smallint | no |  | Share of those days that must fall on one weekday. Default 60, allowed 40 to 100. | P5 |
| `trend_window_days` | smallint | no |  | Size of each of the two windows compared for the trend. Default 20, allowed 5 to 60. | P5 |
| `trend_drop_points` | smallint | no |  | Fall in attendance rate, in percentage points, that raises the trend flag. Default 10, allowed 1 to 50. | P5 |
| `rate_floor_pct` | smallint | no |  | Term attendance rate below which the low-rate flag is raised. Default 80, allowed 50 to 99. | P5 |
| `min_days_for_rate` | smallint | no |  | Marked days needed in the term before the low-rate flag can fire. Default 10, allowed 1 to 60. | P5 |
| `rate_excludes_excused` | boolean | no |  | When true, permitted and sick days leave the denominator of the rate. Default false. | P5 |
| `updated_at` | timestamptz | no |  | Last change time, maintained by a trigger. | - |

### `student_status_events`

History of what happened to a student: admission, transfer in or out, promotion, repeat, graduation, discontinuation, readmission, death (ADR-0018 point 2). Append only. A trigger checks the transition (state machine in [state-diagrams-reference.md](state-diagrams-reference.md) section 7), fills `from_status` and `to_status`, moves `students.status` and ends the open enrolment when the student leaves. Read by school_admin, head_teacher, deputy_head and the class teacher of a student on the roll. Only school_admin records events. No medical detail (BR-012).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `student_id` | uuid | no | FK | Reference to `students`. | P2 |
| `kind` | student_event_kind | no |  | What happened. Values: `admission`, `transfer_in`, `transfer_out`, `promoted`, `repeated`, `graduated`, `discontinued`, `readmitted`, `deceased`. | P2 |
| `effective_on` | date | no |  | First day of the new state. A leaving event ends the roll on this day. Not in the future, not before the previous event. | P2 |
| `from_status` | student_status | yes |  | Status before the event. Written by the trigger, null for the first event. | P2 |
| `to_status` | student_status | no |  | Status after the event. Written by the trigger. | P2 |
| `other_school_name` | text | yes |  | Name of the other school for a transfer, as free text. No link across schools (ADR-0010 point 7). Cleared by pseudonymisation. | P2 |
| `reason` | text | yes |  | Short reason, 3 to 300 characters, required for discontinued. No medical detail (BR-012). Cleared by pseudonymisation. | P2 |
| `recorded_by_membership_id` | uuid | no | FK | Who recorded it. References `memberships`. | P4 |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |

### `students`

A student of one school, the central entity (ADR-0018). Name parts are the source and `full_name` is generated from them. Sex is M or F (BR-016). No photo, no national id (NFR-PRI-002), no illness detail (BR-012). Guardians are in `guardians` and `student_guardians`, history in `student_status_events`. `status` is the current state and cannot be written by users: only the event trigger moves it. Pseudonymised by the retention job (ADR-0011).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `admission_no` | text | no |  | School admission number. Unique per school. After pseudonymisation a hash. | P2 |
| `first_name` | text | no |  | Given name, 1 to 60 characters. After pseudonymisation `Student`. | P2 |
| `middle_name` | text | yes |  | Optional second name. Removed by pseudonymisation. | P2 |
| `last_name` | text | no |  | Family name, 1 to 60 characters. After pseudonymisation a code. | P2 |
| `full_name` | text | no |  | Generated and stored from the three parts (first, middle, last). Cannot be written, so it cannot drift from the parts. | P2 |
| `sex` | sex_code | no |  | M or F (BR-016, OQ-005). Values: `M`, `F`. | P2 |
| `date_of_birth` | date | yes |  | Optional, off by default. | P2 |
| `status` | student_status | no |  | Current state: active, transferred, withdrawn, graduated, deceased. Moved only by the trigger of `student_status_events`. Values: `active`, `transferred`, `withdrawn`, `graduated`, `deceased`. | P2 |
| `pseudonymised_at` | timestamptz | yes |  | When the name and number were replaced. | P2 |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |
| `updated_at` | timestamptz | no |  | Last change time, maintained by a trigger. | - |

## Attendance

Diagram: [er-attendance.md](er-attendance.md).

### `absentee_followups`

Discipline follow-up of an absent student: contact made, outcome, next action date (FR-ATT-007). Only for a student marked absent in the approved marks of the session. No medical detail (BR-012).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `session_id` | uuid | no | FK | The attendance session that shows the student absent. | - |
| `student_id` | uuid | no | FK | The absent student. A trigger requires a non-present mark in the approved marks of the session. | P2 |
| `contact_kind` | text | no |  | phone, visit, letter or none (no contact made yet). | P3 |
| `contacted_on` | date | yes |  | Date of the contact. Required unless contact_kind is none. | P3 |
| `outcome` | text | no |  | pending, reached_guardian, not_reached, returned_to_school, transferred or other. | P3 |
| `next_action_on` | date | yes |  | Date of the next step. Not before the contact date. | P3 |
| `note` | text | yes |  | Short free text, no medical detail. Cleared when the student is pseudonymised. | P3 |
| `entered_by_membership_id` | uuid | no | FK | Who keyed the record. Excluded from reviewing it (BR-004). References `memberships`. | P4 |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |
| `updated_at` | timestamptz | no |  | Last change time, maintained by a trigger. | - |

### `attendance_marks`

One mark per student on the roll, per revision. Totals are counted from these rows (BR-006). Frozen once the session is submitted.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `school_id` | uuid | no | PK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `session_id` | uuid | no | PK FK | Reference to `attendance_sessions`. | - |
| `revision_no` | integer | no | PK | Marks set. Part of the key. | - |
| `student_id` | uuid | no | PK FK | Reference to `students`. | - |
| `status` | attendance_status | no |  | present, truant, permitted or sick. No reason text, no diagnosis (BR-012). Values: `present`, `truant`, `permitted`, `sick`. | P3 |
| `marked_at` | timestamptz | no |  | When the mark was made or last changed. | P3 |

### `attendance_sessions`

One attendance record per stream and school day (BR-010). Holds workflow state and revision pointers, never counts.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `stream_id` | uuid | no | FK | Reference to `streams`. | - |
| `day` | date | no |  | The school day. | - |
| `status` | review_status | no |  | draft, submitted, returned, approved or revising (state-machines.md section 1). Values: `draft`, `submitted`, `returned`, `approved`, `revising`. (A check allows only these values of the shared `review_status` type.) | - |
| `revision_no` | integer | no |  | Newest marks set. Starts at 1, a correction adds 1. | - |
| `approved_revision_no` | integer | yes |  | The marks set that reports use. Null until the first approval (BR-009). | - |
| `submission_no` | integer | no |  | Counter raised at each submission. The reviewer passes the number seen, a mismatch means "already reviewed" (BR-029). | - |
| `revision_reason` | text | yes |  | Why a correction was requested (10 to 500 characters). | P3 |
| `entered_by_membership_id` | uuid | no | FK | Who keyed the record. Excluded from reviewing it (BR-004). References `memberships`. | - |
| `submitted_by_membership_id` | uuid | yes | FK | Who submitted it. Excluded from reviewing it. References `memberships`. | - |
| `submitted_at` | timestamptz | yes |  | Server time of the latest submission. Starts the SLA. | - |
| `approved_at` | timestamptz | yes |  | Server time of the latest approval. | - |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |
| `updated_at` | timestamptz | no |  | Last change time, maintained by a trigger. | - |

### `attendance_summaries`

Approved figures per session and sex, written by the review function from the marks. The count-only view for roles without names and the archive tier (ADR-0011). A check keeps enrolled equal to the sum of the four statuses.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `school_id` | uuid | no | PK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `session_id` | uuid | no | PK FK | Reference to `attendance_sessions`. | - |
| `sex` | sex_code | no | PK | M or F. One row per sex. Values: `M`, `F`. | - |
| `stream_id` | uuid | no | FK | Reference to `streams`. | - |
| `day` | date | no |  | Copy of the session day. | - |
| `revision_no` | integer | no |  | The approved marks set the figures come from. | - |
| `enrolled` | integer | no |  | Students of that sex on the roll. Equals the sum of the four statuses (check). | - |
| `present` | integer | no |  | Count of present. | - |
| `truant` | integer | no |  | Count of truant. | - |
| `permitted` | integer | no |  | Count of permitted. | - |
| `sick` | integer | no |  | Count of sick. | - |
| `approved_at` | timestamptz | no |  | When the figures were written. | - |

### `staff_attendance`

Daily attendance of staff, entered by the discipline masters (their own by the other master or by deputy_head) and reviewed by deputy_head, then head_teacher (FR-STF-001 to FR-STF-005). Nobody enters their own.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `membership_id` | uuid | no | FK | The staff membership concerned. References `memberships`. | - |
| `day` | date | no |  | The day. | - |
| `presence` | staff_presence | no |  | present, late or absent. Values: `present`, `late`, `absent`. | P4 |
| `absence_reason` | staff_absence_reason | yes |  | Category when absent: sick, permitted, official_duty, unexcused. Category only. Values: `sick`, `permitted`, `official_duty`, `unexcused`. | P4 |
| `status` | review_status | no |  | draft, submitted, returned or approved (the check allows no other value). Values: `draft`, `submitted`, `returned`, `approved`. (A check allows only these values of the shared `review_status` type.) | - |
| `submission_no` | integer | no |  | Counter raised at each submission. The reviewer passes the number seen, a mismatch means "already reviewed" (BR-029). | - |
| `entered_by_membership_id` | uuid | no | FK | Who keyed the record. Excluded from reviewing it (BR-004). References `memberships`. | P4 |
| `submitted_at` | timestamptz | yes |  | Starts the SLA. | - |
| `approved_at` | timestamptz | yes |  | When approved. | - |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |

## Lesson records and exercises

Diagram: [er-teaching.md](er-teaching.md).

### `exercises`

Exercise compliance of a lesson record: given, how many, marked, feedback (FR-LES-003). Warnings only, never blockers.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `lesson_record_id` | uuid | no | FK | Reference to `lesson_records`. | - |
| `given` | boolean | no |  | Whether an exercise was given. | P4 |
| `exercise_count` | smallint | no |  | Number of exercises. | P4 |
| `marked` | boolean | no |  | Whether the work was marked. | P4 |
| `feedback_given` | boolean | no |  | Whether feedback was given to students. | P4 |
| `updated_at` | timestamptz | no |  | Last change time, maintained by a trigger. | - |

### `lesson_records`

Outcome of one timetable period on one date: taught or not taught, with topic or reason. entered_by and teacher are separate (FR-LES-007). A revision waits in pending_revision while the approved content stays effective (BR-009).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `slot_id` | uuid | no | FK | The timetable period. | - |
| `occurrence_date` | date | no |  | The date of the period. The weekday must match the slot. | - |
| `status` | review_status | no |  | draft, submitted, returned, approved or revising (state-machines.md section 2). Values: `draft`, `submitted`, `returned`, `approved`, `revising`. (A check allows only these values of the shared `review_status` type.) | - |
| `outcome` | lesson_outcome | yes |  | taught or not_taught. Null only while a draft. Values: `taught`, `not_taught`. | P4 |
| `topic_id` | uuid | yes | FK | Syllabus topic covered, must belong to the subject and level of the slot. | - |
| `subtopic_id` | uuid | yes | FK | Syllabus subtopic covered. | - |
| `missed_reason` | missed_reason | yes |  | Category when not taught: teacher_absent, teacher_late, students_absent, event, exam, no_room, public_holiday, other. Values: `teacher_absent`, `teacher_late`, `students_absent`, `event`, `exam`, `no_room`, `public_holiday`, `other`. | P4 |
| `note` | text | yes |  | Short free text, at most 500 characters. The app warns against names and health details. | P4 |
| `document_id` | uuid | yes | FK | The plan that covers the lesson, if any (FR-LES-004). | - |
| `teacher_membership_id` | uuid | no | FK | The teacher concerned (who taught). Excluded from reviewing it. References `memberships`. | P4 |
| `entered_by_membership_id` | uuid | no | FK | Who keyed the record. Excluded from reviewing it (BR-004). References `memberships`. | P4 |
| `pending_revision` | jsonb | yes |  | Proposed content of a revision (keys outcome, topic_id, subtopic_id, missed_reason, note, document_id). Applied on approval, cleared on withdrawal or rejection. | P4 |
| `revision_reason` | text | yes |  | Why the approved record is being corrected. | P4 |
| `submission_no` | integer | no |  | Counter raised at each submission. The reviewer passes the number seen, a mismatch means "already reviewed" (BR-029). | - |
| `submitted_at` | timestamptz | yes |  | Starts the SLA. | - |
| `approved_at` | timestamptz | yes |  | First approval time. Head reads only rows where this is set. | - |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |
| `updated_at` | timestamptz | no |  | Last change time, maintained by a trigger. | - |

## Missed-lesson follow-up and compensation

Diagram: [er-followup-compensation.md](er-followup-compensation.md).

### `followup_events`

Append-only history of the case: explanation, every promise and reschedule, make-up report, confirmation, waiver, close (BR-024).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `followup_id` | uuid | no | FK | Reference to `lesson_followups`. | - |
| `kind` | text | no |  | created, explanation, promise, reschedule, makeup_reported, confirmed, report_rejected, waiver_requested, waived, closed. | - |
| `from_state` | followup_state | yes |  | State before. Values: `recorded`, `explanation_received`, `promised`, `makeup_reported`, `compensated`, `waived`, `closed`. | - |
| `to_state` | followup_state | no |  | State after. Values: `recorded`, `explanation_received`, `promised`, `makeup_reported`, `compensated`, `waived`, `closed`. | - |
| `actor_membership_id` | uuid | yes | FK | Who acted. Null means the system. References `memberships`. | P4 |
| `promised_at` | timestamptz | yes |  | The promised time of a promise or reschedule. Every one is kept. | P4 |
| `note` | text | yes |  | Short note, at most 500 characters. | P4 |
| `at` | timestamptz | no |  | Event time. | - |

### `lesson_followups`

The missed-lesson case opened when a not_taught record is approved (FR-FUP-001). Overdue is derived in the view lesson_followup_status.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `lesson_record_id` | uuid | no | FK | Reference to `lesson_records`. | - |
| `state` | followup_state | no |  | recorded, explanation_received, promised, makeup_reported, compensated, waived or closed. Overdue is derived. Values: `recorded`, `explanation_received`, `promised`, `makeup_reported`, `compensated`, `waived`, `closed`. | - |
| `explanation_kind` | text | yes |  | verbal or letter. | P4 |
| `promised_at` | timestamptz | yes |  | Promised make-up time, must be in the future when recorded (BR-021). | P4 |
| `reschedule_count` | smallint | no |  | Number of reschedules. Above reschedule_limit needs deputy_head (BR-024). | - |
| `makeup_lesson_record_id` | uuid | yes | FK | Reference to `lesson_records`. | - |
| `makeup_reported_at` | timestamptz | yes |  | When the teacher reported the make-up lesson. | - |
| `confirmed_by_membership_id` | uuid | yes | FK | Who confirmed the make-up lesson. References `memberships`. | P4 |
| `confirmed_without_teacher_report` | boolean | no |  | True when chief_academic or deputy_head confirmed for a teacher without a working account (BR-020). | - |
| `waiver_reason` | text | yes |  | Reason for a waiver (BR-025). | P4 |
| `waiver_requested_by_membership_id` | uuid | yes | FK | Who opened the waiver. References `memberships`. | P4 |
| `waiver_requested_role` | app_role | yes |  | chief_academic or deputy_head. The other one completes the waiver. Values: `school_admin`, `head_teacher`, `deputy_head`, `chief_academic`, `assistant_academic`, `senior_discipline`, `assistant_discipline`, `duty_teacher`, `class_teacher`, `subject_teacher`, `storekeeper`. | - |
| `head_comment` | text | yes |  | Comment of head_teacher, required to close (BR-026). | P4 |
| `closed_at` | timestamptz | yes |  | When closed. | - |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |
| `updated_at` | timestamptz | no |  | Last change time, maintained by a trigger. | - |

## Documents

Diagram: [er-documents.md](er-documents.md).

### `document_versions`

A version of a document with its own review state and a database-generated storage path. A paper-only version has no file (FR-DOC-003).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `document_id` | uuid | no | FK | The logical document. | - |
| `version_no` | integer | no |  | 1, 2, ... Unique per document. | - |
| `status` | review_status | no |  | draft, submitted, returned, approved or superseded (state-machines.md section 3). Values: `draft`, `submitted`, `returned`, `approved`, `superseded`. (A check allows only these values of the shared `review_status` type.) | - |
| `paper_only` | boolean | no |  | True when only the flag "plan exists on paper" is recorded. Set by chief_academic only. | - |
| `storage_path` | text | yes |  | school/owner/document/version.ext, generated by the database. The only path storage policies accept. | - |
| `file_label` | text | yes |  | Original file name, sanitised, at most 100 characters. Display only. | P4 |
| `mime_type` | text | yes |  | PDF, DOC, DOCX, JPEG or PNG. No macro files (FR-DOC-007). | - |
| `size_bytes` | bigint | yes |  | At most 10 MB (OQ-020). | - |
| `sha256` | text | yes |  | Checksum supplied at attach time. | - |
| `attached_at` | timestamptz | yes |  | When the file was attached. Submission needs it unless paper only. | - |
| `submission_no` | integer | no |  | Counter raised at each submission. The reviewer passes the number seen, a mismatch means "already reviewed" (BR-029). | - |
| `entered_by_membership_id` | uuid | no | FK | Who keyed the record. Excluded from reviewing it (BR-004). References `memberships`. | P4 |
| `submitted_at` | timestamptz | yes |  | Starts the SLA. | - |
| `approved_at` | timestamptz | yes |  | When approved. | - |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |

### `documents`

A lesson plan or scheme of work as a logical document: metadata, owner, who keyed it. Files live in document_versions.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `kind` | doc_kind | no |  | lesson_plan or scheme_of_work. Values: `lesson_plan`, `scheme_of_work`. | - |
| `title` | text | no |  | Title. | P4 |
| `subject_id` | uuid | no | FK | Subject. | - |
| `stream_id` | uuid | yes | FK | Optional stream. | - |
| `term_id` | uuid | no | FK | Term. | - |
| `owner_membership_id` | uuid | no | FK | The teacher who owns the document. References `memberships`. | P4 |
| `entered_by_membership_id` | uuid | no | FK | Who keyed the record. Excluded from reviewing it (BR-004). References `memberships`. | P4 |
| `removed_at` | timestamptz | yes |  | Marks the document removed. A job deletes files after retention. | - |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |
| `updated_at` | timestamptz | no |  | Last change time, maintained by a trigger. | - |

## Communications

Diagram: [er-communications.md](er-communications.md).

### `announcements`

Announcements to all staff, a role, or the class teachers of a level (FR-ANN-001).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `author_membership_id` | uuid | no | FK | The author. References `memberships`. | P4 |
| `title` | text | no |  | Title. | P4 |
| `body` | text | no |  | Text, at most 2000 characters. The app warns against health details. | P4 |
| `audience` | announcement_audience | no |  | all_staff, role or class_teachers_of_level. Values: `all_staff`, `role`, `class_teachers_of_level`. | - |
| `audience_role` | app_role | yes |  | Role of the audience when audience is role. Values: `school_admin`, `head_teacher`, `deputy_head`, `chief_academic`, `assistant_academic`, `senior_discipline`, `assistant_discipline`, `duty_teacher`, `class_teacher`, `subject_teacher`, `storekeeper`. | - |
| `audience_level_id` | uuid | yes | FK | Level when the audience is the class teachers of a level. | - |
| `pinned` | boolean | no |  | Shown first. | - |
| `expires_at` | timestamptz | yes |  | Hidden from readers after this time. | - |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |

### `device_tokens`

Push tokens of a person device. Person-scoped, removed on sign-out or after 60 days idle.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `profile_id` | uuid | no | FK | Owner of the device. | P6 |
| `platform` | text | no |  | android or web. | P6 |
| `token` | text | no |  | Push token. | P6 |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |
| `last_seen_at` | timestamptz | no |  | Tokens idle for 60 days are removed. | P6 |

### `duty_reports`

Daily conduct report of the teacher on duty: categories plus short text, no medical detail (FR-ANN-002).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `duty_date` | date | no |  | The duty day. Must be today at insert. | - |
| `author_membership_id` | uuid | no | FK | The author. References `memberships`. | P4 |
| `categories` | text[] | no |  | Categories: discipline, cleanliness, punctuality, safety, facilities, general, other. | P3 |
| `body` | text | yes |  | Short text, at most 1000 characters, no medical detail. | P3 |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |

### `notification_outbox`

Queue of push and SMS deliveries for the notification worker. No user access.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `notification_id` | uuid | no | FK | The notification to deliver. | - |
| `channel` | notification_channel | no |  | push or sms. Values: `push`, `sms`. | - |
| `status` | outbox_status | no |  | pending, sent, failed, skipped_quiet_hours, cancelled. Values: `pending`, `sent`, `failed`, `skipped_quiet_hours`, `cancelled`. | - |
| `attempts` | smallint | no |  | Delivery attempts so far. | - |
| `send_after` | timestamptz | no |  | Earliest delivery time, moved out of quiet hours by the worker. | - |
| `sent_at` | timestamptz | yes |  | When delivered. | - |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |

### `notifications`

In-app notification: a code, an entity type and an id. Never carries names or free text.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `recipient_membership_id` | uuid | no | FK | The person notified. References `memberships`. | - |
| `kind` | text | no |  | Code such as review.needed. The client builds the text. | P6 |
| `entity_type` | text | no |  | Type of the entity, for example attendance. | - |
| `entity_id` | uuid | no |  | Id of the entity to open. | - |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |
| `read_at` | timestamptz | yes |  | When the recipient read it. | P6 |

## Audit, review control and idempotency

Diagram: [er-audit.md](er-audit.md).

### `audit_log`

Append-only, monthly partitions, identifiers only (ADR-0015). Written by one definer function in the same transaction as the action.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | bigint | no | PK | Order of writing. Primary key with at. | - |
| `school_id` | uuid | yes | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `at` | timestamptz | no | PK | Server time. Partition key. | - |
| `actor_profile_id` | uuid | yes |  | Who acted, null for the system. | P6 |
| `actor_kind` | text | no |  | user, system, platform_admin or support_grant. | P6 |
| `event` | text | no |  | Code from the fixed list in private.audit_event_ok. | - |
| `entity_type` | text | no |  | Kind of entity. | - |
| `entity_id` | uuid | yes |  | Id of the entity. | - |
| `detail` | jsonb | yes |  | Allow-listed keys only: from, to, level, basis, fields, count, decision, revision, role, reason_code, kind. Never names, free text, phones or emails. | P6 |
| `request_id` | uuid | yes |  | Link to the idempotency receipt. | P6 |

### `client_requests`

Idempotency receipts, primary key (school_id, request_id), with a hash of the request and the stored response. Kept 30 days (ADR-0009).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `school_id` | uuid | no | PK FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `request_id` | uuid | no | PK | Client generated id of the request. Primary key with school_id. | P6 |
| `profile_id` | uuid | no |  | Caller. | P6 |
| `fn` | text | no |  | Name of the function called. | - |
| `request_hash` | text | no |  | Hash of function name and arguments. Same id with another hash is an error. | P6 |
| `response` | jsonb | yes |  | Stored response, ids only. | P6 |
| `created_at` | timestamptz | no |  | Insert time (UTC). | - |

### `evening_reports`

One generated evening report per school and date. Payload holds ids and counts only (FR-RPT-001).

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `report_date` | date | no |  | The school date. | - |
| `generated_at` | timestamptz | no |  | When generated. | - |
| `payload` | jsonb | no |  | Lists of ids and counts, no names. | P4 |

### `review_chains`

Reference data: the reviewer chain per record type, SLA hours per level and which level is the head override.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `record_type` | review_record_type | no | PK | attendance, lesson, document or staff_attendance. Primary key with level. Values: `attendance`, `lesson`, `document`, `staff_attendance`. | - |
| `level` | smallint | no | PK | 1 to 4. | - |
| `role` | app_role | no |  | Role that reviews at this level. Values: `school_admin`, `head_teacher`, `deputy_head`, `chief_academic`, `assistant_academic`, `senior_discipline`, `assistant_discipline`, `duty_teacher`, `class_teacher`, `subject_teacher`, `storekeeper`. | - |
| `is_override` | boolean | no |  | True for the head_teacher last resort. Needs a written comment (BR-030). | - |
| `default_sla_hours` | integer | yes |  | School hours after submission before this level may act, counted on school days between opening and closing time. Null for level 1. One school day is 8 school hours at the default opening hours. | - |

### `review_events`

Every approve or return with the level used and the basis (normal, delegation, timeout, exclusion, vacant, override). Reasons live here as business history, not in audit_log.

| Column | Type | Null | Key | Description | PII |
|--------|------|------|-----|-------------|-----|
| `id` | uuid | no | PK | Surrogate key. | - |
| `school_id` | uuid | no | FK | Tenant. Part of every composite foreign key. References `schools`. | - |
| `record_type` | review_record_type | no |  | Type of the reviewed record. Values: `attendance`, `lesson`, `document`, `staff_attendance`. | - |
| `record_id` | uuid | no |  | Id of the record. Polymorphic, so no foreign key. school_id carries the tenant. | - |
| `submission_no` | integer | no |  | The submission reviewed. | - |
| `is_revision` | boolean | no |  | True when a revision was reviewed. | - |
| `decision` | review_decision | no |  | approve or return. Values: `approve`, `return`. | P4 |
| `reviewer_membership_id` | uuid | no | FK | Who reviewed. References `memberships`. | P4 |
| `subject_membership_id` | uuid | yes | FK | The author of the reviewed record, so they can read the outcome. References `memberships`. | P4 |
| `level` | smallint | no |  | Chain level used (1 to 4). | - |
| `basis` | review_basis | no |  | normal, delegation, timeout, exclusion, vacant or override. Values: `normal`, `delegation`, `timeout`, `exclusion`, `vacant`, `override`. | - |
| `reason` | text | yes |  | Written reason, 10 to 500 characters, required for return and override (BR-005, BR-030). May contain personal data by accident, hence P4. | P4 |
| `at` | timestamptz | no |  | Review time. | - |

## Views

| View | Purpose |
|------|---------|
| `attendance_counts` | Counts per session, revision and sex, derived from marks. `is_effective` marks the revision that reports use. Runs with the caller rights, so it returns rows only for roles that may read marks (BR-006). |
| `attendance_absentees` | Non-present marks with student names, per session and revision. Same visibility as the marks (need to know, FR-ATT-006). |
| `lesson_followup_status` | Follow-up rows plus `is_overdue`, derived from the clock (BR-021). |
| `student_attendance_days` | One row per student and marked school day from the approved marks set, with the term and `is_excused`. Base of every student measure. Same visibility as the marks. |
| `student_term_attendance` | Per student and term: marked, present, unexcused and excused days and `attendance_rate_pct`. Uses `student_measure_settings.rate_excludes_excused`. |
| `student_attendance_signals` | Per student: current absence streak, unexcused days in the window, weekday clustering, recent and previous rate, rate drop, and the four flags `consecutive_flag`, `repeated_flag`, `pattern_flag`, `trend_flag`. Thresholds come from `student_measure_settings`. |
| `student_at_risk` | Active students with at least one rule firing, with `reasons` and `is_dismissed`. A prompt for staff, not a fact (ADR-0018). |
| `student_enrolment_terms` | Enrolments split by term, with the form (level code) and stream. Term and form are derived here, not stored on `enrolments`. |

All eight views use `security_invoker = true`. A migration self-check fails if a view is created without it. The measures are defined in [derived-student-measures.md](derived-student-measures.md). None of them is stored and there is no materialized view.
