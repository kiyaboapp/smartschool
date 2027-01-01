# Functional requirements

ID scheme: `FR-<AREA>-NNN`. Priority is MoSCoW: **M** must, **S** should, **C** could. Release: **R1** pilot at one school (web, online), **R2** hardening (Android, offline, notifications, PDF), **R3** extensions. See [README](README.md) for the rules and the [roadmap](../09-roadmap/README.md) for release contents.

The **Source** column links each requirement to the source SRS ID. The source mapping is inferred from the digest order of the source requirement list (the SRS text is not redistributed here). Where the source had no requirement, the column says **new** and the gap is explained in [the source review](../00-source-review.md). Roles are named as in [roles-and-permissions.md](roles-and-permissions.md).

## Areas

| Area | Meaning |
|------|---------|
| AUT | Authentication and account security |
| SCH | School (tenant) and platform |
| USR | Staff accounts, roles, delegation |
| ORG | Academic structure: year, term, class, stream, subject, topic, timetable, duty, holidays |
| STU | Student roll, guardians, status history and derived measures |
| ATT | Student attendance |
| STF | Staff attendance |
| LES | Lesson records |
| DOC | Teaching documents |
| FUP | Missed-lesson follow-up and compensation |
| ANN | Announcements and conduct |
| RPT | Reports and retention |
| AUD | Audit |
| NTF | Notifications |
| SYN | Offline and sync |
| BOK | Textbooks |
| PRV | Privacy and data protection |

## AUT: Authentication

| ID | Requirement | Pri | Rel | Source |
|----|-------------|-----|-----|--------|
| FR-AUT-001 | A user signs in with phone number or email plus password. Usernames alone are not enough because they cannot receive resets. | M | R1 | A4 |
| FR-AUT-002 | A user can reset a forgotten password by one-time code sent to the registered phone or email. `school_admin` can also issue a one-time temporary password. Gap in source. | M | R1 | new |
| FR-AUT-003 | `school_admin` can suspend and reactivate an account. Suspension revokes active sessions within 5 minutes and blocks sign-in. | M | R1 | A4 |
| FR-AUT-004 | First sign-in forces a password change. Passwords follow NFR-SEC-005. | M | R1 | new |
| FR-AUT-005 | Two-factor authentication (authenticator app code, SMS code as fallback) is mandatory for `platform_admin` and `school_admin`. | M | R1 | NFR source item (2FA) |
| FR-AUT-006 | Two-factor authentication is mandatory for `head_teacher`, `deputy_head` and `chief_academic`, optional for others. | S | R2 | NFR source item (2FA) |
| FR-AUT-007 | Users see and can revoke their signed-in devices. Repeated failed sign-ins slow and then lock the account for a short period. | S | R2 | new |
| FR-AUT-008 | Public self-registration is disabled. Accounts are created only by `school_admin` or `platform_admin`. | M | R1 | A2 |

## SCH: School and platform

| ID | Requirement | Pri | Rel | Source |
|----|-------------|-----|-----|--------|
| FR-SCH-001 | `platform_admin` creates a school and invites its first `school_admin`. | M | R1 | A1 |
| FR-SCH-002 | School profile: name, school registration number, ownership (government, private, faith-based), levels offered (O-level, A-level), region, district, timezone (default Africa/Dar_es_Salaam), language default, logo. Country is fixed to Tanzania in R1 to R3. | M | R1 | A1 |
| FR-SCH-003 | Tenant isolation: a user of school A can never read or write school B data, enforced in the database. | M | R1 | acceptance test 1 |
| FR-SCH-004 | On termination a school can export all its data in open formats (CSV and PDF) and request deletion. A deletion request needs a second confirmation by `head_teacher` (OQ-030). Backups age out within 35 days. | S | R2 | new |
| FR-SCH-005 | `platform_admin` has no access to school content. Support access is a time-boxed grant issued by the school's `school_admin` to platform staff only, read-only, lasting at most 7 days (renewable by a new grant), limited to named structure tables and approved attendance counts (never student names, marks, staff records or lesson records), void until `head_teacher` or `deputy_head` confirms it, usable only in a two-factor session, and logged. | S | R2 | new |
| FR-SCH-006 | School status (pilot, active, suspended, archived) controls sign-in for the whole school. | S | R2 | new |

## USR: Users, roles, delegation

| ID | Requirement | Pri | Rel | Source |
|----|-------------|-----|-----|--------|
| FR-USR-001 | `school_admin` creates a staff account and membership (name, phone, email, job title, employment type, sex M or F). The account is created by a server-side function, never from the browser with privileged keys. | M | R1 | A2 |
| FR-USR-002 | Job title is free text shown in the UI. It grants no permission. Roles are assigned separately. | M | R1 | new |
| FR-USR-003 | `school_admin` assigns and revokes roles on a membership. One membership can hold several roles. Each assignment has scope and valid-from, valid-to dates. Changes are logged. | M | R1 | A3 |
| FR-USR-004 | `class_teacher` is assigned to one stream per assignment. `subject_teacher` is assigned to a subject in a stream. `duty_teacher` comes from the duty roster. | M | R1 | A3 |
| FR-USR-005 | The same person can belong to more than one school, with independent memberships and role assignments per school. Switching school is explicit. | S | R2 | new (multi-school) |
| FR-USR-006 | A reviewer can record a delegation (unavailable from date to date, optional named delegate). `deputy_head` or `head_teacher` can declare a reviewer unavailable for a date. | M | R1 | new (fixes C3 deadlock) |
| FR-USR-007 | Safeguards: the last `school_admin` of a school cannot be removed. A `school_admin` cannot grant a role to their own membership (another `school_admin`, or the platform through school creation, must do it), and a reviewer role granted to anyone is reported to `head_teacher`, `deputy_head` and the other `school_admin` holders and written to the audit log. Non-admins cannot assign roles at all (the policy allows only `school_admin`). A role assignment with no valid date range is rejected. | M | R1 | new |
| FR-USR-008 | Staff can be imported from CSV with a preview and row-level error report. | C | R2 | new |
| FR-USR-009 | Deactivating a membership (left the school) keeps their historic records and removes all roles. | M | R1 | new |

## ORG: Academic structure

| ID | Requirement | Pri | Rel | Source |
|----|-------------|-----|-----|--------|
| FR-ORG-001 | Academic year and terms are entities with start and end dates. Default two terms per year, configurable to three. Exactly one term is current. | M | R1 | new (B1 gap) |
| FR-ORG-002 | Classes (levels) Form I to Form VI (and optionally pre-primary and Standard I to VII in a later release), streams per class per year (for example Form II A), with an active flag. | M | R1 | B1 |
| FR-ORG-003 | Subjects per school, with applicable forms and optional subject code. | M | R1 | B1 |
| FR-ORG-004 | Topics and subtopics per subject per form, ordered, importable from a CSV syllabus. | M | R1 | B1 |
| FR-ORG-005 | Timetable: period grid (start and end times), entries linking stream, subject, teacher, period, weekday, effective dates. Clash detection for teacher, stream and room. Versioned per term. | M | R1 | B2 |
| FR-ORG-006 | Duty roster of `duty_teacher` by date range. | M | R1 | B2 |
| FR-ORG-007 | Holidays and non-school days, including public holidays, with a term-level calendar import. | M | R1 | B2 |
| FR-ORG-008 | End-of-term rollover copies the timetable as a draft. End-of-year promotion moves students and creates streams. | S | R2 | new |
| FR-ORG-009 | Date-specific timetable cover: a substitute teacher, a swap, or a cancelled period, without changing the base timetable. `assistant_academic` proposes, `chief_academic` accepts. | S | R2 | new |

## STU: Student roll, guardians, history and derived measures

The student is the central entity ([ADR-0018](../decisions/0018-student-as-central-entity.md)). The data model is in [schema.draft.sql](../04-data/schema.draft.sql) section 6, the measures in [derived-student-measures.md](../04-data/derived-student-measures.md), the status machine in [state-machines.md section 7](state-machines.md#7-student-status), the screens in [students.md](../05-ux/screens/students.md). FR-STU-001 to FR-STU-005 keep their numbers and meaning and are widened. FR-STU-006 onward are new.

| ID | Requirement | Pri | Rel | Source |
|----|-------------|-----|-----|--------|
| FR-STU-001 | A student roll per school: admission number (unique in the school), first name, optional middle name, last name, sex (M or F, see BR-016), date of birth optional (off by default), and the current status (active, transferred, withdrawn, graduated, deceased). The full name is generated from the name parts and cannot be typed, so the parts and the full name cannot differ. Status is never edited: it follows the recorded events (FR-STU-004, BR-040). | M | R1 | new (source has counts only) |
| FR-STU-002 | Enrolment links a student to a stream for an academic year with start and end dates. The history of enrolments is kept and a student has at most one enrolment at a time (BR-017). The "enrolled" figure for a date is derived from enrolments active on that date. The term and the form of an enrolment are derived from its stream and dates, not typed (BR-048). | M | R1 | B1 |
| FR-STU-003 | The roll can be imported from a CSV or spreadsheet file with a preview, a line-numbered error report, duplicate detection on admission number, and a choice to skip or stop on duplicates. Each imported student gets an admission event and an enrolment, so no student exists without history. A second upload of the same file creates no duplicates. | M | R1 | new |
| FR-STU-004 | `school_admin` records status events: admission, transfer in, transfer out, promoted, repeated, graduated, discontinued, readmitted, deceased. Events are append-only, follow the state machine (BR-040, BR-041), and keep the history. A leaving event ends the open enrolment on the event date. Nothing is deleted. Bulk promotion at year end stays FR-ORG-008. | M | R1 | new |
| FR-STU-005 | Student records are visible only to the roles in the field access table of [roles-and-permissions.md section 7](roles-and-permissions.md#7-student-data-by-role-and-field). Subject teachers read only the students of the streams where they teach and never read guardians, history or derived measures. Reasons for absence are categories, no diagnosis (BR-012). | M | R1 | new |
| FR-STU-006 | Guardians: `school_admin` records for a student one or more guardians with full name, one phone number in E.164 format (BR-037), relationship, primary flag (one active primary per student, BR-042), and the reference and date of the paper consent or notice form the school holds (both or neither). A guardian link is ended, not deleted, while the student is on the roll. No other guardian field exists (no email, address, national ID, workplace). | M | R1 | new |
| FR-STU-007 | Guardian contact is read only by `school_admin`, `head_teacher`, `deputy_head`, `senior_discipline`, `assistant_discipline`, and by `class_teacher` for students on the roll today of the own stream. Subject teachers, `chief_academic`, `assistant_academic`, `storekeeper` and `duty_teacher` read none. Only `school_admin` writes. Once a student leaves the roll the class teacher stops reading that guardian. A guardian phone number is never part of an export or a report. | M | R1 | new |
| FR-STU-008 | Student profile with a timeline: status events, enrolments by term and form, and attendance history, each shown to the roles that may read it (FR-STU-005, FR-STU-007, FR-STU-012). The events are read by `school_admin`, `head_teacher`, `deputy_head` and the class teacher of the student's current stream. Discipline masters and subject teachers do not read them. | M | R1 | new |
| FR-STU-009 | Student attendance history: the approved marks of one student by day with status and term, read by the roles that read marks (`deputy_head`, discipline masters, `head_teacher` for approved marks, `class_teacher` for the own stream). Only approved or revising sessions count (BR-043). | M | R1 | new |
| FR-STU-010 | Derived measures per student, computed when read and never stored (BR-043): attendance rate per term, consecutive absence, repeated unexcused absence in a window, weekday pattern of unexcused absence, trend, and a low-rate flag, as defined in [derived-student-measures.md](../04-data/derived-student-measures.md). Punctuality is not measured (BR-047). | S | R1 | new |
| FR-STU-011 | At-risk list: active students with at least one flag, with the reasons (`low_rate`, `consecutive_absence`, `repeated_absence`, `truancy_pattern`, `declining_trend`). The list is a prompt to staff, not a record of fact about a child, and says so on screen. A list for a class teacher holds the own stream. `head_teacher`, `deputy_head` and the discipline masters see the whole school. | S | R1 | new |
| FR-STU-012 | A class teacher, head, deputy or discipline master can dismiss a flag with a written reason of 10 to 300 characters. The date is set by the system. The flag returns when a later absence is approved (BR-046). The dismissal and its reason are kept. Subject teachers cannot dismiss. | S | R1 | new |
| FR-STU-013 | Thresholds of the derived measures are settings of the school, with defaults and allowed ranges in [derived-student-measures.md section 4](../04-data/derived-student-measures.md#4-thresholds-and-their-settings-keys). Only `school_admin` changes them, every change is audited by field name, and one school never affects another (BR-044). | S | R1 | new |
| FR-STU-014 | Duplicates: an admission number already in the school is refused. A student with the same name and date of birth as one in the same school gets a warning, and `school_admin` decides. No matching across schools exists (ADR-0010 point 7). | S | R1 | new |

## ATT: Student attendance

| ID | Requirement | Pri | Rel | Source |
|----|-------------|-----|-----|--------|
| FR-ATT-001 | `class_teacher` opens the form for the assigned stream and marks each enrolled student as present, truant, permitted or sick. Default is present: opening the form writes a present mark for every student on the roll, and the teacher changes the exceptions. | M | R1 | C1 |
| FR-ATT-002 | Totals per sex and status are derived from the marks. Enrolled equals present plus truant plus permitted plus sick, for each sex. A mismatch cannot exist. | M | R1 | C1 |
| FR-ATT-003 | `class_teacher` submits. The reviewer approves or returns with a written reason. The reviewer cannot change figures. | M | R1 | C3 |
| FR-ATT-004 | Fallback approver chain per [roles-and-permissions.md section 6](roles-and-permissions.md#6-approval-chains-and-the-fallback-approver-design), without depending on staff attendance. Deadlines are counted in school time from submission ([state-machines.md section 5](state-machines.md#5-fallback-approver-design)). | M | R1 | C3 |
| FR-ATT-005 | Aggregation per stream, class and school for a day, a range, a term. Multi-day figures report student-days and average daily attendance rate. | M | R1 | C2 |
| FR-ATT-006 | The list of absentees (name, status) is available to the roles in the matrix. | M | R1 | C4 |
| FR-ATT-007 | Discipline follow-up of absent students: contact made, outcome category, next action date. No health detail. | S | R2 | C5 |
| FR-ATT-008 | `senior_discipline` and `assistant_discipline` see which streams have not submitted by a cut-off time. | M | R1 | C7 |
| FR-ATT-009 | `head_teacher` sees approved attendance only. Pending and returned records are shown as counts by status. `deputy_head` sees all states. | M | R1 | C3, acceptance test 4 |
| FR-ATT-010 | A correction to an approved record is a revision that needs review. The last approved figures stay effective until then. | M | R1 | new |
| FR-ATT-011 | Late entry is allowed for `backdate_days` school days. Older dates need `deputy_head` approval. | S | R1 | new |
| FR-ATT-012 | Only school days are open for attendance (no holidays, within term dates). | M | R1 | new |
| FR-ATT-013 | A stream with no record for a school day is shown as "Not entered", not as zero absent. | M | R1 | acceptance test 6 (spirit) |

## STF: Staff attendance

| ID | Requirement | Pri | Rel | Source |
|----|-------------|-----|-----|--------|
| FR-STF-001 | `senior_discipline` or `assistant_discipline` records daily staff attendance: present, late, absent with reason category (sick, permitted, official duty, unexcused). `deputy_head` may enter the attendance of a discipline master, so a school with one discipline master can record it. | M | R1 | C6 |
| FR-STF-002 | A staff member cannot record or change their own attendance. | M | R1 | new |
| FR-STF-003 | Staff attendance is reviewed by `deputy_head`, fallback `head_teacher`. | S | R1 | new |
| FR-STF-004 | The population is every active staff membership, with no "teacher role" prerequisite. | M | R1 | C6 |
| FR-STF-005 | Staff attendance is informational context for approvers ("on leave today") and is never used to decide eligibility to review. | M | R1 | new (fixes C3 deadlock) |

## LES: Lesson records

| ID | Requirement | Pri | Rel | Source |
|----|-------------|-----|-----|--------|
| FR-LES-001 | A teacher sees today's timetable periods for their assigned subjects and can open each to record the outcome. | M | R1 | D1 |
| FR-LES-002 | A lesson record states outcome `taught` (topic and subtopic from the syllabus, optional note) or `not_taught` (reason category and note). Every timetable period needs exactly one approved record or a visible gap. | M | R1 | D1 |
| FR-LES-003 | Exercise information per taught period: exercise given (yes or no), number of exercises, marked (yes or no), feedback given (yes or no). Missing items show as compliance warnings and do not block submission. | M | R1 | D2 |
| FR-LES-004 | A lesson record links to the lesson plan that covers it, or shows "No plan". | M | R1 | D3 |
| FR-LES-005 | Review by `chief_academic` with fallback (approve or return with reason). The reviewer cannot change content. | M | R1 | D4 |
| FR-LES-006 | Period status view with the display semantics in [state-machines.md section 6](state-machines.md#6-what-the-user-sees-for-a-timetable-period-display-semantics). | M | R1 | D4 (taught and not-taught view) |
| FR-LES-007 | School setting `lesson_entry_mode` (`teacher_self`, `academic_office`, `both`). Records store `entered_by` and `teacher_id` separately. | M | R1 | new (fixes D1 ambiguity) |
| FR-LES-008 | Editing an approved record creates a revision. The last approved version stays effective until the revision is approved. | M | R1 | D4 |
| FR-LES-009 | "My information" page: a teacher reads their own timetable, lesson records, exercises, documents, missed-lesson cases and announcements. | M | R1 | D10 |
| FR-LES-010 | Late entry within `backdate_days`. | S | R1 | new |
| FR-LES-011 | A substitute teacher records the cover lesson. The record shows both the timetabled teacher and the teacher who taught. | S | R2 | new |
| FR-LES-012 | Topic coverage report: syllabus topics versus taught topics per subject and stream, as percent and list. | M | R1 | D9 |

## DOC: Teaching documents

| ID | Requirement | Pri | Rel | Source |
|----|-------------|-----|-----|--------|
| FR-DOC-001 | Upload a lesson plan or scheme of work (PDF, DOC, DOCX, image up to 10 MB) with subject, stream, term, and type. | M | R1 | D3 |
| FR-DOC-002 | Document review by `chief_academic` with fallback. Approve or return with reason. | M | R1 | D4 |
| FR-DOC-003 | A document row may be a flag only ("Paper only") when the source allows no file. Only `chief_academic` sets it. | M | R1 | D3 |
| FR-DOC-004 | Files live in private storage under `school_id/teacher_id/document_id`, served by short-lived signed links. A file is visible to its author, the reviewers and the roles in the matrix. | M | R1 | source bucket design |
| FR-DOC-005 | Compliance view: lessons taught without an approved plan, subjects without an approved scheme of work this term. | S | R1 | D3 |
| FR-DOC-006 | Structured in-app lesson plan form as an alternative to upload. | C | R3 | new |
| FR-DOC-007 | File scanning and type verification (magic bytes) at upload. | S | R2 | new |

## FUP: Missed-lesson follow-up and compensation

| ID | Requirement | Pri | Rel | Source |
|----|-------------|-----|-----|--------|
| FR-FUP-001 | Approving a lesson record as `not_taught` creates one follow-up case in state `Recorded`. | M | R1 | D5 |
| FR-FUP-002 | Record the teacher's explanation (verbal or letter) by `assistant_academic`, `deputy_head` or `head_teacher`. | M | R1 | D6 |
| FR-FUP-003 | Record the promised make-up date and time. `Promised` turns into Overdue when the time passes without a report. | M | R1 | D6 (promise) |
| FR-FUP-004 | The subject teacher acknowledges the promise and reports the make-up lesson in the system. If the teacher has no working account, the academic office records it with a reason and the case is flagged. | M | R1 | D7 |
| FR-FUP-005 | `chief_academic`, or `deputy_head` fallback, or `assistant_academic` under the second-party rule, confirms the make-up. State becomes `Compensated`. `deputy_head` confirms only when no `chief_academic` is available. | M | R1 | D7 |
| FR-FUP-006 | `head_teacher` adds a comment and closes the case (`Closed`). | M | R1 | D8 |
| FR-FUP-007 | Overdue promises show a red alert on the dashboards of `assistant_academic`, `chief_academic`, `deputy_head` and the teacher, and in the evening report. | M | R1 | v6 addendum |
| FR-FUP-008 | A make-up can be waived (public holiday, exam clash, force majeure, a teacher who has left) by `chief_academic` with `deputy_head` acknowledgement, in either order. Reason is mandatory. The waiver is allowed until the case is closed, including after a promise was made or missed, and neither party may be the teacher concerned. | S | R1 | new |
| FR-FUP-009 | Rescheduling keeps every earlier promise in history. Above the limit (default 2) `deputy_head` must approve. | S | R1 | new |
| FR-FUP-010 | The original period keeps its "not taught" status forever and shows a "compensated on <date>" badge once compensated. | M | R1 | D7, addendum |

## ANN: Announcements and duty conduct

| ID | Requirement | Pri | Rel | Source |
|----|-------------|-----|-----|--------|
| FR-ANN-001 | `school_admin`, `head_teacher`, `deputy_head` and the current `duty_teacher` post announcements with an audience (all staff, role, class teachers of a class). | M | R1 | E1 |
| FR-ANN-002 | The `duty_teacher` files a daily school conduct report (categories plus free text, no student medical detail). | M | R1 | E1 |
| FR-ANN-003 | Announcements can expire and be pinned. Read counts are visible to the author. | C | R3 | new |

## RPT: Reports and retention

| ID | Requirement | Pri | Rel | Source |
|----|-------------|-----|-----|--------|
| FR-RPT-001 | The evening report lists not entered, draft, returned, long-pending, open not-taught and overdue items, per teacher, at a school-configured time (default 16:30, see OQ-008). Delivered to `deputy_head`, `chief_academic`, `assistant_academic` and the teachers concerned. | M | R1 | F1 |
| FR-RPT-002 | Attendance reports: stream, class, school; male, female, total; day, week, month, term, year. Multi-day reports count student-days and averages. | M | R1 | F2 |
| FR-RPT-003 | Teaching reports: per teacher, missed lessons, plans, schemes of work, exercises, topic coverage. | M | R1 | F2 |
| FR-RPT-004 | Staff attendance report, absent-students report, school conduct report, summary report. | M | R1 | F2 |
| FR-RPT-005 | Reports can be viewed online, downloaded as PDF, printed, and merged into one PDF. | S | R2 | F2 |
| FR-RPT-006 | Retention: operational detail is kept for the current and previous two academic years. Older detail is archived read-only and aggregates are kept. The exact period depends on legal advice (OQ-006, BR-018). | M | R1 | F3 |
| FR-RPT-007 | Reports show approved data only. Pending and returned records are counted separately and labelled. | M | R1 | F2 |
| FR-RPT-008 | Report figures must be reproducible: every report states its date range, generated time, data cut-off and filters. | S | R1 | new |

## AUD: Audit

| ID | Requirement | Pri | Rel | Source |
|----|-------------|-----|-----|--------|
| FR-AUD-001 | An append-only audit log records role changes, account changes, approvals, returns, overrides, fallback use, exports and support access. Entries hold IDs and event type, not student names or free-text notes. | M | R1 | F4 |
| FR-AUD-002 | `school_admin` and `head_teacher` can search the log by date, actor and event type. | S | R1 | F4 |

## NTF: Notifications

| ID | Requirement | Pri | Rel | Source |
|----|-------------|-----|-----|--------|
| FR-NTF-001 | In-app notification list for items pending review, returned items, evening report and overdue promises. | M | R1 | F5 |
| FR-NTF-002 | Push notification on Android for the same events. | S | R2 | F5 |
| FR-NTF-003 | Optional SMS for the most critical events (returned, overdue). The school pays, off by default. | C | R2 | new |

## SYN: Offline and sync

| ID | Requirement | Pri | Rel | Source |
|----|-------------|-----|-----|--------|
| FR-SYN-001 | Attendance and lesson drafts can be saved on the device without network and submitted when the network returns. | S | R2 | NFR source (offline-first) |
| FR-SYN-002 | Each draft has a client-generated ID so that a retried submit is idempotent. | S | R2 | new |
| FR-SYN-003 | Conflict rules: server state wins for approved or submitted records. Drafts for an already-submitted key are shown to the author as "already submitted by X, discard or request revision". Nothing is merged silently. | S | R2 | new |
| FR-SYN-004 | Offline reference data (roll, timetable, syllabus) is cached and versioned. The UI shows its age. | S | R2 | new |

## BOK: Textbooks

| ID | Requirement | Pri | Rel | Source |
|----|-------------|-----|-----|--------|
| FR-BOK-001 | `storekeeper` records textbook stock: title, author, subject, form, quantity in good condition, quantity damaged or lost. | S | R3 | v7 addendum |
| FR-BOK-002 | Ratio and shortfall per subject and form: required = ceil(enrolled students / target students per book); shortfall = max(0, required minus usable books), where usable books is the quantity in good condition of FR-BOK-001. The target is a school setting (default 1 student per book). Inputs, rounding and examples: [textbooks.md](../09-roadmap/textbooks.md). | S | R3 | v7 addendum |

## PRV: Privacy and data protection

| ID | Requirement | Pri | Rel | Source |
|----|-------------|-----|-----|--------|
| FR-PRV-001 | A privacy notice is shown at first sign-in and available from the footer. Acceptance is recorded. | M | R1 | new |
| FR-PRV-002 | Sick and permitted reasons are categories only. The system has no field for diagnosis. | M | R1 | source privacy rule |
| FR-PRV-003 | The operator can process a data-subject request (access, correction, deletion) for a student, a guardian or a staff member through a documented procedure with an audit entry. Access for a student covers the record, the guardians, the events, the enrolments, the marks and the derived measures computed at that moment. Deletion pseudonymises the student and removes the guardian links and free text ([retention-and-archive.md](../04-data/retention-and-archive.md) section 4). | S | R2 | new |
| FR-PRV-004 | Export of attendance or student names carries a watermark with the user and date and is logged. | S | R2 | new |

## Source ID coverage

Every source ID and its new IDs. IDs marked (out of order) appear out of sequence in the source.

| Source ID | Topic | New IDs |
|-----------|-------|---------|
| A1 | School registration | FR-SCH-001, FR-SCH-002 |
| A2 | Teacher accounts | FR-USR-001, FR-AUT-008 |
| A3 | Role, class, subject assignment | FR-USR-003, FR-USR-004 |
| A4 | Login and suspension | FR-AUT-001, FR-AUT-003 |
| B1 | Classes, streams, enrolment, subjects, topics | FR-ORG-001 to FR-ORG-004, FR-STU-002 |
| B2 | Timetable, duty, holidays | FR-ORG-005 to FR-ORG-007 |
| C1 | Attendance entry | FR-ATT-001, FR-ATT-002 |
| C2 | Aggregation | FR-ATT-005 |
| C3 | Ordered approval | FR-ATT-003, FR-ATT-004, FR-ATT-009, FR-STF-005 |
| C4 (out of order) | Absentee names | FR-ATT-006 |
| C5 | Discipline follow-up | FR-ATT-007 |
| C6 | Teacher attendance | FR-STF-001 to FR-STF-004 |
| C7 | Discipline sees unsubmitted streams | FR-ATT-008, FR-ATT-013 |
| D1 | Lesson recording | FR-LES-001, FR-LES-002, FR-LES-007 |
| D2 | Exercises | FR-LES-003 |
| D3 | Plan and scheme of work flags | FR-LES-004, FR-DOC-001, FR-DOC-003, FR-DOC-005 |
| D4 | Approve or return, taught view | FR-LES-005, FR-LES-006, FR-LES-008, FR-DOC-002 |
| D5 (out of order) | Missed-lesson follow-up created | FR-FUP-001 |
| D6 (out of order) | Explanation and promise | FR-FUP-002, FR-FUP-003 |
| D7 | Teacher reports, academic office confirms | FR-FUP-004, FR-FUP-005, FR-FUP-010 |
| D8 | Head comment | FR-FUP-006 |
| D9 | Topic coverage | FR-LES-012 |
| D10 | Subject teacher read-only | FR-LES-009 |
| E1 | Announcements, conduct report | FR-ANN-001, FR-ANN-002 |
| F1 | Evening report | FR-RPT-001 |
| F2 | Periodic reports, PDF | FR-RPT-002 to FR-RPT-005, FR-RPT-007 |
| F3 | Retention and archive | FR-RPT-006 |
| F4 | Audit log | FR-AUD-001, FR-AUD-002 |
| F5 | Push notifications | FR-NTF-001, FR-NTF-002 |
| (gap) C8, D11, Head follow-up of attendance | Missing in source | FR-ATT-009 (Head view), FR-FUP-006 |

The inferred sequence mapping for the source IDs above is confirmed in [the source review](../00-source-review.md) when that file is written.
