# Screens: approval queue and missed-lesson follow-up

Review is **online only**: a reviewer must see the current submitted state ([offline-first-and-sync.md section 1](../../03-architecture/offline-first-and-sync.md)). When the device is offline these screens show the cached list with the banner "Reviews need a network" and disable Approve and Return.

Rules for review screens:

- A reviewer accepts or returns. There is no edit control for figures or content (BR-005, FR-ATT-003).
- A return needs a written reason of at least 10 characters (BR-005). The reason is shown in full to the author.
- The queue lists only items for which the person is **eligible now**, with the reason: normal, delegation, timeout, exclusion, vacant (BR-027, ADR-0003). Items the person entered or taught never appear (BR-004).
- First valid decision wins. A second reviewer sees "Already reviewed by ... at ..." and the item leaves the list (BR-029).
- Staff attendance of a reviewer never changes what the queue shows (BR-028).

## S-REV-01 Approval queue (Foleni ya idhini)

**Release:** R1.  
**Roles:** `senior_discipline` RA; `assistant_discipline` RA; `deputy_head` RA; `chief_academic` RA; `head_teacher` RA  
**FR:** FR-ATT-003, FR-ATT-004, FR-LES-005, FR-DOC-002, FR-STF-003, FR-NTF-001, BR-027, BR-029, BR-030

English:

```text
+----------------------------------------+
| Approval queue                  (3)    |
+----------------------------------------+
| [To review 3] [Reviewed today]         |
| Type: [All v]  Sort: [Oldest first v]  |
+----------------------------------------+
| ATTENDANCE  Form II A  Fri 13-03       |
|  By Mrs. Lyimo, sent 08:40             |
|  39 present, 3 absent                  |
|  Why you: normal                       |
|                              [ OPEN ]  |
+----------------------------------------+
| ATTENDANCE  Form II B  Fri 13-03       |
|  By Mr. Swai, sent 06:55 (3 h ago)     |
|  Why you: timeout, level 2 (!)         |
|                              [ OPEN ]  |
+----------------------------------------+
| ATTENDANCE  Form I A   Thu 12-03       |
|  REVISION requested by Ms. Mwita       |
|  Why you: normal        [ OPEN ]       |
+----------------------------------------+
| Home | Queue | Reports | More          |
+----------------------------------------+
```

Kiswahili:

```text
+------------------------------------------+
| Foleni ya idhini                (3)      |
+------------------------------------------+
| [Za kukagua 3] [Zilizokaguliwa leo]      |
| Aina: [Zote v]  Panga: [Za zamani v]     |
+------------------------------------------+
| MAHUDHURIO  Kidato II A  Ijumaa 13-03    |
|  Na Mwl. Lyimo, imetumwa 08:40           |
|  Waliopo 39, wasiopo 3                   |
|  Kwa nini wewe: kawaida                  |
|                              [ FUNGUA ]  |
+------------------------------------------+
| MAHUDHURIO  Kidato II B  Ijumaa 13-03    |
|  Na Mwl. Swai, imetumwa 06:55 (saa 3)    |
|  Kwa nini wewe: muda umepita, ngazi 2 (!)|
|                              [ FUNGUA ]  |
+------------------------------------------+
| MAHUDHURIO  Kidato I A   Alhamisi 12-03  |
|  MAREKEBISHO yameombwa na Mwl. Mwita     |
|  Kwa nini wewe: kawaida  [ FUNGUA ]      |
+------------------------------------------+
| Nyumbani | Foleni | Ripoti | Zaidi       |
+------------------------------------------+
```

**Fields:** type (attendance, lesson record, document, staff attendance), subject (stream or teacher), author, time sent, summary figures for the reviewers who may see figures, eligibility reason (normal, delegation, timeout with level, exclusion, vacant, override), revision badge. `head_teacher` sees only items that reached level 4 or that the Head may comment on. **Validations:** none (read). **Actions:** open an item ([S-REV-02](#s-rev-02-review-detail-and-return-with-reason-kagua-na-rudisha)), filter by type, sort. The number on the tab is the count of items the person may act on now. Swahili copy uses the keys in [i18n-and-copy.md](../i18n-and-copy.md).

## S-REV-02 Review detail and return with reason (Kagua na rudisha)

**Release:** R1.  
**Roles:** `senior_discipline` RA; `assistant_discipline` RA; `deputy_head` RA; `chief_academic` RA; `head_teacher` RA  
**FR:** FR-ATT-003, FR-LES-005, FR-DOC-002, FR-AUD-001, BR-004, BR-005, BR-029, BR-030

English, with the return dialog open:

```text
+----------------------------------------+
| < Queue     Attendance Form II A       |
+----------------------------------------+
| Fri 13-03-2026  By Mrs. Lyimo 08:40    |
| Why you: normal (level 1)              |
|                                        |
|               Girls  Boys  Total       |
| Enrolled        24    18     42        |
| Present         22    17     39        |
| Truant           1     0      1        |
| Permitted        0     1      1        |
| Sick             1     0      1        |
|                                        |
| Absent: Chausiku Omar (Truant)         |
|         Daudi Mushi (Permitted)        |
|         Eliza Komba (Sick)             |
|                                        |
| You cannot change these figures.       |
| [ RETURN WITH REASON ]   [ APPROVE ]   |
+----------------------------------------+
| Return to Mrs. Lyimo                   |
| Reason * (at least 10 characters)      |
| [ Chausiku was seen at the sports   ]  |
| [ field. Please check and resend.   ]  |
| 58 characters                          |
| [ CANCEL ]               [ RETURN ]    |
+----------------------------------------+
```

Kiswahili, return dialog:

```text
+----------------------------------------+
| Rudisha kwa Mwl. Lyimo                 |
| Sababu * (angalau herufi 10)           |
| [ Chausiku ameonekana uwanjani.     ]  |
| [ Tafadhali hakiki na utume tena.   ]  |
| herufi 58                              |
| Huwezi kubadilisha takwimu. Unaweza    |
| kuidhinisha au kurudisha tu.           |
| [ GHAIRI ]               [ RUDISHA ]   |
+----------------------------------------+
```

**Fields:** the record as submitted (read only), author, time, eligibility reason and level, return reason (text, required to return). For a revision the screen shows old and new figures side by side. For an override at level 4 (`head_teacher`) a mandatory comment field "Why is this item stuck?" appears and the result is flagged (BR-030). **Validations:** reason at least 10 characters, the decision is refused if someone else already decided ("Already reviewed by Mr. Kimaro at 08:52. Nothing changed."), the reviewer is not the author or the teacher concerned (BR-004). **Actions:** approve, return, back. A lesson record shows outcome, topic, subtopic, reason and exercise fields. A document shows the file through a signed link. Absentee names appear only for roles allowed to see them (matrix), so a `chief_academic` reviewing lessons never sees them.

## S-REV-03 Missed-lesson follow-up list (Vipindi vilivyokosekana)

**Release:** R1.  
**Roles:** `assistant_academic` CRU; `chief_academic` R; `deputy_head` R; `head_teacher` R; `school_admin` R; `subject_teacher` R  
**FR:** FR-FUP-001, FR-FUP-003, FR-FUP-007, FR-FUP-010, FR-RPT-001, BR-014, BR-021

English:

```text
+----------------------------------------------------------+
|  Missed lessons            Term 1    Teacher [All v]     |
+----------------------------------------------------------+
|  [Open 9] [Overdue 2 (!)] [Compensated 5] [Closed 12]    |
+----------------------------------------------------------+
|  Date   Period Class  Subject  Teacher  Step       Due   |
|  10-03  P3     II A   Physics  Juma K. Recorded          |
|  06-03  P1     IV B   Maths    Neema L. Explanation      |
|  04-03  P4     I B    Civics   Asha M. Promised  12-03   |
|                                    OVERDUE (!)  [Open]   |
|  02-03  P2     II A   Physics  Juma K. Make-up reported  |
|  27-02  P5     III A  Biology  Peter S. Compensated      |
|                                            on 09-03      |
+----------------------------------------------------------+
```

Kiswahili:

```text
+--------------------------------------------------------------------+
|  Vipindi vilivyokosekana   Muhula 1   Mwalimu [Wote v]             |
+--------------------------------------------------------------------+
|  [Wazi 9] [Zilizochelewa 2 (!)] [Zilizofidiwa 5] [Zilizofungwa 12] |
+--------------------------------------------------------------------+
|  Tarehe Kipindi Darasa Somo   Mwalimu Hatua        Mwisho          |
|  10-03  P3      II A   Fizikia Juma K. Imerekodiwa                 |
|  06-03  P1      IV B   Hisabati Neema L. Maelezo yamepokelewa      |
|  04-03  P4      I B    Uraia  Asha M. Imeahidiwa 12-03             |
|                                 IMECHELEWA (!) [Fungua]            |
|  02-03  P2      II A   Fizikia Juma K. Fidia imeripotiwa           |
|  27-02  P5      III A  Baiolojia Peter S. Imefidiwa 09-03          |
+--------------------------------------------------------------------+
```

**Fields:** original period date, period, stream, subject, teacher, step (Recorded, Explanation received, Promised, Make-up reported, Compensated, Waived, Closed) and the derived Overdue flag. **Validations:** none (read). A case exists only after a lesson record was approved as not taught (FR-FUP-001), so a period still Not entered is never in this list (BR-014). **Actions:** open a case, filter by step. An Overdue case shows a red alert with a word, also on the dashboards of `assistant_academic`, `chief_academic`, `deputy_head` and the teacher (FR-FUP-007). A subject teacher sees only their own cases.

## S-REV-04 Missed-lesson case detail (Kesi ya kipindi kilichokosekana)

**Release:** R1.  
**Roles:** `assistant_academic` CRUX; `chief_academic` RX; `deputy_head` RX; `head_teacher` RX; `subject_teacher` RX; `school_admin` R  
**FR:** FR-FUP-001, FR-FUP-002, FR-FUP-003, FR-FUP-009, FR-FUP-010, BR-020, BR-021, BR-023, BR-024, BR-012

English, case in state Explanation received, for the academic office:

```text
+----------------------------------------+
| < Cases      Physics II A, 10-03 P3    |
+----------------------------------------+
| Teacher: Juma Kileo                    |
| Not taught: Teacher absent             |
| Approved by Mr. Temu, 11-03            |
+----------------------------------------+
| Steps                                  |
| [x] 1 Recorded                11-03    |
| [x] 2 Explanation received    12-03    |
|       Letter, recorded by Mrs. Ngowi   |
| [o] 3 Promise make-up                  |
| [ ] 4 Teacher reports make-up          |
| [ ] 5 Confirmed                        |
| [ ] 6 Head comment, closed             |
+----------------------------------------+
| Promise make-up lesson                 |
| Date *  [ 18-03-2026 ]                 |
| Time *  [ 16:00 ]   Slot [ Free P8 v ] |
| Must be in the future.                 |
| Reschedules used: 0 of 2               |
| [ CANCEL ]             [ SAVE PROMISE ]|
+----------------------------------------+
| History (nothing is overwritten)       |
| 12-03 Explanation: letter              |
| 11-03 Case created by the system       |
+----------------------------------------+
```

Kiswahili, same case:

```text
+----------------------------------------+
| < Kesi    Fizikia II A, 10-03 P3       |
+----------------------------------------+
| Mwalimu: Juma Kileo                    |
| Haikufundishwa: Mwalimu hakuwepo       |
| Imeidhinishwa na Mwl. Temu, 11-03      |
+----------------------------------------+
| Hatua                                  |
| [x] 1 Imerekodiwa             11-03    |
| [x] 2 Maelezo yamepokelewa    12-03    |
|       Barua, imerekodiwa na Mwl. Ngowi |
| [o] 3 Ahadi ya kufidia                 |
| [ ] 4 Mwalimu aripoti fidia            |
| [ ] 5 Imethibitishwa                   |
| [ ] 6 Maoni ya Mkuu, imefungwa         |
+----------------------------------------+
| Ahadi ya kipindi cha kufidia           |
| Tarehe * [ 18-03-2026 ]                |
| Saa *    [ 16:00 ]   Nafasi [ P8 v ]   |
| Lazima iwe siku ijayo.                 |
| Mara za kupanga upya: 0 kati ya 2      |
| [ GHAIRI ]           [ HIFADHI AHADI ] |
+----------------------------------------+
| Historia (hakuna kinachofutwa)         |
| 12-03 Maelezo: barua                   |
| 11-03 Kesi imefunguliwa na mfumo       |
+----------------------------------------+
```

**Fields:** derived original lesson data, teacher, reason category, steps with dates and actors, explanation kind (verbal or letter), promise date and time, free-slot choice for the make-up period, reschedule count, history. **Validations:**

- Explanation kind is required to record an explanation (FR-FUP-002). The explanation content is not stored as free text beyond a short note, and never holds medical detail (BR-012).
- The promised date and time must be in the future (BR-021). The make-up must use a free timetable slot or an extra period so that it is itself a lesson record (BR-022).
- Reschedules keep earlier promises in the history. After 2 reschedules a `deputy_head` must approve (BR-024, FR-FUP-009). The screen shows "Needs Deputy Head approval" and routes the request.
- The original period stays Not taught. The screen never offers "change to taught" (BR-023, FR-FUP-010).

**Actions by role:** `assistant_academic`, `deputy_head` and `head_teacher` record the explanation. `assistant_academic` records the promise and reschedules. `subject_teacher` acknowledges and reports (S-REV-05). `chief_academic`, `deputy_head` (fallback) or `assistant_academic` (second-party rule) confirm ([S-REV-06](#s-rev-06-confirm-or-waive-make-up-thibitisha-au-samehe-fidia)). `head_teacher` comments and closes ([S-REV-07](#s-rev-07-head-comment-and-close-maoni-ya-mkuu-wa-shule)). Online only.

## S-REV-05 Teacher acknowledges and reports make-up (Thibitisha na ripoti ya fidia)

**Release:** R1.  
**Roles:** `subject_teacher` RX; `assistant_academic` CRUX  
**FR:** FR-FUP-004, FR-FUP-003, BR-020, BR-022

```text
+----------------------------------------+
| < My information      Make-up lesson   |
+----------------------------------------+
| Missed: Physics II A, 10-03 P3         |
| Promised: 18-03-2026 at 16:00          |
| [ I acknowledge this date ]            |
+----------------------------------------+
| Report the make-up lesson              |
| Date given *  [ 18-03-2026 ]           |
| Time *        [ 16:00 ]                |
| Lesson record [ Create in slot P8 ]    |
|   Topic * [ 2.2 Hooke's law      v ]   |
| Exercise given? (o) Yes ( ) No         |
| [ CANCEL ]             [ SEND REPORT ] |
+----------------------------------------+
| No working account? The academic office|
| records it with a reason and the case  |
| is flagged.                            |
+----------------------------------------+
```

**Fields:** acknowledge, date and time given, make-up lesson record (topic, exercise block as S-LES-02). **Validations:** the date and time must match a real lesson record (the form creates it, BR-022), the date is not in the future, the teacher is the teacher of the case. **Actions:** acknowledge, send report. When the teacher has no working account, `assistant_academic` records it with a mandatory reason and the case is flagged "confirmed without teacher report" (BR-020, FR-FUP-004).

## S-REV-06 Confirm or waive make-up (Thibitisha au samehe fidia)

**Release:** R1 for confirm, R1 for waive (FR-FUP-008 is a Should).  
**Roles:** `chief_academic` RX; `deputy_head` RX; `assistant_academic` RX; `head_teacher` R  
**FR:** FR-FUP-005, FR-FUP-008, FR-FUP-009, BR-020, BR-025, BR-004

```text
+----------------------------------------+
| < Case    Physics II A, 02-03 P2       |
+----------------------------------------+
| Teacher reported: 11-03 16:00, P8      |
| System record found: yes [ok]          |
|   Topic 2.2 Hooke's law                |
|                                        |
| You are: Assistant Academic Master     |
| Rule: you may confirm because the      |
| teacher's own report exists.           |
|                                        |
| [ REJECT REPORT ]  [ CONFIRM MAKE-UP ] |
+----------------------------------------+
| Waive instead (Chief Academic Master)  |
| Reason * [ Public holiday on 10-03  ]  |
| The Deputy Head must acknowledge.      |
| [ REQUEST WAIVER ]                     |
+----------------------------------------+
```

**Fields:** teacher report, matching lesson record, confirmer role and rule, rejection reason, waiver reason. **Validations:** the confirmer is not the teacher concerned (BR-004, BR-020). `assistant_academic` may confirm only when the teacher's own report exists. `chief_academic` may confirm without a teacher report only with a reason (no working account). Reject needs a reason. A waiver needs a reason and `deputy_head` acknowledgement (BR-025). **Actions:** confirm (state Compensated, the original period gets the badge "compensated on <date>", FR-FUP-010), reject (back to Promised), request waiver, acknowledge waiver (`deputy_head`). The second decision sees "Already decided" (BR-029).

## S-REV-07 Head comment and close (Maoni ya Mkuu wa Shule)

**Release:** R1.  
**Roles:** `head_teacher` RX; `deputy_head` R; `chief_academic` R; `assistant_academic` R  
**FR:** FR-FUP-006, FR-FUP-010, BR-026

English:

```text
+----------------------------------------+
| < Cases      Biology III A, 27-02 P5   |
+----------------------------------------+
| Compensated on 09-03 (confirmed by     |
| Mr. Temu, 10-03)                       |
|                                        |
| Head teacher comment *                 |
| [ Noted. Please keep the make-up   ]   |
| [ lessons on the timetable next    ]   |
| [ term.                            ]   |
|                                        |
| Closing makes the case read only.      |
| [ CANCEL ]       [ COMMENT AND CLOSE ] |
+----------------------------------------+
```

Kiswahili:

```text
+-----------------------------------------+
| < Kesi       Baiolojia III A, 27-02 P5  |
+-----------------------------------------+
| Imefidiwa tarehe 09-03 (imethibitishwa  |
| na Mwl. Temu, 10-03)                    |
|                                         |
| Maoni ya Mkuu wa Shule *                |
| [ Nimepokea. Tafadhali weka vipindi ]   |
| [ vya kufidia kwenye ratiba muhula ]    |
| [ ujao.                            ]    |
|                                         |
| Kufunga kunafanya kesi isibadilishwe.   |
| [ GHAIRI ]        [ TOA MAONI NA FUNGA ]|
+-----------------------------------------+
```

**Fields:** comment text (required, 1000 characters at most). **Validations:** the case is Compensated or Waived, the comment is not empty, no medical detail hint shown under the box (BR-012). **Actions:** comment and close. A closed case is read only (BR-026). Closing is the last step, and it does not change the original period status.
