# Screens: student and staff attendance

The attendance form is the most used screen of the product and the one with the hardest device constraints: a teacher with a 360 px wide phone, weak signal, and 2 minutes at the start of the day (NFR-USE-003). Design decisions:

- **Default is present.** Only exceptions are touched (FR-ATT-001). A stream of 42 with 3 absentees needs 3 taps plus Submit.
- **Totals are derived, never typed** (BR-006, FR-ATT-002). The "live count" panel shows the derived figures per sex while the teacher marks, so an error in names is seen at once. A mismatch between names and counts cannot exist, and the panel proves it by showing `Enrolled = Present + Truant + Permitted + Sick` for each sex.
- **Absentee names come from the roll**, not free text (FR-STU-002). There is no field to type a number of absentees.
- **Tick the absentees.** The teacher ticks only the students who are not present. Tapping a ticked name opens the student sheet of [S-STU-06](students.md#s-stu-06-tick-the-absentees-with-context-weka-alama-kwa-wasiokuwepo), which shows the recent pattern of that student from approved days (the marking rules stay FR-ATT-001 and FR-ATT-002).
- **Student-level history and flags** live in [students.md](students.md): attendance history of one student (S-STU-07), at-risk list (S-STU-08), derived card (S-STU-09). Punctuality is not recorded (BR-047).
- The form works offline (FR-SYN-001). The banner and conflict screens are in [system-states.md](system-states.md).
- No health detail: the status is the category `sick`, with no note field (FR-PRV-002, BR-012).

Status labels: Present (Yupo), Truant (Mtoro), Permitted (Ruhusa), Sick (Mgonjwa), from the [glossary](../../01-vision-and-scope/glossary.md).

## S-ATT-01 Class attendance form (Fomu ya mahudhurio ya darasa)

**Release:** R1 online, R2 offline drafts.  
**Roles:** `class_teacher` CUS; `senior_discipline` R; `assistant_discipline` R; `deputy_head` R  
**FR:** FR-ATT-001, FR-ATT-002, FR-ATT-003, FR-ATT-011, FR-ATT-012, FR-ATT-013, FR-SYN-001, FR-SYN-002, FR-PRV-002, BR-006, BR-010

English, with three absentees marked:

```text
+-----------------------------------------+
| < Form II A        Fri 13-03-2026       |
| [!] Waiting to send: 0       Online     |
+-----------------------------------------+
| Status: DRAFT                           |
| Tap a name only if the student is NOT   |
| present.                                |
| Filter: [All 42] [Absent 3]  [Search ]  |
+-----------------------------------------+
| 1 Amina Hassan   F   (P)  T   R   S     |
| 2 Baraka Joseph  M   (P)  T   R   S     |
| 3 Chausiku Omar  F    P  (T)  R   S     |
| 4 Daudi Mushi    M    P   T  (R)  S     |
| 5 Eliza Komba    F    P   T   R  (S)    |
| ...                                     |
| P=Present T=Truant R=Permitted S=Sick   |
+-----------------------------------------+
| Live count         Girls  Boys  Total   |
| Enrolled             24    18     42    |
| Present              22    17     39    |
| Truant                1     0      1    |
| Permitted             0     1      1    |
| Sick                  1     0      1    |
| Check girls 22+1+0+1 = 24 [ok]          |
| Check boys  17+0+1+0 = 18 [ok]          |
+-----------------------------------------+
| [ SAVE DRAFT ]        [ SUBMIT (3 abs) ]|
+-----------------------------------------+
```

Kiswahili:

```text
+------------------------------------------+
| < Kidato II A      Ijumaa 13-03-2026     |
| [!] Yanayosubiri kutumwa: 0   Mtandaoni  |
+------------------------------------------+
| Hali: RASIMU                             |
| Gusa jina la mwanafunzi ASIYEKUWEPO      |
| tu.                                      |
| Chuja: [Wote 42] [Waliokosekana 3]       |
+------------------------------------------+
| 1 Amina Hassan   K   (Y)  T   R   G      |
| 2 Baraka Joseph  M   (Y)  T   R   G      |
| 3 Chausiku Omar  K    Y  (T)  R   G      |
| 4 Daudi Mushi    M    Y   T  (R)  G      |
| 5 Eliza Komba    K    Y   T   R  (G)     |
| ...                                      |
| Y=Yupo T=Mtoro R=Ruhusa G=Mgonjwa        |
+------------------------------------------+
| Hesabu ya papo hapo  Kike  Kiume Jumla   |
| Walioandikishwa       24    18     42    |
| Waliopo               22    17     39    |
| Watoro                 1     0      1    |
| Ruhusa                 0     1      1    |
| Wagonjwa               1     0      1    |
| Ukaguzi kike  22+1+0+1 = 24 [sawa]       |
| Ukaguzi kiume 17+0+1+0 = 18 [sawa]       |
+------------------------------------------+
| [ HIFADHI RASIMU ]   [ TUMA (wasiopo 3) ]|
+------------------------------------------+
```

In Swahili the sex column uses K (kike, female) and M (kiume, male). The database value stays `F` or `M` (BR-016).

**Fields**

| Field | Type | Notes |
|-------|------|-------|
| Stream | fixed | The one stream of the teacher's assignment (BR-007). A teacher with two streams sees a stream picker first |
| Date | date | Today by default, server date in the school time zone (ADR-0014). Earlier dates only within `backdate_days` (FR-ATT-011) |
| Student row | segmented control, 4 options | One status per student from the roll on that date. Default present |
| Live count | read-only | Derived per sex and status |

**Validations**

- Every student on the roll has exactly one status (the control cannot be empty).
- The day is a school day (inside term, not a holiday). Otherwise the form shows "This is a holiday. Attendance is not taken." and no controls (FR-ATT-012, BR-011).
- The teacher is assigned to the stream for the date (BR-007). Otherwise S-STA-07 (permission denied).
- One session per stream per day (BR-010). If one exists, the form opens it (Draft, Returned) or shows its status (Submitted, Approved, S-ATT-02).
- Submit with 0 absentees asks "All 42 present?" once, to catch a mis-tap (a confirmation, not a block).
- The submit button is disabled while a draft has an unresolved roll change (S-STA-03).

**Actions:** mark, filter, search, save draft (local first when offline), submit (queued when offline, FR-SYN-001, FR-SYN-002). After Submit the screen shows "Sent for review to Senior Discipline Master" and the name of the eligible reviewer level, not a person's name when the level is a fallback.

## S-ATT-02 Attendance status and correction request (Hali na marekebisho)

**Release:** R1.  
**Roles:** `class_teacher` RUS; `senior_discipline` R; `assistant_discipline` R; `deputy_head` R; `head_teacher` R  
**FR:** FR-ATT-003, FR-ATT-009, FR-ATT-010, BR-005, BR-009

Shown when the teacher opens a session that is Submitted, Returned or Approved.

```text
+----------------------------------------+
| < Form II B        Thu 12-03-2026      |
+----------------------------------------+
| Status: RETURNED (!)                   |
| Returned by: Senior Discipline Master  |
| On 12-03 at 10:14                      |
| Reason:                                |
| "Three names marked truant were at     |
|  the sports field. Check and resend."  |
|                                        |
| Present 37  Truant 3  Permitted 1      |
| Sick 1      Enrolled 42                |
|                                        |
| [ EDIT AND RESUBMIT ]                  |
+----------------------------------------+
| Approved records show instead:         |
| Status: APPROVED [ok]  11-03 08:52     |
| [ REQUEST CORRECTION ]                 |
|   Reason * [ Student was sick, not  ]  |
|            [ truant                 ]  |
|   The approved figures stay in force   |
|   until a reviewer accepts the change. |
+----------------------------------------+
```

**Fields:** status, reviewer decision and reason, derived totals, for a revision the reason and a "revision pending" badge. **Validations:** the return reason is shown in full (it is at least 10 characters, BR-005). A correction request needs a reason of at least 10 characters. **Actions:** edit and resubmit a Returned record, request correction for an Approved record (starts `Revising`, FR-ATT-010), withdraw a pending revision. The reviewer cannot change figures, only accept or return (BR-005). `head_teacher` sees this screen only for approved records, and for pending or returned ones sees a status line with no figures (FR-ATT-009).

## S-ATT-03 Submission status by stream (Hali ya mahudhurio)

**Release:** R1.  
**Roles:** `senior_discipline` R; `assistant_discipline` R; `deputy_head` R; `head_teacher` R; `chief_academic` R; `assistant_academic` R; `duty_teacher` R; `school_admin` R  
**FR:** FR-ATT-008, FR-ATT-013, FR-ATT-009, FR-NTF-001

```text
+------------------------------------------------------------+
|  Attendance today  Fri 13-03-2026      Cut-off 09:30       |
+------------------------------------------------------------+
|  Stream     Class teacher   Status            Time         |
|  Form I A   Ms. Mwita       Approved          08:12        |
|  Form I B   (none)          NOT ENTERED (!)   -            |
|  Form II A  Mrs. Lyimo      Pending review    08:40        |
|  Form II B  Mr. Swai        Returned          09:02        |
|  Form III A Mr. Ally        NOT ENTERED (!)   -            |
|  Form IV C  Ms. Kessy       Draft on phone?   -            |
|  Summary: Approved 11, Pending 2, Returned 1, Not entered 3|
|  [ Remind class teachers ]                                 |
+------------------------------------------------------------+
```

**Fields:** stream, class teacher, status, time submitted. The discipline masters and the Deputy see all states and figures. `head_teacher` sees the status words and counts only, with figures only for Approved rows (FR-ATT-009). "Not entered" is never shown as zero absent (FR-ATT-013). A draft saved only on a phone cannot be seen by the server, so the row says "Not entered". **Validations:** none (read). **Actions:** open a stream's record (where the role allows), remind class teachers of streams not entered (an in-app notification, FR-NTF-001). The cut-off time is a school setting.

## S-ATT-04 Absent students and discipline follow-up (Wanafunzi wasiohudhuria)

**Release:** R1 for the list, R2 for follow-up notes.  
**Roles:** `senior_discipline` CRU; `assistant_discipline` CRU; `deputy_head` R; `head_teacher` R; `class_teacher` R  
**FR:** FR-ATT-006, FR-ATT-007, FR-ATT-009, FR-PRV-002, FR-PRV-004, FR-STU-007, BR-012

Absentee names are shown only to these roles (matrix, "Absentee names"). The follow-up records contact made, outcome category and next action date. It has no health field. The discipline masters read the guardian name and phone of a listed student from the Guardians tab of the profile ([S-STU-02](students.md#s-stu-02-student-profile-and-timeline-wasifu-wa-mwanafunzi)) to make the contact. The class teacher reads it only for students of the own stream. `deputy_head` and `head_teacher` read it too. The phone number is never part of the exported list (FR-STU-007, FR-PRV-004).

```text
+-----------------------------------------------------------+
|  Absent students   Fri 13-03-2026  [All streams v]        |
+-----------------------------------------------------------+
|  Student          Stream     Status     Follow-up         |
|  Chausiku Omar    II A       Truant     Due today (!)     |
|  Daudi Mushi      II A       Permitted  -                 |
|  Eliza Komba      II A       Sick       -                 |
|  Hamisi Said      IV C       Truant     Contacted 12-03   |
|  Days absent this term shown on tap: 3                    |
+-----------------------------------------------------------+
|  Follow-up: Chausiku Omar                                 |
|  Contact made *   [ Phone call to home        v ]         |
|  Outcome *        [ Will return Monday        v ]         |
|  Next action date [ 16-03-2026 ]                          |
|  (No field for illness or medical detail.)                |
|  [ CANCEL ]                              [ SAVE ]         |
+-----------------------------------------------------------+
|  [ Export list ]  Export carries a watermark and is logged|
+-----------------------------------------------------------+
```

**Fields:** student, stream, status, follow-up contact type, outcome category, next action date. **Validations:** contact and outcome are chosen from lists (no free text with medical detail), next action date is today or later. The list includes approved records, and Submitted records only for `senior_discipline`, `assistant_discipline` and `deputy_head` (the reviewers need them). **Actions:** save a follow-up, export (FR-PRV-004: watermark with user and date, logged in the audit log). Guardian contact data is not stored in R1 or R2, so "Phone call to home" is a note that the teacher made a call, not a stored number (FR-STU-005, OQ-015).

## S-ATT-05 Staff attendance entry (Mahudhurio ya walimu)

**Release:** R1.  
**Roles:** `senior_discipline` CUS; `assistant_discipline` CUS; `deputy_head` CUS (discipline masters only); `chief_academic` R; `assistant_academic` R; `head_teacher` R; `school_admin` R (daily counts only)  
**FR:** FR-STF-001, FR-STF-002, FR-STF-004, FR-STF-005, FR-SYN-001, BR-028

```text
+----------------------------------------+
| Staff attendance     Fri 13-03-2026    |
+----------------------------------------+
| Default: present.  Filter [Not present]|
+----------------------------------------+
| Juma Kileo       (P)  L   A            |
| Neema Lyimo       P   L  (A)           |
|    Reason [ Permitted             v ]  |
| Peter Swai        P  (L)  A            |
| Mr. Kimaro        -  -   -  locked     |
|    (you cannot enter your own)         |
| ...                                    |
| P=Present L=Late A=Absent              |
+----------------------------------------+
| Present 29  Late 1  Absent 1  = 31     |
| [ SAVE DRAFT ]            [ SUBMIT ]   |
+----------------------------------------+
```

**Fields:** every active staff membership (FR-STF-004, no "teacher role" prerequisite), presence (present, late, absent), absence reason category when absent (sick, permitted, official duty, unexcused). **Validations:** a person cannot enter or change their own row, the row shows "locked" (FR-STF-002). Absent needs a reason category. The entry is informational and never decides who may review (FR-STF-005, BR-028). **Actions:** save draft, submit. Entry by one discipline master for the other is allowed, and `deputy_head` enters for both (roles section 6).

**Who enters a discipline master.** A discipline master cannot enter their own row. The other discipline master or `deputy_head` enters it, so a school with one discipline master can still record it. The deputy sees the discipline masters only. `school_admin` opens a counts-only view (present, late, absent per day) and never sees names or absence reasons.

## S-ATT-06 Staff attendance review (Ukaguzi wa mahudhurio ya walimu)

**Release:** R1.  
**Roles:** `deputy_head` RA; `head_teacher` RA; `senior_discipline` R; `assistant_discipline` R; `chief_academic` R; `assistant_academic` R  
**FR:** FR-STF-003, FR-STF-005, BR-005, BR-029

Uses the same card layout as the approval queue detail ([S-REV-02](review-and-followup.md#s-rev-02-review-detail-and-return-with-reason-kagua-na-rudisha)) with staff figures.

```text
+----------------------------------------+
| < Queue        Staff attendance 13-03  |
+----------------------------------------+
| Entered by Mrs. Lyimo at 08:05         |
| Present 29  Late 1  Absent 1  = 31     |
| Absent: Neema Lyimo (permitted)        |
|                                        |
| Context: no one is marked on leave     |
| today for you (for information only)   |
|                                        |
| [ RETURN... ]           [ APPROVE ]    |
+----------------------------------------+
```

**Fields:** entered figures (read only), author, time. **Validations:** return needs a reason (at least 10 characters, BR-005). A reviewer cannot review a record they entered or are the subject of (BR-004), the Head is level 2 (roles section 6). **Actions:** approve, return. The first valid decision wins, the second reviewer sees "Already reviewed by ..." (BR-029).

## S-ATT-07 Stream attendance history (Historia ya mahudhurio)

**Release:** R1.  
**Roles:** `class_teacher` R; `senior_discipline` R; `assistant_discipline` R; `deputy_head` R; `head_teacher` R  
**FR:** FR-ATT-005, FR-ATT-009, FR-RPT-002, FR-RPT-007

```text
+----------------------------------------+
| Form II A  Term 1                      |
+----------------------------------------+
| Attendance rate (approved)   93.8 %    |
| School days counted: 38                |
+----------------------------------------+
| Date        Status      Pres. Abs.     |
| Fri 13-03   Pending     -     -        |
| Thu 12-03   Approved    40    2        |
| Wed 11-03   Approved    39    3        |
| Tue 10-03   Returned    -     -  (!)   |
| Mon 09-03   Holiday     -     -        |
| [ Make a report ]                      |
+----------------------------------------+
```

**Fields:** date, status, present, absent (approved rows only, BR-032). **Actions:** open a day, open report picker ([S-RPT-01](reports.md#s-rpt-01-report-picker-chagua-ripoti)). **Validations:** none (read). The class teacher sees only their stream.
