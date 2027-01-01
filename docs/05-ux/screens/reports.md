# Screens: reports

Report rules come from [reports-and-pdf.md](../../03-architecture/reports-and-pdf.md) and ADR-0012. They apply to every layout below:

1. **Approved records only.** Pending and returned records are counted in their own columns and never added to totals (BR-032, FR-RPT-007).
2. **Separate words.** Not entered, Not taught, Pending and Compensated are separate columns or lines, never merged (BR-014).
3. **Header on every page:** school name, report name, date range, filters, page x of y (BR-035, FR-RPT-008). **Footer:** generated at (server time), data cut-off, the words "approved records only", and a watermark with the user and date for any report that lists student names (FR-PRV-004).
4. **Print friendly.** A4, portrait for lists and landscape for wide tables (topic coverage, attendance by day). Status uses text and a symbol as well as colour, because many schools print in black and white.
5. **Figures come from the database**, so the screen, the PDF and the evening report cannot disagree. Reports are online. Only reports already opened are cached, with the time they were generated (offline scope).
6. Example numbers in the layouts are internally consistent so that a reviewer can check them by hand. They are not real data.

## S-RPT-01 Report picker (Chagua ripoti)

**Release:** R1.  
**Roles:** ALLSCHOOL R  
**FR:** FR-RPT-002, FR-RPT-003, FR-RPT-004, FR-RPT-008, FR-RPT-005

The list shows only the reports the role may see (reports catalogue). The example below is the view of `deputy_head`.

English:

```text
+----------------------------------------+
| Reports                                |
+----------------------------------------+
| 1 Report *                             |
|   [ Attendance by stream          v ]  |
| 2 Range *                              |
|   (o) Day  ( ) Week  ( ) Month         |
|   ( ) Term ( ) Year  ( ) Custom        |
|   From [ 09-03-2026 ] To [ 13-03-2026 ]|
| 3 Filters                              |
|   Stream [ Form II A  v ]              |
|   Subject / Teacher (by report)        |
|                                        |
| Data: approved records only            |
|                                        |
| [ PREVIEW ]                            |
+----------------------------------------+
| Recent                                 |
|  Attendance II A, 09-03..13-03  12-03  |
+----------------------------------------+
```

Kiswahili:

```text
+----------------------------------------+
| Ripoti                                 |
+----------------------------------------+
| 1 Ripoti *                             |
|   [ Mahudhurio kwa mkondo         v ]  |
| 2 Kipindi cha muda *                   |
|   (o) Siku  ( ) Wiki  ( ) Mwezi        |
|   ( ) Muhula ( ) Mwaka ( ) Maalum      |
|   Kuanzia [ 09-03-2026 ]               |
|   Hadi    [ 13-03-2026 ]               |
| 3 Vichujio                             |
|   Mkondo [ Kidato II A  v ]            |
|                                        |
| Takwimu: rekodi zilizoidhinishwa tu    |
|                                        |
| [ HAKIKI ]                             |
+----------------------------------------+
```

**Fields:** report type, range (day, week, month, term, year, custom), filters (stream, class, subject, teacher, as the report needs). **Validations:** from is not after to, range within the academic years that exist, custom range at most one academic year, a stream filter only from the streams the role may see, term and year ranges use the calendar of the school. **Actions:** preview ([S-RPT-02](#s-rpt-02-report-preview-pdf-print-and-merge-hakiki-pdf-chapa-unganisha)). A report that is not allowed for the role is not listed. The screen never offers an export the role cannot use.

## S-RPT-02 Report preview, PDF, print and merge (Hakiki, PDF, chapa, unganisha)

**Release:** R1 preview and print, R2 PDF download and merge.  
**Roles:** ALLSCHOOL R  
**FR:** FR-RPT-005, FR-RPT-008, FR-PRV-004, NFR-PER-004, NFR-PER-005

```text
+-----------------------------------------+
| < Reports   Attendance II A             |
+-----------------------------------------+
| 09-03-2026 to 13-03-2026  (5 days)      |
| Generated 13-03 16:41  Cut-off 16:41    |
| Approved only. Pending 1, Returned 0    |
+-----------------------------------------+
| [ preview of the layout, scrolls        |
|   sideways for wide tables ]            |
| Enrolled student-days      210          |
| Present student-days       200          |
| Rate                       95.2 %       |
| ...                                     |
+-----------------------------------------+
| [ PDF ] [ PRINT ] [ + ADD TO MERGE (2) ]|
+-----------------------------------------+
| Merge list: Attendance II A,            |
| Teaching Juma K.        [ MERGE PDF ]   |
+-----------------------------------------+
```

**Fields:** the chosen layout with its header and footer (rules above), merge list. **Validations:** preview of more than 1,500 rows asks to narrow the range on phones of 2 GB RAM (performance budget in reports-and-pdf.md section 8). A merge holds at most 20 documents and 10 MB in total (ADR-0012, to be confirmed in the R2 spike). **Actions:** download PDF (client side, the library and font load only now, 400 KB at most, cached), print (browser print stylesheet), add to merge, merge. Exports that list student names carry the watermark and are written to the audit log as an export event (FR-PRV-004, FR-AUD-001). Offline: only a report already opened is available, with the banner "Generated 13-03 at 16:41".

## S-RPT-03 Layout: evening report (Ripoti ya jioni)

**Release:** R1.  
**Roles:** `deputy_head` R; `chief_academic` R; `assistant_academic` R; `subject_teacher` R; `head_teacher` R; `school_admin` R  
**FR:** FR-RPT-001, FR-FUP-007, FR-LES-006, FR-NTF-001, BR-013, BR-014

Sent at a school-set time, default 16:30 (OQ-008). Teachers see only their own lines. The Head receives only counts of approved-record gaps.

```text
SmartSchool | Nundu Secondary | Evening report | Fri 13-03-2026 16:30 | Page 1 of 1
--------------------------------------------------------------------------------------
Summary   Not entered 3 | Draft 2 | Returned 1 | Long pending 1 | Not taught open 2 | Overdue 2
--------------------------------------------------------------------------------------
NOT ENTERED (Haijajazwa)          Period  Class    Subject   Teacher
                                  P3      II A     Physics   Juma Kileo
                                  P4      I B      Maths     Neema Lyimo
                                  P5      III A    Civics    Asha Mwita
DRAFT NOT SUBMITTED (Rasimu)      P2      IV B     Physics   Juma Kileo
                                  P6      II B     Biology   Peter Swai
RETURNED (Imerudishwa)            P6      I B      Physics   Juma Kileo   since 12-03
LONG PENDING (Inasubiri)          P1      II A     Physics   Juma Kileo   2 school days
NOT TAUGHT, OPEN (Haikufundishwa) 10-03 P3 II A Physics  Juma Kileo   Step: Explanation received
                                  06-03 P1 IV B Maths    Neema Lyimo  Step: Recorded
OVERDUE PROMISES (Imechelewa) (!) 04-03 P4 I B Civics    Asha Mwita   promised 12-03 16:00
                                  27-02 P2 II A Biology  Peter Swai   promised 09-03 16:00
--------------------------------------------------------------------------------------
Generated 13-03-2026 16:30 | Cut-off 16:30 | Approved records only | Watermark: user, date
```

**Fields:** six groups in the order shown, each with period, class, subject, teacher and age or step. **Validations:** none. Streams with no attendance record are listed in a seventh group "Attendance not entered" for `deputy_head` only. **Actions:** open the item (tap a line), print, PDF. A Not entered line is a gap, not a fact about the teacher, and the wording says "Not entered".

## S-RPT-04 Layout: attendance by stream, class or school (Mahudhurio)

**Release:** R1.  
**Roles:** `senior_discipline` R; `assistant_discipline` R; `deputy_head` R; `head_teacher` R; `class_teacher` R; `chief_academic` R; `assistant_academic` R; `duty_teacher` R; `school_admin` R  
**FR:** FR-ATT-005, FR-RPT-002, FR-RPT-007, FR-ATT-013, BR-033

Landscape for a range. Form II A, Mon 09-03 to Fri 13-03, stream report:

```text
SmartSchool | Nundu Secondary | Attendance, Form II A | 09-03-2026 to 13-03-2026 | Page 1 of 1
------------------------------------------------------------------------------------------------
School days used: 5     Enrolled: 42 (F 24, M 18)     Pending: 0     Returned: 0     Not entered: 0
------------------------------------------------------------------------------------------------
Date      Status      Enrolled   Present          Truant    Permitted   Sick     Rate
                      F   M  T   F    M    T      F  M  T  F  M  T     F M  T
Mon 09-03 Approved   24  18  42  23   17   40     1  0  1  0  1  1     0 0  0   95.2 %
Tue 10-03 Approved   24  18  42  23   18   41     0  0  0  1  0  1     0 0  0   97.6 %
Wed 11-03 Approved   24  18  42  22   17   39     1  0  1  0  1  1     1 0  1   92.9 %
Thu 12-03 Approved   24  18  42  23   17   40     0  1  1  1  0  1     0 0  0   95.2 %
Fri 13-03 Approved   24  18  42  22   17   39     1  0  1  0  1  1     1 0  1   92.9 %
------------------------------------------------------------------------------------------------
Student-days  Enrolled 210 (F 120, M 90)   Present 199 (F 113, M 86)   Absent 11
Average attendance rate  94.8 %   Girls 94.2 %   Boys 95.6 %   (present student-days / enrolled student-days)
------------------------------------------------------------------------------------------------
Generated 13-03-2026 16:41 | Cut-off 16:41 | Approved records only | Watermark: user, date
```

Class and school reports use the same columns with one row per stream and a total row. A stream with no record for a day shows "Not entered" in the Status column and empty figures, never zeros (FR-ATT-013). Multi-day rates use student-days and state the school days used (BR-033). The per-day rows check: 23+17 = 40, 1+0+1 = 2 absent, 40+2 = 42.

**Fields:** day rows or stream rows, figures by sex and status, totals, rate. **Actions:** change range, print, PDF. The class teacher sees only their stream. The absentee names are not part of this layout, they are in S-RPT-05.

## S-RPT-05 Layout: absent students (Wanafunzi wasiohudhuria)

**Release:** R1.  
**Roles:** `senior_discipline` R; `assistant_discipline` R; `deputy_head` R; `head_teacher` R; `class_teacher` R  
**FR:** FR-ATT-006, FR-ATT-007, FR-PRV-004, FR-PRV-002, BR-012

Names appear only for the roles above. The Head sees approved records only. Watermark on every page.

```text
SmartSchool | Nundu Secondary | Absent students | 09-03-2026 to 13-03-2026 | Page 1 of 1
-----------------------------------------------------------------------------------------
Stream: Form II A     Approved days: 5     Watermark: Mr. Kimaro, 13-03-2026
-----------------------------------------------------------------------------------------
Student           Adm no     Sex  Days absent  Truant  Permitted  Sick   Last follow-up
Amina Hassan      2026/001   F    2            0       2          0      -
Chausiku Omar     2026/003   F    3            3       0          0      Contacted 12-03
Daudi Mushi       2026/004   M    3            0       3          0      -
Eliza Komba       2026/005   F    2            0       0          2      -
Fadhili Said      2026/021   M    1            1       0          0      Will return 16-03
-----------------------------------------------------------------------------------------
Students listed 5 | Absent student-days 11 (truant 4, permitted 5, sick 2) | Sick and permitted are categories only
Generated 13-03-2026 16:41 | Cut-off 16:41 | Approved records only
```

**Fields:** student, admission number, sex, days absent and by category, last follow-up outcome category. **Validations:** none. **Actions:** export (logged, watermarked), open a student's follow-up (S-ATT-04). No reason text and no health detail are printed.

## S-RPT-06 Layout: teaching per teacher (Ufundishaji kwa mwalimu)

**Release:** R1.  
**Roles:** `chief_academic` R; `assistant_academic` R; `deputy_head` R; `head_teacher` R; `subject_teacher` R; `school_admin` R  
**FR:** FR-RPT-003, FR-LES-006, FR-FUP-010, BR-014, BR-032

A teacher sees only their own page. The Head sees approved figures and counts of the rest.

```text
SmartSchool | Nundu Secondary | Teaching per teacher | 09-03-2026 to 13-03-2026 | Page 1 of 1
---------------------------------------------------------------------------------------------
Teacher: Juma Kileo                     Timetabled periods in range: 24
---------------------------------------------------------------------------------------------
Taught on schedule (Imefundishwa)        19     79.2 %
Not taught (Haikufundishwa)               2      8.3 %   of which compensated 1
Pending review (Inasubiri)                1      4.2 %   not in totals of taught
Not entered (Haijajazwa)                  2      8.3 %
Delivered including make-up              20     83.3 %   (19 taught + 1 compensated make-up)
---------------------------------------------------------------------------------------------
Class     Subject   Timetabled  Taught  Not taught  Pending  Not entered
II A      Physics   10          8       1           1        0
IV B      Physics   8           7       0           0        1
III A     Physics   6           4       1           0        1
---------------------------------------------------------------------------------------------
Check: 19 + 2 + 1 + 2 = 24
Generated 13-03-2026 16:41 | Cut-off 16:41 | Approved records only, Pending and Not entered shown apart
```

**Fields:** the five measures and a class-by-subject breakdown. The two measures "taught on schedule" and "delivered including make-up" are shown side by side (state-machines section 6, rule 2). **Actions:** open a teacher, print, PDF.

## S-RPT-07 Layout: missed lessons (Vipindi vilivyokosekana)

**Release:** R1.  
**Roles:** `chief_academic` R; `assistant_academic` R; `deputy_head` R; `head_teacher` R; `subject_teacher` R; `school_admin` R  
**FR:** FR-RPT-003, FR-FUP-001, FR-FUP-010, FR-FUP-006, BR-023

Landscape. A compensated lesson stays in history as not taught on its day and shows "Compensated" (source digest item 6, BR-023).

```text
SmartSchool | Nundu Secondary | Missed lessons | 23-02-2026 to 13-03-2026 | Page 1 of 1
------------------------------------------------------------------------------------------------------
Date   Time   Class  Subject  Teacher      Reason         Explanation  Promised      Status         Head comment
27-02  P5     III A  Biology  Peter Swai   Teacher absent Letter       09-03 16:00   Compensated 09-03  "Noted."
04-03  P4     I B    Civics   Asha Mwita   Event          Verbal       12-03 16:00   OVERDUE (!)    -
06-03  P1     IV B   Maths    Neema Lyimo  Teacher late   -            -             Recorded       -
10-03  P3     II A   Physics  Juma Kileo   Teacher absent Letter       18-03 16:00   Promised       -
------------------------------------------------------------------------------------------------------
Total 4 | Recorded 1 | Promised 1 | Overdue 1 | Compensated 1 | Waived 0 | Closed 0
Reviewer comment column shows the approver's return or approval note where one exists.
Generated 13-03-2026 16:41 | Cut-off 16:41 | Approved records only
```

**Fields:** the source columns (teacher, subject, class, date, time, reason, approver comment, explanation, promise, compensation, Head comment) and the derived status. **Actions:** filter by status or teacher, print, PDF.

## S-RPT-08 Layout: lesson plans and schemes of work compliance (Andalio na maazimio)

**Release:** R1.  
**Roles:** `chief_academic` R; `assistant_academic` R; `deputy_head` R; `head_teacher` R; `school_admin` R  
**FR:** FR-RPT-003, FR-DOC-005, FR-DOC-003, FR-LES-004, BR-015

```text
SmartSchool | Nundu Secondary | Plans and schemes | Term 1 2026 | Page 1 of 1
-------------------------------------------------------------------------------------
Subject    Class   Teacher       Scheme of work        Plans approved  Lessons taught  Without plan
Physics    II A    Juma Kileo    Approved 12-01        9               12              3
Physics    IV B    Juma Kileo    Paper only (!)        7               8               1
Civics     III A   Asha Mwita    Returned 20-02        4               6               2
Geography  II A    Rehema Ally   None (!)              0               5               5
-------------------------------------------------------------------------------------
Lessons taught without an approved plan: 11 of 31      Subjects without scheme: 1
"Paper only" means the office holds a paper copy and a flag, no file (FR-DOC-003).
Generated 13-03-2026 16:41 | Cut-off 16:41 | Approved records only
```

**Fields:** scheme status (Approved with date, Paper only, Returned, None), approved plans, lessons taught, taught without plan. **Check:** 3+1+2+5 = 11 and 12+8+6+5 = 31. **Actions:** filter by subject, print, PDF.

## S-RPT-09 Layout: exercises (Mazoezi)

**Release:** R1.  
**Roles:** `chief_academic` R; `assistant_academic` R; `deputy_head` R; `head_teacher` R; `subject_teacher` R; `school_admin` R  
**FR:** FR-RPT-003, FR-LES-003, BR-015

```text
SmartSchool | Nundu Secondary | Exercises | 09-03-2026 to 13-03-2026 | Page 1 of 1
-----------------------------------------------------------------------------------
Teacher        Class  Subject  Taught  Exercise given  Marked  Feedback given
Juma Kileo     II A   Physics  8       8               7       5
Juma Kileo     IV B   Physics  7       6               6       6
Neema Lyimo    I B    Maths    9       9               9       8
-----------------------------------------------------------------------------------
Total                         24      23 (95.8 %)     22 (91.7 %)   19 (79.2 %)
Rates are of taught lessons. Compliance indicators, not blocks.
Generated 13-03-2026 16:41 | Cut-off 16:41 | Approved records only
```

**Fields:** taught lessons and the three exercise measures per teacher, class and subject. **Check:** 8+7+9 = 24, 8+6+9 = 23, 7+6+9 = 22, 5+6+8 = 19. **Actions:** filter, print, PDF.

## S-RPT-10 Layout: topic coverage (Mada zilizofundishwa)

**Release:** R1.  
**Roles:** `chief_academic` R; `assistant_academic` R; `deputy_head` R; `head_teacher` R; `subject_teacher` R; `school_admin` R  
**FR:** FR-LES-012, FR-RPT-003, FR-ORG-004, BR-034

Landscape. Kept as a table of subject, form, topic, subtopic, status, date and teacher, as the source layout and the school's habit (reports-and-pdf.md section 6). Coverage percent equals subtopics with at least one approved taught record divided by subtopics (BR-034).

```text
SmartSchool | Nundu Secondary | Topic coverage | Physics, Form II A | Term 1 2026 | Page 1 of 1
--------------------------------------------------------------------------------------------------
Subject  Form  Topic         Subtopic             Status              Date     Teacher
Physics  II    1 Measurement 1.1 Length and area  Taught              19-01    Juma Kileo
Physics  II    1 Measurement 1.2 Mass and weight  Taught              26-01    Juma Kileo
Physics  II    2 Forces      2.1 Types of forces  Taught              09-02    Juma Kileo
Physics  II    2 Forces      2.2 Hooke's law      Taught              12-03    Juma Kileo
Physics  II    3 Energy      3.1 Work and power   Pending review      13-03    Juma Kileo
Physics  II    3 Energy      3.2 Energy sources   Not yet taught      -        -
Physics  II    4 Heat        4.1 Temperature      Not yet taught      -        -
--------------------------------------------------------------------------------------------------
Topic 1 Measurement   2 of 2 subtopics   100 %
Topic 2 Forces        2 of 2 subtopics   100 %
Topic 3 Energy        0 of 2 subtopics     0 %   (1 pending review, not counted)
Topic 4 Heat          0 of 1 subtopics     0 %
Subject total         4 of 7 subtopics    57.1 %   (example list, a real syllabus is longer)
Generated 13-03-2026 16:41 | Cut-off 16:41 | Approved records only, Pending shown apart
```

**Fields:** subject, form, topic, subtopic, status (Taught, Pending review, Not yet taught), date of the first approved taught record, teacher, percent per topic and per subject, stream filter. **Validations:** the range is a term by default. A subtopic counts once however many times it was taught. **Actions:** filter by subject, stream, range, print, PDF. A bar chart for the percent on screen has a table alternative (accessibility).

## S-RPT-11 Layout: staff attendance (Mahudhurio ya walimu)

**Release:** R1.  
**Roles:** `senior_discipline` R; `assistant_discipline` R; `deputy_head` R; `head_teacher` R; `chief_academic` R; `assistant_academic` R; `school_admin` R; `subject_teacher` R  
**FR:** FR-STF-001, FR-STF-004, FR-RPT-004

```text
SmartSchool | Nundu Secondary | Staff attendance | 09-03-2026 to 13-03-2026 | Page 1 of 1
---------------------------------------------------------------------------------------------
Staff member    Present  Late  Absent: Sick  Permitted  Official duty  Unexcused   Days
Juma Kileo      5        0     0             0          0              0           5
Neema Lyimo     4        0     0             1          0              0           5
Peter Swai      4        1     0             0          0              0           5
Rehema Ally     3        0     1             0          1              0           5
---------------------------------------------------------------------------------------------
Population: all active staff memberships (31). Approved days: 5. Pending: 0.
Generated 13-03-2026 16:41 | Cut-off 16:41 | Approved records only
```

**Fields:** per staff member counts of present, late and absent by reason category. A teacher sees only their own row. **Check:** each row sums to the days (5+0+0+0+0+0, 4+0+0+1, 4+1, 3+0+1+0+1). **Actions:** filter, print, PDF.

## S-RPT-12 Layout: school conduct (Ripoti ya nidhamu ya shule)

**Release:** R1.  
**Roles:** `head_teacher` R; `deputy_head` R; `school_admin` R; `chief_academic` R; `assistant_academic` R; `senior_discipline` R; `assistant_discipline` R; `duty_teacher` R  
**FR:** FR-ANN-002, FR-RPT-004

```text
SmartSchool | Nundu Secondary | School conduct | 09-03-2026 to 13-03-2026 | Page 1 of 1
-----------------------------------------------------------------------------------------
Date      On duty        Categories                    Summary
Mon 09-03 Peter Swai     General                       Assembly held, no incidents
Tue 10-03 Peter Swai     Punctuality                   Late arrivals after 07:30 bell
Wed 11-03 Peter Swai     Facilities                    Water supply cut 09:00 to 11:00
Thu 12-03 Rehema Ally    Discipline, Safety            Fence repaired after report
Fri 13-03 Peter Swai     Discipline, Punctuality       Six students late, spoken to
-----------------------------------------------------------------------------------------
Reports filed 5 of 5 school days. Categories count: Discipline 2, Punctuality 2, General 1,
Facilities 1, Safety 1.
Generated 13-03-2026 16:41 | Cut-off 16:41
```

**Fields:** date, duty teacher, categories, summary, count of filed reports against school days (a missing report shows "Not filed"). **Actions:** filter, print, PDF.

## S-RPT-13 Layout: summary (Muhtasari wa shule)

**Release:** R1.  
**Roles:** `head_teacher` R; `deputy_head` R; `school_admin` R  
**FR:** FR-RPT-004, FR-RPT-007, FR-RPT-008

```text
SmartSchool | Nundu Secondary | Summary | Term 1 2026 to 13-03-2026 | Page 1 of 1
---------------------------------------------------------------------------------------
Attendance (approved)     Average rate 94.6 %   Girls 94.8 %   Boys 94.3 %   School days 38
Teaching (approved)       Taught on schedule 88.1 %   Delivered including make-up 90.0 %
Compliance                Plans approved 82 %   Exercises given 95.8 %   Marked 91.7 %
Missed lessons            Open 9   Overdue 2   Compensated 5   Closed 12
Staff attendance          Present 96 %   Late 2 %   Absent 2 %
Not included              Pending 3   Returned 1   Not entered 1   (shown apart, BR-032)
---------------------------------------------------------------------------------------
Generated 13-03-2026 16:41 | Cut-off 16:41 | Approved records only
```

**Fields:** one line per area, each linked to its detailed layout. **Actions:** open detail, print, PDF. The selection of figures is fixed in R1 and is not a dashboard builder.

## S-RPT-14 Layout: textbook ratio (Uwiano wa vitabu)

**Release:** R3.  
**Roles:** `storekeeper` R; `head_teacher` R; `deputy_head` R; `school_admin` R; `chief_academic` R; `assistant_academic` R  
**FR:** FR-BOK-002, FR-RPT-002

```text
SmartSchool | Nundu Secondary | Textbook ratio | as at 13-03-2026 | Target 1 book per 1 student
-------------------------------------------------------------------------------------------
Subject      Form  Students  Usable books  Required  Shortfall  Ratio (students per book)
Physics      II    42        24            42        18         1.75
Mathematics  I     44        32            44        12         1.38
Chemistry    III   38        29            38        9          1.31
Biology      II    42        42            42        0          1.00
-------------------------------------------------------------------------------------------
Required = ceil(students / target). Shortfall = max(0, required - usable). Usable = quantity - damaged or lost.
Generated 13-03-2026 16:41
```

**Fields:** subject, form, students enrolled (derived), usable books, required, shortfall (BR-036), ratio. Example check: 42 - 24 = 18. With a target of 1:4 the Physics II requirement would be ceil(42 / 4) = 11 and the shortfall 0. **Actions:** change target (S-SET-05), print, PDF.
