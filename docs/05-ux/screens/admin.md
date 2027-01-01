# Screens: school administration

People, roles, structure, timetable, calendar and the student roll. Most of these screens are used a few times per term, on a laptop or tablet in the school office, and they are **online only** (offline scope in [offline-first-and-sync.md section 1](../../03-architecture/offline-first-and-sync.md)). They still work at 360 px width because an administrator may use a phone.

Common rules:

- Lists have search, a status filter and a page size of 25. Destructive actions do not exist: rows are deactivated, ended or closed, never deleted (no delete for users, see [data README](../../04-data/README.md)).
- Every save shows a toast with an "Undo" only where the action is reversible by closing a date. Role and account changes are logged (FR-AUD-001).
- Forms validate on blur and again on submit. Error summary at the top lists each problem with a link to the field.

## S-ADM-01 Staff list (Walimu na wafanyakazi)

**Release:** R1.  
**Roles:** `school_admin` CRUD; `head_teacher` R; `deputy_head` R; `chief_academic` R; `assistant_academic` R; `senior_discipline` R; `assistant_discipline` R; `duty_teacher` R  
**FR:** FR-USR-001, FR-USR-002, FR-USR-009, FR-AUT-003

Roles other than `school_admin` see names and job titles only (roles-and-permissions matrix, "names only").

```text
+----------------------------------------------------------+
|  Staff                                  [+ Add] [Import] |
+----------------------------------------------------------+
|  Search [ name or phone        ]  Status [Active      v] |
+----------------------------------------------------------+
|  Name           Job title      Roles            Status   |
|  Juma Kileo     Teacher        Subject teacher  Active   |
|  Neema Lyimo    Teacher        Class teacher,   Active   |
|                                Subject teacher           |
|  Asha Mwita     Academic       Assistant        Active   |
|                 master         Academic Master           |
|  Peter Swai     Teacher        (no roles) (!)   Active   |
|  Rehema Ally    Teacher        Subject teacher  Suspended|
+----------------------------------------------------------+
|  Showing 1-25 of 64                      < 1 2 3 >       |
+----------------------------------------------------------+
```

**Fields:** name, job title (free text label, FR-USR-002), roles in the user's language, status (Active, Suspended, Deactivated), last sign-in. **Validations:** none (read). **Actions:** open row ([S-ADM-02](#s-adm-02-create-or-edit-staff-member-ongeza-au-hariri-mfanyakazi)), add, import ([S-ADM-03](#s-adm-03-staff-import-from-csv-leta-walimu-kwa-csv)), suspend or reactivate, deactivate (left the school, history kept, all roles removed, FR-USR-009). "(no roles)" is a warning, not an error: the person still has baseline access (roles-and-permissions section 3).

## S-ADM-02 Create or edit staff member (Ongeza au hariri mfanyakazi)

**Release:** R1.  
**Roles:** `school_admin` CRU  
**FR:** FR-USR-001, FR-USR-002, FR-AUT-002, FR-AUT-003, FR-USR-009, NFR-SEC-004

```text
+----------------------------------------+
|  < Staff        New staff member       |
+----------------------------------------+
|  Full name *        [ Juma Kileo     ] |
|  Job title          [ Teacher        ] |
|  Sex *              (o) F   ( ) M      |
|  Phone              [ 0712 345 678   ] |
|  Email              [                ] |
|  (phone or email is required)          |
|  Employment type    [ Permanent    v ] |
|  Language           [ Kiswahili    v ] |
|                                        |
|  [ ] Also assign roles now             |
|                                        |
|  [ CANCEL ]        [ CREATE ACCOUNT ]  |
+----------------------------------------+
|  After create: temporary password      |
|  KJ7-4QM-82X  (shown once, 48 hours)   |
|  [ Print slip ]  [ Copy ]              |
+----------------------------------------+
```

**Fields:** full name, job title, sex (M or F, BR-016), phone, email, employment type, language. **Validations:** name required, at least one of phone or email, phone in E.164 after normalisation, a phone or email belongs to at most one account (BR-037, error says "This number is already used by Neema Lyimo" only to `school_admin`). The temporary password is created by a server function, never by the browser with a privileged key (NFR-SEC-004, FR-USR-001). **Actions:** create, save, issue new temporary password (FR-AUT-002), suspend or reactivate (FR-AUT-003, sessions end within 5 minutes), deactivate. Suspending the last `school_admin` is refused with a message naming the rule (BR-008).

## S-ADM-03 Staff import from CSV (Leta walimu kwa CSV)

**Release:** R2.  
**Roles:** `school_admin` C  
**FR:** FR-USR-008, FR-USR-001

```text
+-----------------------------------------------------------+
|  Import staff                        Step 2 of 3: Preview |
+-----------------------------------------------------------+
|  File: walimu-2026.csv   64 rows   [ Choose another ]     |
|                                                           |
|  OK 59 rows   Warnings 2   Errors 3                       |
|                                                           |
|  Line  Name          Phone          Result                |
|  2     Juma Kileo    0712 345 678   OK                    |
|  9     Neema Lyimo   0712 34        Error: phone short    |
|  17    Peter Swai    0712 345 678   Error: same phone as  |
|                                     line 2                |
|  30    A. Mwita      (none)         Error: phone or email |
|  41    Rehema Ally   0754 111 222   Warning: name exists  |
|                                                           |
|  [ Download error report ]   [ IMPORT 59 VALID ROWS ]     |
+-----------------------------------------------------------+
```

**Fields:** CSV file (template download with columns `full_name, job_title, sex, phone, email, employment_type`). **Validations:** UTF-8, 500 rows at most, same rules per row as S-ADM-02, duplicate phone or email inside the file. **Actions:** import valid rows only after the preview. Invalid rows are never created. The result page lists temporary passwords in one printable sheet, shown once.

## S-ADM-04 Role assignments (Majukumu)

**Release:** R1.  
**Roles:** `school_admin` CRUD; `head_teacher` R; `deputy_head` R  
**FR:** FR-USR-003, FR-USR-004, FR-USR-007, BR-002, BR-003, BR-008

```text
+-----------------------------------------------------------+
|  Roles for: Neema Lyimo                       [+ Assign]  |
+-----------------------------------------------------------+
|  Role               Scope           From        To        |
|  Class Teacher      Form II A       05-01-2026  31-12-2026|
|  Subject Teacher    Form II A       05-01-2026  31-12-2026|
|                     Biology                               |
|  Subject Teacher    Form II B       05-01-2026  31-12-2026|
|                     Biology                               |
|                                        [ End assignment ] |
+-----------------------------------------------------------+
|  Assign role                                              |
|  Role *   [ Chief Academic Master          v ]            |
|  Scope    School  (fixed for this role)                   |
|  From *   [ 13-03-2026 ]   To * [ 31-12-2026 ]            |
|  Warning: Neema enters lesson records. She cannot review  |
|  her own records. They go to the Deputy Head (BR-004).    |
|  [ CANCEL ]                              [ ASSIGN ]       |
+-----------------------------------------------------------+
```

**Fields:** person, role (the 11 school roles, `platform_admin` is not assignable here), scope (school, stream, subject in stream, date range), valid from, valid to. Scope controls depend on the role: Class Teacher asks for one stream, Subject Teacher for a stream and subject, Teacher on Duty comes from the duty roster and cannot be assigned here (FR-USR-004). **Validations:** valid from before valid to and both present (FR-USR-007), no overlap of the same role and scope (BR-003), a user cannot assign roles to themselves unless `school_admin`, the last `school_admin` cannot be removed (BR-008). The warning about combined roles is information, not a block. **Actions:** assign, end assignment (sets the end date, does not delete).

## S-ADM-05 Unavailability and delegation (Kutokuwepo na kukabidhi)

**Release:** R1.  
**Roles:** `head_teacher` CRU; `deputy_head` CRU; `chief_academic` CRU; `senior_discipline` CRU; `assistant_discipline` CRU; `school_admin` R  
**FR:** FR-USR-006, FR-ATT-004, BR-031

A reviewer records their own absence in advance. `deputy_head` or `head_teacher` can declare a reviewer unavailable. The screen never reads staff attendance (BR-028).

```text
+----------------------------------------+
|  Unavailability                        |
+----------------------------------------+
|  Person *        [ Mr. Kimaro       v ]|
|  (Senior Discipline Master)            |
|  From *  [ 16-03-2026 ]                |
|  To *    [ 17-03-2026 ]                |
|  Delegate (optional)                   |
|          [ Mrs. Lyimo (Assistant    v ]|
|          [ Discipline Master)         ]|
|  Applies to                            |
|  [x] Student attendance                |
|  [ ] Staff attendance                  |
|                                        |
|  Effect: items for Mr. Kimaro go to    |
|  Mrs. Lyimo at once, then to the       |
|  Deputy Head after the time limit.     |
|                                        |
|  [ CANCEL ]             [ SAVE ]       |
+----------------------------------------+
```

**Fields:** person, date range, optional delegate, record types (`record_types` of the delegation). **Validations:** to not before from, maximum 30 days (the rule ends automatically, BR-031), delegate holds a role eligible for the record type, a reviewer may only record their own absence unless the author is `deputy_head` or `head_teacher`. **Actions:** save, end early, view history.

## S-ADM-06 Academic year and terms (Mwaka wa masomo na mihula)

**Release:** R1.  
**Roles:** `school_admin` CRU; `head_teacher` R; `deputy_head` R; `chief_academic` R; ALLSCHOOL R  
**FR:** FR-ORG-001, FR-SCH-002, BR-011

```text
+----------------------------------------------------------+
|  Academic year 2026                      [+ New year]    |
+----------------------------------------------------------+
|  Term   Starts       Ends         Status                 |
|  1      05-01-2026   26-06-2026   Current                |
|  2      20-07-2026   04-12-2026   Upcoming               |
|  [ + Add term 3 ]   (2 terms by default, 3 allowed)      |
|                                                          |
|  Check: terms do not overlap, inside the year  [ok]      |
|  School days in term 1: 118 (holidays subtracted)        |
|                                                          |
|  [ SAVE ]                                                |
+----------------------------------------------------------+
```

The dates in the wireframe are examples. The real calendar for each year comes from the Ministry and is entered by the school (OQ-011, [tanzania-context.md](../../01-vision-and-scope/tanzania-context.md)).

**Fields:** year name, start, end, terms with number, start, end. **Validations:** exactly one term is current (derived from today's date in the school timezone), terms inside the year and not overlapping, end after start. **Actions:** add year, add or edit term, save. Editing dates of a past term asks for a confirmation sentence because reports depend on them.

## S-ADM-07 Classes and streams (Madarasa na mikondo)

**Release:** R1.  
**Roles:** `school_admin` CRUD; `chief_academic` CRUD; `head_teacher` R; `deputy_head` R; `assistant_academic` R; `senior_discipline` R; `assistant_discipline` R; `duty_teacher` R; `class_teacher` R; `subject_teacher` R; `storekeeper` R  
**FR:** FR-ORG-002, FR-USR-004, FR-STU-002

```text
+----------------------------------------------------------+
|  Classes and streams, 2026                 [+ Add stream]|
+----------------------------------------------------------+
|  Form I    Stage O                                       |
|    I A   Class teacher: Ms. Mwita        Students 44  ok |
|    I B   Class teacher: (none) (!)       Students 41     |
|  Form II   Stage O                                       |
|    II A  Class teacher: Mrs. Lyimo       Students 42  ok |
|  Form V    Stage A                                       |
|    V PCM Class teacher: Mr. Temu         Students 30  ok |
|                                                          |
|  (!) 1 stream has no class teacher: attendance cannot    |
|  be entered for it.                                      |
+----------------------------------------------------------+
```

**Fields:** level (Form I to VI with stage O or A), stream name, active flag, class teacher (from role assignments), enrolled count (derived from enrolments, not typed, FR-STU-002). **Validations:** stream names unique per level per year, inactive streams keep history. **Actions:** add stream, rename, deactivate, open roll ([S-ADM-14](#s-adm-14-student-roll-and-enrolment-orodha-ya-wanafunzi)), assign class teacher (opens S-ADM-04).

## S-ADM-08 Subjects (Masomo)

**Release:** R1.  
**Roles:** `school_admin` CRUD; `chief_academic` CRUD; `head_teacher` R; `deputy_head` R; `assistant_academic` R; `senior_discipline` R; `assistant_discipline` R; `duty_teacher` R; `class_teacher` R; `subject_teacher` R; `storekeeper` R  
**FR:** FR-ORG-003

```text
+----------------------------------------------------------+
|  Subjects                                    [+ Add]     |
+----------------------------------------------------------+
|  Code  Subject       Forms                   Topics      |
|  PHY   Physics       I II III IV V VI        62          |
|  MAT   Mathematics   I II III IV             48          |
|  KIS   Kiswahili     I II III IV             40          |
|  GEO   Geography     I II III IV             0 (!)       |
+----------------------------------------------------------+
|  Edit subject                                            |
|  Name * [ Physics ]  Code [ PHY ]                        |
|  Forms  [x]I [x]II [x]III [x]IV [x]V [x]VI               |
|  [ CANCEL ]                       [ SAVE ]               |
+----------------------------------------------------------+
```

**Fields:** name, optional code, forms where taught. **Validations:** name unique in the school, at least one form. **Actions:** add, edit, remove from a form (soft delete, existing records stay). "0 topics" links to [S-ADM-09](#s-adm-09-topics-and-subtopics-mada-na-mada-ndogo).

## S-ADM-09 Topics and subtopics (Mada na mada ndogo)

**Release:** R1.  
**Roles:** `school_admin` CRUD; `chief_academic` CRUD; `assistant_academic` RU; `head_teacher` R; `deputy_head` R; `subject_teacher` R  
**FR:** FR-ORG-004, AT-018

```text
+----------------------------------------------------------+
|  Physics, Form II             [Import CSV] [+ Topic]     |
+----------------------------------------------------------+
|  1  Measurement                                  [up][dn]|
|      1.1 Length and area                                 |
|      1.2 Mass and weight                                 |
|  2  Forces                                       [up][dn]|
|      2.1 Types of forces                                 |
|      2.2 Hooke's law                                     |
|  3  Energy                                       [up][dn]|
|      (no subtopics) (!)                                  |
+----------------------------------------------------------+
|  CSV import: columns form, subject, topic, subtopic,     |
|  position. Invalid rows are listed with line numbers.    |
+----------------------------------------------------------+
```

**Fields:** topic title, subtopic title, position (order). **Validations:** titles required, position unique within parent, import reports line numbers and loads only valid rows (AT-018). Topics with lesson records cannot be deleted, they are hidden (soft delete). **Actions:** add, edit, reorder, import CSV. `assistant_academic` can edit titles and order but not add or remove subjects (matrix: "RU (topics)").

## S-ADM-10 Period grid and timetable (Ratiba)

**Release:** R1.  
**Roles:** `school_admin` CRU; `chief_academic` CRU; `head_teacher` R; `deputy_head` R; `assistant_academic` R; `senior_discipline` R; `assistant_discipline` R; `duty_teacher` R; `class_teacher` R; `subject_teacher` R  
**FR:** FR-ORG-005, BR-010

```text
+-----------------------------------------------------------------+
|  Timetable, Term 1 2026   Stream [Form II A v]  [Grid] [Teacher]|
+-----------------------------------------------------------------+
|  Period        Mon        Tue        Wed        Thu       Fri   |
|  P1 07:40-08:20 PHY Juma  MAT Neema  KIS Rehema PHY Juma  BIO   |
|  P2 08:20-09:00 PHY Juma  MAT Neema  KIS Rehema CHE Peter BIO   |
|  P3 09:20-10:00 CIV Asha  BIO Neema  (empty)    ...             |
|  P4 10:00-10:40 ...                                             |
|  Break 10:40-11:00                                              |
+-----------------------------------------------------------------+
|  Edit slot: Mon P3                                              |
|  Subject * [ Civics v ]  Teacher * [ Asha Mwita v ]             |
|  Room [ Room 4 ]   Effective from [13-03-2026] to [ ]           |
|  (!) Clash: Asha Mwita is in Form III B at this time.           |
|  [ CANCEL ]                                    [ SAVE ]         |
+-----------------------------------------------------------------+
```

The period times are examples. The real grid is entered by the school.

**Fields:** period grid (number, label, start, end), slot (stream, subject, teacher, period, weekday, room, effective from and to, term). **Validations:** clash detection for teacher, stream and room at the same period and weekday (FR-ORG-005), teacher must hold a Subject Teacher assignment for that subject and stream or the screen offers to create it, end after start. **Actions:** add or edit slot, end slot (effective date), copy from previous term as draft (FR-ORG-008, see [S-ADM-16](#s-adm-16-term-and-year-rollover-and-promotion-mwisho-wa-muhula-na-mwaka)). `assistant_academic` cannot save here and uses the cover screen (roles table, "Decisions on source contradictions").

## S-ADM-11 Timetable cover and swaps (Mbadala wa kipindi)

**Release:** R2.  
**Roles:** `assistant_academic` C; `chief_academic` CRU; `school_admin` CRU; `head_teacher` R; `deputy_head` R; `subject_teacher` R; `class_teacher` R  
**FR:** FR-ORG-009, FR-LES-011, OQ-028

```text
+----------------------------------------+
|  Cover for Thu 19-03-2026              |
+----------------------------------------+
|  Period *   [ P3 Form II A Physics  v ]|
|  Timetabled teacher: Juma Kileo        |
|  Action *   (o) Substitute             |
|             ( ) Swap with a period     |
|             ( ) Cancel period          |
|  Substitute teacher *                  |
|             [ Peter Swai            v ]|
|  Reason     [ Teacher at workshop   ]  |
|                                        |
|  Status: Proposed by Mrs. Ngowi        |
|  [ REJECT ]               [ ACCEPT ]   |
|  (Accept and Reject show for the Chief)|
+----------------------------------------+
```

**Fields:** date, period, action (substitute, swap, cancel), substitute, reason. **Validations:** date is a school day, substitute has no clash, swap partner exists. **Actions:** `assistant_academic` proposes, `chief_academic` accepts or rejects. The base timetable does not change. The record shows both the timetabled teacher and the teacher who taught (FR-LES-011).

## S-ADM-12 Duty roster (Ratiba ya zamu)

**Release:** R1.  
**Roles:** `school_admin` CRU; `deputy_head` CRU; `senior_discipline` CRU; `assistant_discipline` CRU; `duty_teacher` R; `head_teacher` R; `chief_academic` R; `assistant_academic` R; `class_teacher` R; `subject_teacher` R  
**FR:** FR-ORG-006, FR-USR-004

```text
+----------------------------------------------------------+
|  Duty roster, Term 1 2026                    [+ Add]     |
+----------------------------------------------------------+
|  Week        Teacher on duty      Second teacher         |
|  09-03..13-03  Peter Swai         Rehema Ally            |
|  16-03..20-03  Neema Lyimo        (none)                 |
|  23-03..27-03  (nobody) (!)                              |
|  Rules: no overlap of the same person, dates inside term |
+----------------------------------------------------------+
```

**Fields:** person, start date, end date. **Validations:** dates inside a term, a person cannot be on two overlapping ranges, warning for gaps in school days. **Actions:** add, edit, end. Each range gives the person the `duty_teacher` role for those dates.

## S-ADM-13 Holidays and non-school days (Likizo)

**Release:** R1.  
**Roles:** `school_admin` CRU; ALLSCHOOL R  
**FR:** FR-ORG-007, FR-ATT-012, BR-011

```text
+----------------------------------------------------------+
|  Holidays 2026         [Import calendar] [+ Add day]     |
+----------------------------------------------------------+
|  Date         Name                       Kind            |
|  26-04-2026   Union Day                  Public          |
|  01-05-2026   Workers' Day               Public          |
|  19-05-2026   School sports day          School          |
|  Mock exams 02-06 to 06-06               Exam            |
|  Calendar shows 3 holidays in term 1; 118 school days.   |
+----------------------------------------------------------+
```

**Fields:** date or range, name, kind (public, school, exam). **Validations:** date inside the academic year, duplicates refused, the import shows a preview with errors first. **Actions:** add, edit, remove, import a term calendar. A holiday closes attendance and removes the day from "Not entered" lists. Public holiday names are examples and must be checked against the official list each year.

## S-ADM-14 Student roll and enrolment (Orodha ya wanafunzi)

**Release:** R1.  
**Roles:** `school_admin` CRU; `class_teacher` RU (enrolments of the own stream); `head_teacher` R; `deputy_head` R; `chief_academic` R; `assistant_academic` R; `senior_discipline` R; `assistant_discipline` R; `subject_teacher` R (streams where they teach)  
**FR:** FR-STU-001, FR-STU-002, FR-STU-004, FR-STU-005, OQ-029

**Moved.** The roll, the profile, the add and edit form and the status events are designed in [students.md](students.md): [S-STU-01](students.md#s-stu-01-student-list-orodha-ya-wanafunzi) (list), [S-STU-02](students.md#s-stu-02-student-profile-and-timeline-wasifu-wa-mwanafunzi) (profile and timeline), [S-STU-03](students.md#s-stu-03-add-or-edit-student-and-guardians-ongeza-au-hariri-mwanafunzi) (add or edit, with guardians) and [S-STU-04](students.md#s-stu-04-record-a-status-event-and-enrolment-rekodi-tukio-la-mwanafunzi) (transfer, promotion, repeat, graduation, discontinuation, readmission). This entry stays so that links to S-ADM-14 keep working. The status is no longer a field to edit: it changes only when an event is recorded (BR-040). The class teacher changes enrolments of the own stream and creates no students (OQ-029, to confirm with the pilot school).

## S-ADM-15 Student import from CSV (Leta wanafunzi kwa CSV)

**Release:** R1.  
**Roles:** `school_admin` C  
**FR:** FR-STU-003, FR-STU-001, FR-STU-002, OQ-007

**Moved.** The import with column mapping, preview, duplicate choice and result is designed in [S-STU-05](students.md#s-stu-05-import-students-from-a-file-leta-wanafunzi-kwa-faili). The file limit is 2,000 rows (NFR-PER-007), the template has the three name parts and optional guardian columns, and the file is not stored. This entry stays so that links to S-ADM-15 keep working.

## S-ADM-16 Term and year rollover and promotion (Mwisho wa muhula na mwaka)

**Release:** R2.  
**Roles:** `school_admin` CRU; `chief_academic` RU; `head_teacher` R; `deputy_head` R  
**FR:** FR-ORG-008, FR-STU-004, FR-ORG-001

Two wizards. The term rollover copies the timetable as a draft. The year rollover promotes students and creates streams.

```text
+--------------------------------------------------------------+
|  End of year rollover 2026 -> 2027         Step 3 of 5       |
+--------------------------------------------------------------+
|  1 Close year   2 New year   [3 Streams]  4 Promote  5 Review|
|                                                              |
|  New streams for 2027                                        |
|  Form II A  <- from Form I A   (keep teacher? [x])           |
|  Form II B  <- from Form I B                                 |
|  Form I A   (new intake, 0 students yet)                     |
|                                                              |
|  Promotion preview (Form I -> Form II)                       |
|  Promote 80   Repeat 3   Transfer out 1                      |
|  Form IV -> Graduate 75 (no new enrolment)                   |
|                                                              |
|  [ < BACK ]                       [ NEXT > ]                 |
|  Nothing changes until step 5 "Apply". A draft is kept.      |
+--------------------------------------------------------------+
```

**Fields:** year and term to create, stream mapping, per-student outcome (promote, repeat, transfer out, graduate), copy timetable flag. **Validations:** the current year has ended or the user confirms, every active student has exactly one outcome, repeated students need a target stream, streams exist before promotion. **Actions:** save draft, apply, print the promotion list. Apply closes current enrolments and opens new ones (history kept, FR-STU-004) and copies the timetable as a draft for the chief academic to check (FR-ORG-008). It is not undone by a button. A fix after apply is a correction enrolment (reason `correction`).
