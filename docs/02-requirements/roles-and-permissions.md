# Roles and permissions

This file is the single source of truth for role names. Every other document uses these codes and names exactly. Decision record: [ADR-0002](../decisions/0002-canonical-role-model.md).

## 1. Model in one paragraph

A **person** has one account. The person has one **staff membership** per school (a person who teaches at two schools has two memberships, each with its own roles). A membership carries a free-text **job title** (for example "Mwalimu wa Taaluma", "Teacher", "Bursar") that is only a label and grants nothing. Permissions come only from **role assignments** attached to a membership. A membership can hold any number of role assignments at the same time. Each assignment has a **scope** (whole school, a stream, a subject in a stream, or a date range) and validity dates. Every active staff member also gets the **baseline capabilities** in section 3, so nobody needs a "teacher" role to appear in staff attendance or to read announcements.

## 2. Canonical role list

| Code | English name | Swahili label | Scope of an assignment | Notes |
|------|--------------|---------------|------------------------|-------|
| `platform_admin` | Platform Administrator | Msimamizi wa Mfumo | Platform (no school) | Creates schools and the first `school_admin`. Has no access to school content (FR-SCH-005). Not a staff membership. |
| `school_admin` | School Administrator | Msimamizi wa Shule | School | Accounts, roles, school structure, timetable. Usually the IT or office person. Can be the same person as the head. |
| `head_teacher` | Head Teacher | Mkuu wa Shule | School | Oversight, comments, closes missed-lesson cases. Not in the ordinary approval chain. Last-resort approver (section 6). |
| `deputy_head` | Deputy Head Teacher | Makamu Mkuu wa Shule | School | Sees all school records. Third-level fallback approver for attendance and lessons. |
| `chief_academic` | Chief Academic Master | Mtaaluma Mkuu | School | Reviews (approves or returns) lesson records and teaching documents. Owns the timetable. Confirms compensation. |
| `assistant_academic` | Assistant Academic Master | Mtaaluma Msaidizi | School | Prepares: enters lesson records, documents and missed-lesson follow-ups on behalf of teachers and for the academic office. Approves nothing. |
| `senior_discipline` | Senior Discipline Master | Mwalimu Mkuu wa Nidhamu | School | Reviews student attendance. Enters staff attendance. Follows up absent students. |
| `assistant_discipline` | Assistant Discipline Master | Mwalimu Msaidizi wa Nidhamu | School | Same entry rights as senior. Reviews attendance as second-level fallback. |
| `duty_teacher` | Teacher on Duty | Mwalimu wa Zamu | School, date range (from the duty roster) | Posts announcements and the daily conduct report during the duty window. |
| `class_teacher` | Class Teacher | Mwalimu wa Darasa | One stream per assignment | Enters attendance for the stream. Reads the stream's records. |
| `subject_teacher` | Subject Teacher | Mwalimu wa Somo | One subject in one stream per assignment | Enters own lesson records, exercises and documents (when entry mode allows, section 5). Reads own data. |
| `storekeeper` | Storekeeper | Mtunza Stoo | School | Enters textbook stock (release R3). |

Twelve roles. `platform_admin` is the only platform-level role. The other eleven are school-scoped assignments.

### Decisions on source contradictions

| Source says | Decision | Why |
|-------------|----------|-----|
| Head is "Admin Mkuu" and "IT admin" and also approves nothing while being the last step of every flow | Two roles: `school_admin` (manages the system) and `head_teacher` (oversight). One person may hold both. Head approves nothing in the normal chain and is the last-resort approver only. | Separating system administration from school leadership lets a small office person do the setup without holding leadership powers. |
| Chief Academic "enters all teaching info" and also "confirms what the Assistant enters" | Assistant Academic **prepares**, Chief Academic **reviews**. Chief may also enter, but cannot review what they entered or taught themselves; that goes to `deputy_head`. The source rule "Chief's own entries are auto-approved" is removed. | Auto-approval is self-approval. See BR-004. |
| `academic` has `for all` power on the timetable and on teacher profiles | Only `school_admin` and `chief_academic` edit the timetable. Only `school_admin` edits profiles and roles. `assistant_academic` can propose timetable changes (FR-ORG-009 cover) but not save base timetable rows. | Least privilege. |
| Every teacher must carry the role "teacher" to be counted in staff attendance | Removed. Staff attendance covers every active staff membership (FR-STF-004). | Coupling a role to a report population caused silent omissions. |
| Subject teacher "enters nothing" but needs a "My information" page | Subject teachers can read their own data always. Whether they may also enter is a school setting (`lesson_entry_mode`, section 5). | Teachers know what happened in their own lesson. Academic-office-only keying is still available for the pilot. |
| One person may hold several roles on one account | Kept. Several roles per membership, plus separate memberships per school. Guard: no role may review a record the same person entered or taught (BR-004). | Small schools need combined roles, but combining must not bypass four-eyes review. |

## 3. Baseline capabilities (every active staff membership)

- Read own profile, own timetable, own lesson records, own exercises and documents, own missed-lesson follow-ups (the "My information" page, FR-LES-009).
- Read announcements addressed to them.
- Receive notifications about their own records.
- Appear in staff attendance (FR-STF-004).

Baseline is not a role and cannot be assigned or removed separately. It ends when the membership is deactivated.

## 4. Permission matrix

Action codes: **C** create, **R** read, **U** update, **D** delete (soft), **S** submit, **A** approve or return (review), **X** special action described in the note. A dash means no access. "own" means records the person entered, taught, or is the class teacher for. "stream" means the assigned stream. All rights are limited to the person's own school (tenant).

| Entity | school_admin | head_teacher | deputy_head | chief_academic | assistant_academic | senior_discipline | assistant_discipline | duty_teacher | class_teacher | subject_teacher | storekeeper |
|--------|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|
| School profile, terms, holidays | CRU | R | R | R | R | R | R | R | R | R | R |
| Staff accounts and memberships | CRUD | R | R | R (names only) | R (names only) | R (names only) | R (names only) | R (names only) | - | - | - |
| Role assignments | CRUD, never for the own membership | R | R | - | - | - | - | - | - | - | - |
| Classes, streams, subjects, topics | CRUD | R | R | CRUD | RU (topics) | R | R | R | R | R | R |
| Student roll (name, sex, admission number, status) | CRU (no delete, see BR-040) | R | R | R | R | R | R | - | stream R | stream R (streams where they teach) | - |
| Enrolment | CRU | R | R | R | R | R | R | - | stream CU | stream R | - |
| Student status events (admission, transfer, promotion, repeat, graduation, discontinuation) | C, R (append only) | R | R | - | - | - | - | - | stream R | - | - |
| Guardian contact (name, phone, relationship, consent reference) | CRU | R | R | - | - | R | R | - | R for students on the roll today of the own stream | - | - |
| Derived measures, at-risk list and student attendance history (from approved marks) | - | R | R | - | - | R | R | - | stream R | - | - |
| Dismissal of an at-risk flag (with reason) | - | CR | CR | - | - | CR | CR | - | stream CR | - | - |
| Thresholds of the derived measures | RU | R | R | R | R | R | R | R | R | R | R |
| Timetable (base) | CRU | R | R | CRU | R | R | R | R | R | own R | - |
| Timetable cover and swaps (date-specific) | CRU | R | R | CRU | CRU (propose) | R | R | R | R | own R | - |
| Duty roster | CRU | R | CRU | R | R | CRU | CRU | own R | R | R | - |
| Student attendance | R (counts) | R approved, plus the set under review once it reaches the head's level, X (override at level 4) | R all, A (fallback) | R (counts) | R (counts) | R, A | R, A (fallback) | R (counts) | stream R, C, U, S | - | - |
| Absentee names (attendance detail) | - | R approved only | R | - | - | R | R | - | stream R | - | - |
| Absent-student follow-up (discipline) | - | R | R | - | - | CRU | CRU | - | stream R | - | - |
| Staff attendance | R (counts) | R approved, plus a submitted row once it reaches the head's level, A (fallback) | R, A (fallback), C and S for discipline masters only | R | R | CRUS | CRUS | - | - | own R | - |
| Lesson records | R | R approved, plus an item under review once it reaches the head's level, X (override) | R, A (fallback) | R, A, and CRU, S (on behalf, only when the mode allows, never reviews own entry) | CRU, S (on behalf) | - | - | - | stream R | own CRU, S (when mode allows) | - |
| Exercises | R | R | R | R | CRU | - | - | - | stream R | own CRU (when mode allows) | - |
| Teaching documents (plans, schemes) | R | R, X (override) | R, A (fallback) | R, A, and CRU, S (on behalf, only when the mode allows, never reviews own entry) | CRU, S (on behalf) | - | - | - | - | own CRU, S (when mode allows) | - |
| Missed-lesson follow-up | R | R, X (comment, close) | R, X (explanation, fallback confirm) | R, X (confirm, waive) | CRU, X (record explanation, propose promise, confirm with conditions) | - | - | - | - | own R, X (acknowledge promise, report make-up) | - |
| Announcements | CRUD | CRUD | CRUD | R | R | R | R | CRU (during duty) | R | R | R |
| Duty conduct report | R | R | R | R | R | R | R | own CRU | - | - | - |
| Reports (aggregate, approved data) | R | R | R | R (teaching) | R (teaching) | R (attendance, staff) | R (attendance, staff) | R (duty) | stream R | own R | R (textbooks) |
| Audit log | R | R | - | - | - | - | - | - | - | - | - |
| Textbook stock and ratios | R | R | R | R | R | - | - | - | - | - | CRUD |
| Notifications settings for the school | CRU | R | - | - | - | - | - | - | - | - | - |

Notes on entries marked X:

- **head_teacher** override X (student attendance, lesson records, documents): the last-resort approval at the final fallback level. A written comment is required, the use is reported to `school_admin` and listed in the audit log (section 6, BR-030). It is not a routine right, and the head otherwise sees approved data only (rule 4). To make the override informed, the head reads the item, and for attendance the submitted marks, from the moment the item is eligible for the head (delegation, exclusion, vacancy or the last deadline), and not before. A comment alone is never the only evidence (tests T6.13a, T6.15a).
- **deputy_head** fallback A: approves or returns only when the item has reached the deputy's level by delegation, timeout, exclusion or vacancy (section 6). Documents follow the same chain as lesson records.
- **chief_academic** on lesson records and documents: the chief may key a record for a teacher when `lesson_entry_mode` is `academic_office` or `both` (source behaviour, and the draft schema function `mode_allows_entry` allows it). The chief is then the author, so same-person exclusion (rule 2) sends the item to `deputy_head`. The matrix follows the draft schema and the screens, and the chain table in section 6 lists the chief as a possible author.
- **Discipline masters** submit staff attendance (S) so that the record reaches `deputy_head`. Without S the chain in section 6 cannot start.
- **head_teacher** in missed-lesson follow-up: add the Head comment and close the case (FR-FUP-006). In the emergency override (section 6) the head may also approve an item stuck at the last level.
- **deputy_head** in missed-lesson follow-up: may record the teacher's explanation, and confirms compensation only when `chief_academic` is unavailable or is the teacher concerned (the schema refuses with `chief_available` otherwise, test T20.11). The deputy is also one of the two parties of a waiver.
- **deputy_head** in staff attendance: enters and submits the attendance of a discipline master (a school with one discipline master has no other person who can). Because the deputy is then the author, the row goes to `head_teacher` at once if no other deputy exists.
- **school_admin** in role assignments: may grant any role except to their own membership (the database refuses it, test T12.13a). A second `school_admin` does it, or the platform through school creation. Whenever a reviewer role (`head_teacher`, `deputy_head`, `chief_academic`, `assistant_academic`, `senior_discipline`, `assistant_discipline`) is granted, `head_teacher`, `deputy_head` and the other `school_admin` holders are notified and the audit log has the row. The split between system administration and leadership ([ADR-0002](../decisions/0002-canonical-role-model.md)) therefore holds against one insider. It does not hold against two colluding administrators, which is why the notification goes to leadership.
- **school_admin** in staff attendance: reads approved counts per day (`staff_attendance_counts`) and no rows, because absence reasons are personal data.
- **chief_academic** in missed-lesson follow-up: confirms compensation and may waive a make-up with a reason (waiver also needs `deputy_head` acknowledgement, FR-FUP-008).
- **assistant_academic** in missed-lesson follow-up: records the reason, the explanation and the promise. May confirm a compensation only if the teacher has already reported the make-up in the system (the teacher report is the second party). This answers the source open questions "can the Assistant confirm alone?" (no) and "must the teacher confirm in the system?" (yes, unless the teacher has no working account, then the academic office records it with a reason and the case is flagged).
- **subject_teacher**: acknowledges a promise in the system and reports the make-up lesson.

### Rules that cut across the matrix

1. **Tenant boundary.** No role reads another school's data. `platform_admin` reads platform metadata only (school name, status, plan, counts), not content. The one exception is a support grant: confirmed by `head_teacher` or `deputy_head` after the `school_admin` issued it, limited to named structure tables and approved attendance counts, read-only, at most 7 days, usable only in a two-factor session. It never reaches student names, marks, staff records or lesson records (FR-SCH-005, tests T14).
2. **No self-review.** The person who entered a record, or is the teacher concerned, can never review it. The system routes it to the next eligible reviewer.
3. **Reviewers cannot edit figures.** A reviewer accepts or returns with a written reason (BR-005). A returned record is edited by its author, and a new submission follows.
4. **Head sees approved data.** `head_teacher` sees aggregate and approved records of student attendance, lesson records and staff attendance. Pending or returned items appear only as counts by status with no figures, so leadership cannot act on unreviewed numbers (test AT-004). The one exception is the last-resort duty: once an item is eligible for the head (it is the head's level by delegation, exclusion, vacancy or deadline), the head reads it, because an override without the evidence would be a blind approval. A lesson record that has a pending revision stays hidden from the head until it reaches the head's level (the pending text is unreviewed, AT-088). Teaching documents are not personal data of children and are visible to the head while under review.
5. **Need to know for student names.** Absentee names are visible to the listed roles only. Reasons are categories (sick, permitted, truant). Medical detail is never stored (BR-012). Guardian contact, status history and derived measures follow the narrower rules of [section 7](#7-student-data-by-role-and-field).
6. **Assignment scope is enforced in the database**, not only in the UI (NFR-SEC-002).

## 5. School settings that change role behaviour

| Setting | Values | Default | Effect |
|---------|--------|---------|--------|
| `lesson_entry_mode` | `teacher_self`, `academic_office`, `both` | `both` | Who may create lesson records and documents. `academic_office`: only `assistant_academic` and `chief_academic` (source behaviour). `teacher_self`: the subject teacher only, academic office may not key. `both`: either. The record stores `entered_by` and `teacher_id` separately. |
| `sla_hours_override` | per record type and level, in school hours | see section 6 | When the next fallback level becomes eligible without a declared absence. Empty means the defaults of section 6. |
| `working_days` | ISO weekdays | Monday to Friday (1 to 5) | Which weekdays are school days. A school with Saturday classes adds 6 (OQ-018). |
| `day_start`, `day_end` | times | 07:30, 15:30 | Opening hours. A school hour is a minute between them on a school day. One school day is `day_end` minus `day_start`, 8 school hours by default. |
| `backdate_days` | integer | 2 | How many school days late a routine record may still be entered without extra approval. |

## 6. Approval chains and the fallback approver design

Full design and rationale: [ADR-0003](../decisions/0003-fallback-approver-design.md). State diagrams: [state-machines.md](state-machines.md).

| Record type | Author | Level 1 reviewer | Level 2 (fallback) | Level 3 (fallback) | Level 4 (last resort) |
|-------------|--------|------------------|--------------------|--------------------|------------------------|
| Student attendance | `class_teacher` | `senior_discipline` | `assistant_discipline` | `deputy_head` | `head_teacher` (override, comment required) |
| Lesson record | `subject_teacher`, `assistant_academic` or `chief_academic` (on behalf, see the notes) | `chief_academic` | `deputy_head` | `head_teacher` (override) | none, then `school_admin` alert |
| Teaching document | `subject_teacher`, `assistant_academic` or `chief_academic` (on behalf) | `chief_academic` | `deputy_head` | `head_teacher` (override) | none, then `school_admin` alert |
| Staff attendance | `senior_discipline` or `assistant_discipline` | `deputy_head` | `head_teacher` | none | none |
| Missed-lesson compensation | `subject_teacher` reports, `assistant_academic` confirms | `chief_academic` (or `assistant_academic` under the second-party rule above) | `deputy_head` | none | none |

A level becomes eligible to review an item in exactly one of four ways, none of which depends on data entered by the reviewer being replaced:

1. **Delegation.** The person at the previous level records unavailability in advance (FR-USR-006) or the `deputy_head` or `head_teacher` declares them unavailable for a date. Eligible at once.
2. **Timeout.** The item has been pending longer than the SLA of the level, counted in school time from submission. The defaults are per record type (the chain table above shows how many levels each type has):

   | Record type | Level 2 | Level 3 | Level 4 |
   |-------------|---------|---------|---------|
   | Student attendance | 3 school hours | 1 school day | 2 school days |
   | Lesson record, teaching document | 1 school day | 2 school days | none |
   | Staff attendance | 1 school day | none | none |

   A school day is 8 school hours at the default opening hours. Time outside school hours and on non-school days does not count, so a Friday 14:00 submission does not reach level 3 on Saturday ([state-machines.md section 5](state-machines.md#5-fallback-approver-design), tests T18).
3. **Same-person exclusion.** The reviewer at a level is the author or teacher concerned. The item skips to the next level immediately.
4. **Vacant role.** Nobody holds the level's role. The item skips to the next level immediately and `school_admin` gets an alert.

The staff attendance record is shown as context ("on leave today") but never gates eligibility. That removes the source deadlock, where absence was read from a record that the absent approver was supposed to enter.

Every fallback approval stores the level used and the reason (delegation, timeout, exclusion, vacant, override) and is listed in the audit log (FR-AUD-001).

## 7. Student data by role and field

This section is the field level view of the student data. It is written from the policies in section 18.5 of [schema.draft.sql](../04-data/schema.draft.sql) and the checks T21.8 to T21.20, T21.34, T21.42 to T21.45 and T21.55 to T21.62 in [rls-tests.sql](../04-data/rls-tests.sql). If it and the SQL differ, the SQL is the baseline and this file is corrected. Data classes (P1 to P3) are defined in [privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md).

Reading rule of the student row: the database gives a role either the whole row or nothing. There is no column level restriction on reading, so the date of birth is visible to everyone who reads the row. That is why it is optional and off by default (FR-STU-001).

| Role | Student row and enrolments | Guardian name, phone, relationship, consent reference | Status events (with reason) | Derived measures and at-risk list | Flag dismissals | Writes |
|------|----------------------------|-------------------------------------------------------|-----------------------------|-----------------------------------|-----------------|--------|
| `school_admin` | All students of the school | Yes, all | Yes | No (the role manages records and is not a reader of marks) | No | Students, enrolments, guardians, links, events, thresholds |
| `head_teacher` | All | Yes, all | Yes | Yes, from approved marks | Yes | Dismissal |
| `deputy_head` | All | Yes, all | Yes | Yes | Yes | Dismissal |
| `chief_academic` | All | No | No | No | No | Nothing on students |
| `assistant_academic` | All | No | No | No | No | Nothing on students |
| `senior_discipline`, `assistant_discipline` | All | Yes, all (they contact families, FR-ATT-007) | No | Yes | Yes | Dismissal |
| `class_teacher` | Students with an enrolment in the own stream | Only for students on the roll **today** of the own stream | Only for students on the roll today of the own stream | Yes, from the marks of the own stream | Yes, own stream | Enrolments of the own stream, dismissal |
| `subject_teacher` | Students with an enrolment in a stream where they teach (name fields, sex, admission number, date of birth if held) | No, not even in the stream they teach (T21.16) | No (T21.44) | No (T21.59) | No | Nothing on students, cannot dismiss (T21.76) |
| `duty_teacher` alone, `storekeeper` | None | No (T21.18 for the storekeeper) | No | No | No | Nothing |
| `platform_admin` | None. A support grant can never name these tables | No | No | No | No | Nothing |
| Another school's roles | None (T21.81, T21.82) | None | None | None | None | None |

Column by column, for a reader that may read the row:

| Field | Class | Note |
|-------|-------|------|
| First name, middle name, last name, full name | P2 | Full name is generated and cannot be written |
| Admission number | P2 | Unique in the school |
| Sex | P2 | M or F (BR-016) |
| Date of birth | P2 | Optional, off by default. Read with the row |
| Status | P2 | Moved by events only |
| Guardian full name | P2 | Adult linked to a child |
| Guardian phone | P2 | E.164, one number. Never part of an export or a report (FR-STU-007) |
| Relationship, primary flag, consent reference and date | P2 | The reference is a form number, not a scan |
| Event kind, dates, states | P2 | Counts of transfers and graduations survive pseudonymisation |
| Event reason, other school name | P2 | Free text, no medical detail (BR-012). Cleared on pseudonymisation |
| Derived measures | P2 | Computed, not stored. Follow the marks (BR-043) |
| Dismissal reason | P2 | Free text, deleted on pseudonymisation |

Who writes what, in one line each: only `school_admin` creates and edits students, guardians, links and events (T21.19, T21.20, T21.42). A `class_teacher` adds or changes enrolments of the own stream and dismisses flags of the own stream. Only `school_admin` changes thresholds (T21.70). Nobody edits or deletes an event (T21.38, T21.39) or deletes a guardian (T21.25).

Known limits, stated plainly:

- A `subject_teacher` reads the whole student row of every student in the streams where they teach, including the date of birth if the school entered one. The rule is row level only. If a school wants to hide the date of birth from teachers, it leaves the field empty. A column level split is a possible later change.
- A `class_teacher` reads the derived measures only from the marks of the own stream. A student who changed stream is measured from the marks of each teacher's own stream ([derived-student-measures.md](../04-data/derived-student-measures.md) section 5).
- The student row and the derived views are not roll-dated. A teacher with any enrolment, past or present, in a stream they teach keeps reading the student row (name, sex, status) after the student leaves that stream, and a class teacher of the former stream keeps the attendance signals and the at-risk list while the student is still `active` (T21.34b). Only guardians, guardian links and status events stop at the roll date (`student_in_my_class`, T21.34). A roll-dated rule for the student row is a possible later change.
- Guardian contact is read by the discipline masters for every student of the school, as they need it to follow up absentees. The access is logged only where the audit rules say so (FR-AUD-001 lists exports, not reads).
