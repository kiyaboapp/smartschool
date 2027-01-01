# Screens: role dashboards

One dashboard per canonical role ([roles-and-permissions.md](../../02-requirements/roles-and-permissions.md)). A person with several roles sees one dashboard with a card group per role, ordered by the role order in the list below, and a role filter chip row at the top. Cards that would show the same data twice are merged.

Rules for every dashboard:

1. The first screen shows **what needs action today**, not statistics. Each card has a count and one tap target that opens the matching list.
2. Status words follow [state-machines.md section 6](../../02-requirements/state-machines.md#6-what-the-user-sees-for-a-timetable-period-display-semantics). "Not entered" (Haijajazwa), "Not taught" (Haikufundishwa), "Pending" (Inasubiri) and "Compensated" (Imefidiwa) are never combined in one number (BR-014).
3. Colour is never the only signal. Every badge has a word or symbol (see [accessibility-and-low-end-devices.md](../accessibility-and-low-end-devices.md)).
4. Figures shown to `head_teacher` come from approved records only. Pending and returned items appear as counts (FR-ATT-009, BR-032).
5. Every card has a "last updated" time. When offline the cards show the cached value with its age (FR-SYN-004).

## S-DSH-01 Dashboard: Platform Administrator (Msimamizi wa Mfumo)

**Release:** R1.  
**Roles:** `platform_admin` R  
**FR:** FR-SCH-001, FR-SCH-006, FR-SCH-005

The platform administrator sees platform metadata only: school name, status, plan, counts. No school content (FR-SCH-005).

```text
+----------------------------------------+
|  Platform                  [Asha M.] v |
+----------------------------------------+
|  Schools: 3     Pilot: 1   Active: 2   |
|                                        |
|  +----------------+ +----------------+ |
|  | Need attention | | Support access | |
|  |      1         | |   1 active     | |
|  | suspended      | | expires 3 days | |
|  +----------------+ +----------------+ |
|                                        |
|  Schools                    [+ New]    |
|  Nundu Secondary   Pilot     124 users |
|  Example Girls     Active    86 users  |
|  Test School       Suspended  4 users  |
|                                        |
|  Home | Schools | Settings             |
+----------------------------------------+
```

**Fields:** counts of schools by status, schools list (name, status, user count, created date). **Validations:** none (read). **Actions:** open school detail ([S-PLT-03](platform.md#s-plt-03-school-detail-and-status-maelezo-ya-shule)), create school ([S-PLT-02](platform.md#s-plt-02-create-school-and-first-administrator-unda-shule)).

## S-DSH-02 Dashboard: School Administrator (Msimamizi wa Shule)

**Release:** R1.  
**Roles:** `school_admin` R  
**FR:** FR-USR-001, FR-USR-003, FR-AUT-003, FR-USR-007, FR-AUD-002

```text
+-----------------------------------------+
|  Nundu Secondary            [Juma K.] v |
+-----------------------------------------+
|  Setup checklist               5 of 8   |
|  [x] School profile  [x] Year and terms |
|  [x] Forms and streams [x] Subjects     |
|  [x] Staff  [ ] Timetable               |
|  [ ] Student roll  [ ] Duty roster      |
|                                         |
|  +----------------+ +----------------+  |
|  | Accounts       | | Role alerts    |  |
|  | 3 never signed | | 1 level has no |  |
|  | in             | | reviewer (!)   |  |
|  +----------------+ +----------------+  |
|  +----------------+ +----------------+  |
|  | Reset requests | | Support access |  |
|  | 2 today        | | none           |  |
|  +----------------+ +----------------+  |
|                                         |
|  Home | People | Structure | More       |
+-----------------------------------------+
```

**Fields:** setup checklist (first term only), accounts never signed in, vacancy alerts (roles section 6, rule 4), password reset requests, active support grants. **Actions:** open staff list, roles, structure screens, issue temporary password, suspend account.

## S-DSH-03 Dashboard: Head Teacher (Mkuu wa Shule)

**Release:** R1.  
**Roles:** `head_teacher` R  
**FR:** FR-ATT-009, FR-FUP-006, FR-RPT-007, FR-ANN-001

Approved data only. Pending items are counts with no figures (AT-004).

```text
+------------------------------------------+
|  Head Teacher              [Mr. Mushi] v |
+------------------------------------------+
|  Today, 13-03-2026                       |
|  Attendance (approved)   94.2 %          |
|   Streams approved 11 of 14              |
|   Pending 2 | Returned 1 | Not entered 0 |
|                                          |
|  Lessons taught (approved) 38 of 46      |
|   Not taught 4 | Pending 3               |
|   Not entered 1                          |
|                                          |
|  +------------------------------------+  |
|  | Cases waiting for your comment  3  |  |
|  | Overdue promises                2 (!)||
|  +------------------------------------+  |
|                                          |
|  Latest announcements                    |
|  Home | Reports | Cases | More           |
+------------------------------------------+
```

**Fields:** approved attendance rate with stream counts by status, approved lesson counts by outcome, cases for Head comment, overdue promises (read), announcements, number of students to follow up (from approved marks only, [S-STU-08](students.md#s-stu-08-at-risk-list-wanafunzi-wanaohitaji-ufuatiliaji)). **Actions:** open report, open case to comment and close ([S-REV-07](review-and-followup.md#s-rev-07-head-comment-and-close-maoni-ya-mkuu-wa-shule)), post announcement. The Head approves nothing in the normal chain, so there is no approval queue card. A "Stuck item" card appears only when an item reached level 4 (override, BR-030).

## S-DSH-04 Dashboard: Deputy Head Teacher (Makamu Mkuu wa Shule)

**Release:** R1.  
**Roles:** `deputy_head` R  
**FR:** FR-ATT-009, FR-FUP-007, FR-RPT-001, FR-STF-003, FR-USR-006

```text
+------------------------------------------+
|  Deputy Head              [Ms. Lema] v   |
+------------------------------------------+
|  Waiting for you (fallback)              |
|  Attendance 1   Lessons 2   Staff 1      |
|  [ OPEN QUEUE ]                          |
|                                          |
|  Evening report 16:30          [Open]    |
|   Not entered 3 | Draft 2 | Returned 1   |
|   Long pending 1 | Overdue 2 (!)         |
|                                          |
|  Reviewers away today                    |
|   Mr. Kimaro (Senior Discipline) [Edit]  |
|  [ Declare someone unavailable ]         |
|                                          |
|  Attendance today (all states)           |
|   Approved 11 | Pending 2 | Not entered 1|
|                                          |
|  Home | Queue | Reports | More           |
+------------------------------------------+
```

**Fields:** items eligible for the deputy by delegation, timeout, exclusion or vacancy with the reason, evening report summary, reviewers marked unavailable, attendance today in all states (the Deputy sees all states, FR-ATT-009), number of students to follow up ([S-STU-08](students.md#s-stu-08-at-risk-list-wanafunzi-wanaohitaji-ufuatiliaji), FR-STU-011). **Actions:** open queue ([S-REV-01](review-and-followup.md#s-rev-01-approval-queue-foleni-ya-idhini)), declare a reviewer unavailable for a date ([S-ADM-05](admin.md#s-adm-05-unavailability-and-delegation-kutokuwepo-na-kukabidhi)), open evening report, open missed-lesson cases.

## S-DSH-05 Dashboard: Chief Academic Master (Mtaaluma Mkuu)

**Release:** R1.  
**Roles:** `chief_academic` R  
**FR:** FR-LES-005, FR-DOC-002, FR-FUP-005, FR-FUP-007, FR-FUP-008, FR-LES-012

```text
+-----------------------------------------+
|  Chief Academic           [Mr. Temu] v  |
+-----------------------------------------+
|  To review                              |
|  Lesson records 6   Documents 2         |
|  [ OPEN QUEUE ]                         |
|                                         |
|  Make-up lessons                        |
|  To confirm 2 | Overdue 2 (!) | Waive? 0|
|                                         |
|  Compliance this term                   |
|  Taught without plan      7             |
|  Subjects without scheme  2             |
|                                         |
|  Topic coverage (Form II) 61 %          |
|  Timetable     [ Edit ]  [ Cover ]      |
|                                         |
|  Home | Queue | Timetable | Reports     |
+-----------------------------------------+
```

**Fields:** counts of lesson records and documents to review, make-up reports to confirm, overdue promises, compliance counts (FR-DOC-005), topic coverage summary. **Actions:** open queue, open make-up cases, edit timetable ([S-ADM-10](admin.md#s-adm-10-period-grid-and-timetable-ratiba)), open cover editor ([S-ADM-11](admin.md#s-adm-11-timetable-cover-and-swaps-mbadala-wa-kipindi)). Items the Chief entered or taught are not shown here, they go to the Deputy Head (BR-004).

## S-DSH-06 Dashboard: Assistant Academic Master (Mtaaluma Msaidizi)

**Release:** R1.  
**Roles:** `assistant_academic` R  
**FR:** FR-LES-002, FR-LES-007, FR-FUP-002, FR-FUP-003, FR-FUP-007, FR-ORG-009

```text
+-----------------------------------------+
|  Assistant Academic      [Mrs. Ngowi] v |
+-----------------------------------------+
|  Not entered today            3 (!)     |
|   P3 Form II A Physics  Juma    [Enter] |
|   P4 Form I B Maths     Neema   [Enter] |
|   P5 Form III A Civics  Asha    [Enter] |
|                                         |
|  Returned to you              1         |
|  Case steps to do                       |
|   Record explanation 2                  |
|   Record promise 1                      |
|   Overdue promises 2 (!)                |
|                                         |
|  Cover proposals waiting      1         |
|                                         |
|  Home | Lessons | Cases | More          |
+-----------------------------------------+
```

**Fields:** today's not entered periods, returned records, case steps, overdue promises, cover proposals. Entry buttons appear only when `lesson_entry_mode` is `academic_office` or `both` (FR-LES-007). **Actions:** enter a lesson record on behalf of a teacher ([S-LES-02](lessons.md#s-les-02-lesson-form-fomu-ya-somo)), record explanation and promise ([S-REV-04](review-and-followup.md#s-rev-04-missed-lesson-case-detail-kesi-ya-kipindi-kilichokosekana)), propose cover. The Assistant approves nothing.

## S-DSH-07 Dashboard: Senior Discipline Master (Mwalimu Mkuu wa Nidhamu)

**Release:** R1.  
**Roles:** `senior_discipline` R  
**FR:** FR-ATT-003, FR-ATT-008, FR-ATT-007, FR-STF-001, FR-STU-011

```text
+-----------------------------------------+
|  Senior Discipline       [Mr. Kimaro] v |
+-----------------------------------------+
|  Attendance to review          2        |
|  [ OPEN QUEUE ]                         |
|                                         |
|  Not submitted by 09:30        3 (!)    |
|   Form I B   Form III A   Form IV C     |
|                                         |
|  Absent students today         14       |
|   Follow-up due 4    [ Open list ]      |
|                                         |
|  Students to follow up         5        |
|   [ Open list ]                         |
|                                         |
|  Staff attendance today                 |
|   Entered 0 of 31      [ Enter ]        |
|                                         |
|  Home | Attendance | Staff | More       |
+-----------------------------------------+
```

**Fields:** items to review, streams not submitted after the cut-off (school setting), absentee count and follow-ups due, number of students to follow up (the at-risk list, derived from approved marks, [S-STU-08](students.md#s-stu-08-at-risk-list-wanafunzi-wanaohitaji-ufuatiliaji)), staff attendance entry status. **Actions:** open queue, open submission status ([S-ATT-03](attendance.md#s-att-03-submission-status-by-stream-hali-ya-mahudhurio)), open absentee list, enter staff attendance ([S-ATT-05](attendance.md#s-att-05-staff-attendance-entry-mahudhurio-ya-walimu)).

## S-DSH-08 Dashboard: Assistant Discipline Master (Mwalimu Msaidizi wa Nidhamu)

**Release:** R1.  
**Roles:** `assistant_discipline` R  
**FR:** FR-ATT-004, FR-ATT-008, FR-ATT-007, FR-STF-001

```text
+-----------------------------------------+
|  Assistant Discipline    [Mrs. Lyimo] v |
+-----------------------------------------+
|  Eligible for you (fallback)   1        |
|   Form II A  reason: delegation         |
|   [ OPEN QUEUE ]                        |
|                                         |
|  Not submitted by 09:30        3 (!)    |
|  Absent students today         14       |
|   Follow-up due 4    [ Open list ]      |
|  Staff attendance today                 |
|   Entered 31 of 31 [ok]                 |
|                                         |
|  Home | Attendance | Staff | More       |
+-----------------------------------------+
```

Same data as the Senior Discipline Master. The review card lists only items that became eligible for the assistant and shows the reason (delegation, timeout, exclusion or vacant).

**Fields:** as S-DSH-07 (including the number of students to follow up, FR-STU-011), plus the eligibility reason per item. **Actions:** as S-DSH-07.

## S-DSH-09 Dashboard: Teacher on Duty (Mwalimu wa Zamu)

**Release:** R1.  
**Roles:** `duty_teacher` R  
**FR:** FR-ANN-001, FR-ANN-002, FR-ORG-006

```text
+----------------------------------------+
|  On duty today            [Mr. Swai] v |
+----------------------------------------+
|  Duty: Mon 09-03 to Fri 13-03          |
|                                        |
|  Conduct report for today              |
|   Status: not filed (!)  [ FILE ]      |
|                                        |
|  Announcements                         |
|   You posted 1 today    [ + NEW ]      |
|   From others 2                        |
|                                        |
|  Next duty: 23-03 to 27-03             |
|  Home | Report | Announce | More       |
+----------------------------------------+
```

**Fields:** duty window from the roster, conduct report status for today, announcements. The role is active only inside the duty dates (roles scope `date_range`). Outside the window the person sees the baseline dashboard of a subject teacher or class teacher if they hold one. **Actions:** file conduct report ([S-COM-03](communications.md#s-com-03-duty-conduct-report-ripoti-ya-zamu)), post announcement ([S-COM-02](communications.md#s-com-02-compose-announcement-andika-tangazo)).

## S-DSH-10 Dashboard: Class Teacher (Mwalimu wa Darasa)

**Release:** R1.  
**Roles:** `class_teacher` R  
**FR:** FR-ATT-001, FR-ATT-003, FR-ATT-012, FR-ATT-013, FR-SYN-001, FR-STU-011

```text
+-----------------------------------------+
|  Form II A                [Ms. Mwita] v |
+-----------------------------------------+
|  [!] 2 items waiting to send (S-STA-01) |
|                                         |
|  Attendance today, Fri 13-03            |
|  Status: NOT ENTERED          (!)       |
|  Roll: 42 students (24 F, 18 M)         |
|  [        TAKE ATTENDANCE          ]    |
|                                         |
|  Recent                                 |
|  Thu 12-03  Approved  40 of 42 present  |
|  Wed 11-03  Approved  39 of 42 present  |
|                                         |
|  Students to follow up: 2  [ Open ]     |
|  My lessons today: 3   [ Open ]         |
|  Home | Attendance | Lessons | More     |
+-----------------------------------------+
```

**Fields:** today's attendance status for the stream (Not entered, Draft, Pending review, Returned, Approved), roll size by sex, recent days, offline queue count, students of the own stream to follow up ([S-STU-08](students.md#s-stu-08-at-risk-list-wanafunzi-wanaohitaji-ufuatiliaji), from the marks of the own stream). A person who is both class teacher and subject teacher sees the lesson card. **Actions:** take attendance ([S-ATT-01](attendance.md#s-att-01-class-attendance-form-fomu-ya-mahudhurio-ya-darasa)), open a returned record, open today's lessons.

## S-DSH-11 Dashboard: Subject Teacher (Mwalimu wa Somo)

**Release:** R1.  
**Roles:** `subject_teacher` R  
**FR:** FR-LES-001, FR-LES-006, FR-LES-009, FR-FUP-004, FR-FUP-007

```text
+-----------------------------------------+
|  My day                   [Mr. Juma] v  |
+-----------------------------------------+
|  Today, Fri 13-03                       |
|  P1 07:40 Form II A Physics  Taught     |
|  P3 09:20 Form II A Physics  Not entered|
|                              [ RECORD ] |
|  P5 11:00 Form IV B Physics  Upcoming   |
|                                         |
|  You owe                                |
|   Make-up lesson promised 18-03 16:00   |
|   [ Acknowledge ]                       |
|   Returned record 1      [ Open ]       |
|                                         |
|  My information   [ Open ]              |
|  Home | Lessons | My info | More        |
+-----------------------------------------+
```

**Fields:** today's periods with derived status, own promises (acknowledge and report make-up), returned records. When `lesson_entry_mode` is `academic_office` the RECORD button is replaced by "Entered by the academic office" and the page is read-only (FR-LES-007, FR-LES-009). **Actions:** open lesson form, acknowledge promise, report make-up ([S-REV-05](review-and-followup.md#s-rev-05-teacher-acknowledges-and-reports-make-up-thibitisha-na-ripoti-ya-fidia)), open My information ([S-LES-07](lessons.md#s-les-07-my-information-taarifa-zangu)).

## S-DSH-12 Dashboard: Storekeeper (Mtunza Stoo)

**Release:** R3.  
**Roles:** `storekeeper` R  
**FR:** FR-BOK-001, FR-BOK-002

```text
+-----------------------------------------+
|  Textbooks                [Mr. Kessy] v |
+-----------------------------------------+
|  Target: 1 book per 1 student           |
|  Titles: 48     Usable books: 1,204     |
|                                         |
|  Largest shortfalls                     |
|   Form II Physics        -18 books      |
|   Form I Mathematics     -12 books      |
|   Form III Chemistry      -9 books      |
|                                         |
|  [ + ADD STOCK ]   [ RATIO REPORT ]     |
|  Home | Stock | Reports | More          |
+-----------------------------------------+
```

**Fields:** target ratio (school setting), title count, usable books, shortfall per subject and form (BR-036). **Actions:** add or edit stock ([S-BOK-02](textbooks.md#s-bok-02-add-or-edit-stock-ongeza-au-hariri-vitabu)), open ratio report ([S-BOK-03](textbooks.md#s-bok-03-ratio-and-shortfall-by-subject-and-form-uwiano-na-upungufu)). The textbook module is a release R3 item, so the dashboard and navigation entry are hidden until the school enables it.
