# Screens: lessons, plans and My information

Period statuses are derived, never stored as one flag ([state-machines.md section 6](../../02-requirements/state-machines.md#6-what-the-user-sees-for-a-timetable-period-display-semantics)). The screens below show these words: Upcoming (Inakuja), Not entered (Haijajazwa), Draft (Rasimu), Pending review (Inasubiri), Returned (Imerudishwa), Taught (Imefundishwa), Not taught (Haikufundishwa), Holiday (Likizo). Compensated periods keep "Not taught" and add a green badge (FR-FUP-010).

Who keys a lesson record depends on the school setting `lesson_entry_mode` (FR-LES-007): `teacher_self`, `academic_office` or `both`. The screens adapt: buttons for entry are hidden for roles that may not enter under the current mode.

## S-LES-01 Today's lessons (Vipindi vya leo)

**Release:** R1 online, R2 offline drafts.  
**Roles:** `subject_teacher` CRUS; `assistant_academic` CRUS; `chief_academic` R; `class_teacher` R; `deputy_head` R  
**FR:** FR-LES-001, FR-LES-006, FR-LES-007, FR-LES-010, FR-SYN-001, BR-013

```text
+------------------------------------------+
| Today's lessons   Fri 13-03-2026         |
| Teacher: [ Juma Kileo            v ]     |
| [!] Waiting to send: 1                   |
+------------------------------------------+
| P1 07:40-08:20  Form II A  Physics       |
|    TAUGHT  Forces 2.1          [View]    |
| P2 08:20-09:00  Form IV B  Physics       |
|    DRAFT (on this phone)      [Continue] |
| P3 09:20-10:00  Form II A  Physics       |
|    NOT ENTERED (!)            [RECORD]   |
| P5 11:00-11:40  Form III A Physics       |
|    UPCOMING                              |
| P6 11:40-12:20  Form I B   Physics       |
|    RETURNED (!) see reason    [Open]     |
+------------------------------------------+
| Compliance: plans missing 1 | exercises 2|
+------------------------------------------+
```

**Fields:** period, time, stream, subject, derived status, topic for taught periods. The teacher picker is shown to `assistant_academic` and `chief_academic` (entering on behalf of a teacher). **Validations:** none (read). Holiday days show "Holiday (Likizo)" and no entry buttons (BR-011). **Actions:** record, continue draft, view, open returned. Periods where the teacher is not timetabled or cover are not listed (BR-007). Earlier days are reachable by the date picker within `backdate_days` (FR-LES-010).

## S-LES-02 Lesson form (Fomu ya somo)

**Release:** R1.  
**Roles:** `subject_teacher` CRUS; `assistant_academic` CRUS; `chief_academic` CRUS; `class_teacher` R; `deputy_head` R; `head_teacher` R; `school_admin` R  
**FR:** FR-LES-002, FR-LES-003, FR-LES-004, FR-LES-007, FR-LES-008, FR-LES-011, BR-012, BR-015

Outcome taught:

```text
+----------------------------------------+
| < P3 Form II A Physics  Fri 13-03      |
| Teacher: Juma Kileo  Entered by: you   |
+----------------------------------------+
| Outcome *   (o) Taught  ( ) Not taught |
|                                        |
| Topic *      [ 2 Forces            v ] |
| Subtopic *   [ 2.2 Hooke's law     v ] |
| Note         [ Practical with      ]   |
|              [ springs             ]   |
|                                        |
| Exercise                               |
|  Given?  (o) Yes ( ) No   How many [2] |
|  Marked? (o) Yes ( ) No                |
|  Feedback given? ( ) Yes (o) No  (!)   |
|                                        |
| Lesson plan: Forces, Term 1  [Change]  |
| (or "No plan" shown as a warning)      |
|                                        |
| [ SAVE DRAFT ]            [ SUBMIT ]   |
+----------------------------------------+
```

Outcome not taught:

```text
+----------------------------------------+
| Outcome *   ( ) Taught  (o) Not taught |
|                                        |
| Reason *    [ Teacher absent       v ] |
|   Teacher absent / late, students      |
|   absent, event, exam, no room,        |
|   public holiday, other                |
| Note *      [ Attending a funeral  ]   |
|             (no medical detail)        |
|                                        |
| After approval a follow-up case is     |
| created automatically.                 |
| [ SAVE DRAFT ]            [ SUBMIT ]   |
+----------------------------------------+
```

Cover lesson (FR-LES-011): a line under the header reads "Timetabled: Juma Kileo. Taught by: Peter Swai (cover)". Both are stored.

**Fields:** outcome, topic and subtopic (from the syllabus of the subject and form), note, reason category (teacher absent, teacher late, students absent, event, exam, no room, public holiday, other), exercise block (given, number, marked, feedback given), lesson plan link. **Validations:**

- Outcome is required. Taught needs a topic and a subtopic. Not taught needs a reason category and a note (state-machines section 2).
- Exercise warnings (feedback not given, exercise not given) are shown as amber compliance messages and **do not block** submission (FR-LES-003, BR-015).
- "No plan" is shown as a warning and does not block (FR-LES-004).
- No diagnosis or medical words: the note accepts plain text and a visible hint states this, because sick leave is recorded as a category only (BR-012). The system does not try to detect medical text.
- Only the timetabled teacher, an approved cover, or the academic office (depending on mode) may enter. Others see S-STA-07 (BR-007).
- Editing an Approved record opens a revision with a reason of at least 10 characters. The approved version stays effective until the revision is reviewed (FR-LES-008, BR-009).

**Actions:** save draft, submit, withdraw revision. When `entered_by` differs from `teacher_id` the header shows both names.

## S-LES-03 Weekly lesson status (Hali ya vipindi wiki hii)

**Release:** R1.  
**Roles:** `subject_teacher` R; `assistant_academic` R; `chief_academic` R; `deputy_head` R; `class_teacher` R  
**FR:** FR-LES-006, BR-014, FR-FUP-010

```text
+----------------------------------------------------------+
|  Week 09-03 to 13-03   Teacher [All v]  Stream [II A v]  |
+----------------------------------------------------------+
|        Mon        Tue        Wed        Thu        Fri   |
|  P1    Taught     Taught     Pending    Taught     Taught|
|  P2    Taught     Not ent.(!)Taught     Returned(!)Taught|
|  P3    Not taught Taught     Taught     Taught     NotEnt|
|        +comp.13-03                                       |
|  P4    Taught     Draft      Taught     Taught     Upcom.|
|  Legend: Taught | Not taught | Pending | Returned |      |
|          Not entered | Draft | Holiday | Upcoming        |
|  Not entered, Not taught and Pending are never merged.   |
+----------------------------------------------------------+
```

**Fields:** derived status per period, compensated badge `+comp. <date>` on a Not taught period. **Actions:** tap a cell to open the record. Status uses a word and symbol, never colour alone. Report numbers use approved records only for `head_teacher` (FR-RPT-007).

## S-LES-04 Lesson plans and schemes of work (Andalio na maazimio ya kazi)

**Release:** R1.  
**Roles:** `subject_teacher` CRUS; `assistant_academic` CRUS; `chief_academic` RA; `deputy_head` RA; `head_teacher` R; `school_admin` R  
**FR:** FR-DOC-001, FR-DOC-002, FR-DOC-003, FR-DOC-004, FR-DOC-007

```text
+-----------------------------------------------------------+
|  Documents          Term [1 v]  Type [All v] [+ Upload]   |
+-----------------------------------------------------------+
|  Type        Subject   Stream   Title           Status    |
|  Scheme      Physics   II A     Term 1 scheme   Approved  |
|  Plan        Physics   II A     Forces          Pending   |
|  Plan        Physics   IV B     Electricity     Returned  |
|  Scheme      Physics   IV B     Term 1 scheme   Paper only|
|  Superseded versions are hidden, open a row to see them.  |
+-----------------------------------------------------------+
```

**Fields:** type (lesson plan or scheme of work), subject, stream, title, term, status (Draft, Submitted, Returned, Approved, Superseded), "Paper only" flag. **Actions:** upload ([S-LES-05](#s-les-05-upload-or-edit-document-pakia-andalio)), open, replace with a new version (the old version becomes Superseded and is kept, state-machines section 3), review in the queue. The list shows only what the role may see: authors see their own, reviewers see all, `head_teacher` sees approved ones (FR-DOC-004).

## S-LES-05 Upload or edit document (Pakia andalio)

**Release:** R1 (structured in-app plan form is R3, FR-DOC-006).  
**Roles:** `subject_teacher` CUS; `assistant_academic` CUS; `chief_academic` CUS  
**FR:** FR-DOC-001, FR-DOC-003, FR-DOC-004, FR-DOC-007, NFR-SEC-007, FR-SYN-001

```text
+----------------------------------------+
| < Documents        Upload              |
+----------------------------------------+
| Type *     (o) Lesson plan             |
|            ( ) Scheme of work          |
| Subject *  [ Physics             v ]   |
| Stream *   [ Form II A           v ]   |
| Term *     [ Term 1              v ]   |
| Title *    [ Forces              ]     |
|                                        |
| File *     [ Choose file ]             |
|   forces-plan.pdf  2.4 MB  [Remove]    |
|   PDF, DOC, DOCX or image, up to 10 MB |
|   [====------] 42%  waits for network  |
|                                        |
| [ ] Paper only (no file)  (Chief only) |
|                                        |
| [ SAVE DRAFT ]            [ SUBMIT ]   |
+----------------------------------------+
```

**Fields:** type, subject, stream, term, title, file, paper-only flag. **Validations:** file type in the allow list and size at most 10 MB (FR-DOC-001, OQ-020), the type is checked by content and not only by extension at upload (FR-DOC-007, release R2), submit needs the file or the paper-only flag. Paper-only is offered only to `chief_academic` (FR-DOC-003). **Actions:** save draft, submit, resume upload. Offline, metadata is saved and the file uploads when the network returns (offline scope). Files are private and opened through short-lived links (FR-DOC-004, NFR-SEC-007).

## S-LES-06 Plan and scheme compliance (Ufuatiliaji wa maandalio)

**Release:** R1.  
**Roles:** `chief_academic` R; `assistant_academic` R; `deputy_head` R; `head_teacher` R; `school_admin` R  
**FR:** FR-DOC-005, FR-LES-004, BR-015

```text
+----------------------------------------------------------+
|  Compliance, Term 1              Subject [All v]         |
+----------------------------------------------------------+
|  Lessons taught without an approved plan       7         |
|    Physics II A  3   Civics III A  2   Maths I B  2      |
|  Subjects without an approved scheme this term  2        |
|    Geography II, Civics I                                |
|  Exercises: given 88 %  marked 74 %  feedback 61 %       |
|  [ Open report ]                                         |
+----------------------------------------------------------+
```

**Fields:** counts and lists from approved records. **Actions:** open list, open compliance report ([S-RPT-08](reports.md#s-rpt-08-layout-lesson-plans-and-schemes-of-work-compliance-andalio-na-maazimio)). These are indicators, not blocks (BR-015).

## S-LES-07 My information (Taarifa zangu)

**Release:** R1.  
**Roles:** `subject_teacher` R; `class_teacher` R; `duty_teacher` R; ALLSCHOOL R  
**FR:** FR-LES-009, FR-FUP-004, FR-ANN-001, BR-012

A read-only page of the person's own data. It is the only teaching screen that a teacher with no entry right needs.

```text
+----------------------------------------+
| My information      Juma Kileo         |
+----------------------------------------+
| [Timetable][Lessons][Exercises][Docs]  |
| [Cases][Announcements]                 |
+----------------------------------------+
| Timetable this week                    |
|  Mon P1 II A Physics                   |
|  Mon P2 IV B Physics                   |
|  ...                                   |
| Lessons, last 14 days                  |
|  Taught 19  Not taught 1  Pending 2    |
|  Not entered 0                         |
| Make-up cases                          |
|  Forces, 10-03: Promised 18-03 16:00   |
|  [ Acknowledge ] [ Report make-up ]    |
| Documents: Approved 3  Returned 1      |
+----------------------------------------+
```

**Fields:** own timetable, own lesson records with derived status, own exercises, own documents, own make-up cases, announcements addressed to the person (baseline capabilities, roles section 3). **Validations:** none. **Actions:** open an item, acknowledge a promise, report make-up ([S-REV-05](review-and-followup.md#s-rev-05-teacher-acknowledges-and-reports-make-up-thibitisha-na-ripoti-ya-fidia)). No edit buttons appear unless `lesson_entry_mode` gives the role entry rights and then the links open S-LES-02.
