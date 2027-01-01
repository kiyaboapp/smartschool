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
| Role assignments | CRUD | R | R | - | - | - | - | - | - | - | - |
| Classes, streams, subjects, topics | CRUD | R | R | CRUD | RU (topics) | R | R | R | R | R | R |
| Student roll and enrolment | CRUD | R | R | R | R | R | R | - | stream CRU | R (names in own streams) | - |
| Timetable (base) | CRU | R | R | CRU | R | R | R | R | R | own R | - |
| Timetable cover and swaps (date-specific) | CRU | R | R | CRU | CRU (propose) | R | R | R | R | own R | - |
| Duty roster | CRU | R | CRU | R | R | CRU | CRU | own R | R | R | - |
| Student attendance | R (counts) | R approved only, X (override at level 4) | R all, A (fallback) | R (counts) | R (counts) | R, A | R, A (fallback) | R (counts) | stream R, C, U, S | - | - |
| Absentee names (attendance detail) | - | R approved only | R | - | - | R | R | - | stream R | - | - |
| Absent-student follow-up (discipline) | - | R | R | - | - | CRU | CRU | - | stream R | - | - |
| Staff attendance | R (counts) | R approved only, A (fallback) | R, A (fallback) | R | R | CRUS | CRUS | - | - | own R | - |
| Lesson records | R | R approved only, X (override) | R, A (fallback) | R, A, and CRU, S (on behalf, only when the mode allows, never reviews own entry) | CRU, S (on behalf) | - | - | - | stream R | own CRU, S (when mode allows) | - |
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

- **head_teacher** override X (student attendance, lesson records, documents): the last-resort approval at the final fallback level. A written comment is required, the use is reported to `school_admin` and listed in the audit log (section 6, BR-030). It is not a routine right, and the head otherwise sees approved data only (rule 4).
- **deputy_head** fallback A: approves or returns only when the item has reached the deputy's level by delegation, timeout, exclusion or vacancy (section 6). Documents follow the same chain as lesson records.
- **chief_academic** on lesson records and documents: the chief may key a record for a teacher when `lesson_entry_mode` is `academic_office` or `both` (source behaviour, and the draft schema function `mode_allows_entry` allows it). The chief is then the author, so same-person exclusion (rule 2) sends the item to `deputy_head`. The matrix follows the draft schema and the screens, and the chain table in section 6 lists the chief as a possible author.
- **Discipline masters** submit staff attendance (S) so that the record reaches `deputy_head`. Without S the chain in section 6 cannot start.
- **head_teacher** in missed-lesson follow-up: add the Head comment and close the case (FR-FUP-006). In the emergency override (section 6) the head may also approve an item stuck at the last level.
- **deputy_head** in missed-lesson follow-up: may record the teacher's explanation, and confirms compensation only when `chief_academic` is unavailable or is the teacher concerned.
- **chief_academic** in missed-lesson follow-up: confirms compensation and may waive a make-up with a reason (waiver also needs `deputy_head` acknowledgement, FR-FUP-008).
- **assistant_academic** in missed-lesson follow-up: records the reason, the explanation and the promise. May confirm a compensation only if the teacher has already reported the make-up in the system (the teacher report is the second party). This answers the source open questions "can the Assistant confirm alone?" (no) and "must the teacher confirm in the system?" (yes, unless the teacher has no working account, then the academic office records it with a reason and the case is flagged).
- **subject_teacher**: acknowledges a promise in the system and reports the make-up lesson.

### Rules that cut across the matrix

1. **Tenant boundary.** No role reads another school's data. `platform_admin` reads platform metadata only (school name, status, plan, counts), not content.
2. **No self-review.** The person who entered a record, or is the teacher concerned, can never review it. The system routes it to the next eligible reviewer.
3. **Reviewers cannot edit figures.** A reviewer accepts or returns with a written reason (BR-005). A returned record is edited by its author, and a new submission follows.
4. **Head sees approved data.** `head_teacher` sees aggregate and approved records. Pending or returned items appear only as counts by status with no figures, so leadership cannot act on unreviewed numbers (test AT-004).
5. **Need to know for student names.** Absentee names are visible to the listed roles only. Reasons are categories (sick, permitted, truant). Medical detail is never stored (BR-012).
6. **Assignment scope is enforced in the database**, not only in the UI (NFR-SEC-002).

## 5. School settings that change role behaviour

| Setting | Values | Default | Effect |
|---------|--------|---------|--------|
| `lesson_entry_mode` | `teacher_self`, `academic_office`, `both` | `both` | Who may create lesson records and documents. `academic_office`: only `assistant_academic` and `chief_academic` (source behaviour). `teacher_self`: the subject teacher only, academic office may not key. `both`: either. The record stores `entered_by` and `teacher_id` separately. |
| `escalation_sla_hours` | per record type | see section 6 | When the next fallback level becomes eligible without a declared absence. |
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
2. **Timeout.** The item has been pending longer than the SLA: level 2 after 3 school hours, level 3 after 1 school day, level 4 after 2 school days (defaults, configurable).
3. **Same-person exclusion.** The reviewer at a level is the author or teacher concerned. The item skips to the next level immediately.
4. **Vacant role.** Nobody holds the level's role. The item skips to the next level immediately and `school_admin` gets an alert.

The staff attendance record is shown as context ("on leave today") but never gates eligibility. That removes the source deadlock, where absence was read from a record that the absent approver was supposed to enter.

Every fallback approval stores the level used and the reason (delegation, timeout, exclusion, vacant, override) and is listed in the audit log (FR-AUD-001).
