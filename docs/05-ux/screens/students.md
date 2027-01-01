# Screens: students, guardians, history and derived measures

These screens belong to the student register of [ADR-0018](../../decisions/0018-student-as-central-entity.md). They replace the short roll and import entries S-ADM-14 and S-ADM-15 in [admin.md](admin.md) (those IDs stay as pointers). The data comes from the tables and views in [schema.draft.sql](../../04-data/schema.draft.sql), the numbers from [derived-student-measures.md](../../04-data/derived-student-measures.md), the status names and transitions from [state-machines.md section 7](../../02-requirements/state-machines.md#7-student-status), and who sees what from [roles-and-permissions.md section 7](../../02-requirements/roles-and-permissions.md#7-student-data-by-role-and-field). If a screen and those documents differ, the documents are the baseline.

Design decisions:

- **A child is a person, not a row of counts.** Names are shown only to the roles that may read them. Every screen in this file shows only what the role may read, and hides (does not grey out) the parts it may not read, for example the Guardians tab for a subject teacher.
- **A flag is a prompt, not a finding.** The at-risk list and the derived card carry the line "A prompt for staff, not a finding about the child" (Kiswahili: "Kidokezo kwa walimu, si hukumu kuhusu mtoto") and every flag can be dismissed with a reason (FR-STU-011, FR-STU-012, BR-046).
- **Status is never typed.** The status changes only by recording an event (S-STU-04, BR-040). No screen has a status dropdown.
- **Guardian contact is minimal.** A name, one phone number, a relationship, and the reference of the paper consent or notice form. Nothing else is asked (FR-STU-006, NFR-PRI-002).
- **No illness, no punctuality.** Reasons of events are free text with a warning against medical detail (BR-012). Lateness of students is not recorded and not shown (BR-047).
- **From the marks you can see.** A class teacher's derived figures come from the marks of the own stream. The screens say so (derived-student-measures.md section 5).
- Labels: Kiswahili and English side by side. Status labels come from [i18n-and-copy.md section 4.3](../i18n-and-copy.md#43-student-statuses-events-guardians-and-flags). Sex shows F or M in English and K or M in Kiswahili (BR-016).

Example data are invented. Today is 13-03-2026. The examples use Form II A, 42 students.

## S-STU-01 Student list (Orodha ya wanafunzi)

**Release:** R1.  
**Roles:** `school_admin` R (and the add and import buttons); `head_teacher` R; `deputy_head` R; `chief_academic` R; `assistant_academic` R; `senior_discipline` R; `assistant_discipline` R; `class_teacher` R (own stream); `subject_teacher` R (streams where they teach). `duty_teacher` and `storekeeper` have no menu entry.  
**FR:** FR-STU-001, FR-STU-002, FR-STU-005, FR-STU-014, BR-016, BR-017

English:

```text
+----------------------------------------+
| Students                   [+ Add]     |
| Search [name or adm no   ] [Import]    |
| Class [Form II A v]  Status [Active v] |
+----------------------------------------+
| 42 students   F 24   M 18              |
| 2026/001 Amina Hassan        F  Active |
| 2026/002 Baraka Joseph       M  Active |
| 2026/003 Chausiku Omar       F  Active |
| 2026/017 Zuhura Salum   F  Transferred |
|    (shown when Status = All)           |
+----------------------------------------+
| Tap a name to open the profile.        |
+----------------------------------------+
```

Kiswahili:

```text
+----------------------------------------+
| Wanafunzi                [+ Ongeza]    |
| Tafuta [jina au namba  ]   [Leta]      |
| Darasa [Kidato II A v] Hali [Zote v]   |
+----------------------------------------+
| Wanafunzi 42   K 24   M 18             |
| 2026/001 Amina Hassan     K  Anasoma   |
| 2026/002 Baraka Joseph    M  Anasoma   |
| 2026/003 Chausiku Omar    K  Anasoma   |
| 2026/017 Zuhura Salum    K  Amehamia   |
|    (huonekana Hali = Zote)             |
+----------------------------------------+
| Gusa jina kufungua wasifu.             |
+----------------------------------------+
```

The two buttons show for `school_admin` only. The guardian phone, the date of birth and the status reason are never in the list.

**Fields**

| Field | Type | Notes |
|-------|------|-------|
| Search | text | Matches name parts and admission number in the school. At least 2 characters |
| Class | dropdown | The streams the role may read. A class teacher has only the own stream and a subject teacher only the streams where they teach. Leadership and discipline roles see all streams and "All" |
| Status | dropdown | Active (default), Transferred, Withdrawn, Graduated, Deceased, All. A student with no enrolment today is still found under their status |
| Row | read-only | Admission number, full name, sex, status (label from the state machine) |

**Validations:** none on input. The list is limited to the rows the database returns for the role (BR-001, FR-STU-005), so a typed admission number of another school finds nothing.

**Actions:** search, filter, open the profile (S-STU-02), add a student (S-STU-03), import (S-STU-05). The list pages in blocks of 50 so that a school of 1,500 opens in 2 seconds (NFR-PER-006).

**Empty state:** "No students yet. Add one or import a file." (Kiswahili: "Hakuna wanafunzi bado. Ongeza au leta faili.") for `school_admin`, and "No students in this class." for others.

## S-STU-02 Student profile and timeline (Wasifu wa mwanafunzi)

**Release:** R1.  
**Roles:** as S-STU-01 for the student header and enrolments. Each tab has its own roles (below).  
**FR:** FR-STU-001, FR-STU-002, FR-STU-005, FR-STU-006, FR-STU-007, FR-STU-008, BR-040, BR-048

Tabs and who sees them:

| Tab | English | Kiswahili | Roles that see it |
|-----|---------|-----------|-------------------|
| Details | Details | Taarifa | Every role that opens the profile |
| Guardians | Guardians | Walezi | `school_admin`, `head_teacher`, `deputy_head`, `senior_discipline`, `assistant_discipline`, and `class_teacher` for a student on the roll today of the own stream (FR-STU-007) |
| Timeline | Timeline | Historia | Enrolments: every role that opens the profile. Status events: `school_admin`, `head_teacher`, `deputy_head`, and `class_teacher` of the current stream (FR-STU-008) |
| Attendance | Attendance | Mahudhurio | `head_teacher`, `deputy_head`, `senior_discipline`, `assistant_discipline`, `class_teacher` (own stream) (S-STU-07) |
| Summary | Summary | Muhtasari | Same as Attendance (S-STU-09) |

English, Timeline tab, read by `class_teacher` (the Guardians tab shows because the student is on the own roll):

```text
+----------------------------------------+
| < Students        Baraka Joseph        |
| Adm 2026/002   M   Form II A           |
| Status: ACTIVE                         |
| [Details][Guardians][TIMELINE]         |
| [Attendance][Summary]                  |
+----------------------------------------+
| 13-03-2026  (today)                    |
| 05-01-2026  Enrolled Form II A         |
|             reason: promotion          |
| 05-12-2025  Promoted                   |
|             to Form II                 |
| 05-01-2025  Enrolled Form I A          |
|             reason: admission          |
| 05-01-2025  Admission                  |
+----------------------------------------+
| Events are history, not edited.        |
+----------------------------------------+
```

Kiswahili, same tab:

```text
+----------------------------------------+
| < Wanafunzi      Baraka Joseph         |
| Usajili 2026/002  M  Kidato II A       |
| Hali: ANASOMA                          |
| [Taarifa][Walezi][HISTORIA]            |
| [Mahudhurio][Muhtasari]                |
+----------------------------------------+
| 13-03-2026  (leo)                      |
| 05-01-2026  Ameandikishwa Kidato II A  |
|             sababu: kupandishwa        |
| 05-12-2025  Amepandishwa darasa        |
|             kwenda Kidato II           |
| 05-01-2025  Ameandikishwa Kidato I A   |
|             sababu: kuandikishwa       |
| 05-01-2025  Kuandikishwa               |
+----------------------------------------+
| Matukio ni historia. Hayahaririwi.     |
+----------------------------------------+
```

English, Details tab and Guardians tab for `school_admin` (edit opens S-STU-03):

```text
+--------------------------------------------------------------+
| Baraka Joseph                     [Edit]                     |
| Adm no      2026/002                                         |
| Name        Baraka  (none)  Joseph                           |
| Sex         M                                                |
| Born        (not entered)                                    |
| Class       Form II A (Kidato II A)                          |
| Term        Term 1, 2026                                     |
+--------------------------------------------------------------+
| Guardians                                                    |
| Rehema Joseph   mother   PRIMARY                             |
|   +255 712 000 111   Consent form C-118                      |
|   given 08-01-2025                                           |
| Salim Joseph     father                                      |
|   +255 713 000 222   Consent form none                       |
+--------------------------------------------------------------+
| [ Record an event ]                                          |
+--------------------------------------------------------------+
```

**Fields:** the header (admission number, full name, sex, stream, status), the tab content above. The term and the form come from the view `student_enrolment_terms`, they are not typed (BR-048). The date of birth shows only if one was entered.

**Validations:** none on read. The phone number is shown in the international form and is a link to call only on a phone.

**Actions:** switch tab, edit (`school_admin`, S-STU-03), record an event (`school_admin`, S-STU-04), open attendance history (S-STU-07) and the derived card (S-STU-09). A student with `pseudonymised_at` shows "Student <code>" and no Guardians tab content, and the message "Details removed after the retention period" (Kiswahili: "Taarifa zimeondolewa baada ya muda wa kuhifadhi").

## S-STU-03 Add or edit student and guardians (Ongeza au hariri mwanafunzi)

**Release:** R1.  
**Roles:** `school_admin` CRU. No other role has the screen.  
**FR:** FR-STU-001, FR-STU-002, FR-STU-004, FR-STU-006, FR-STU-014, BR-016, BR-017, BR-037, BR-042

English, new student (step 1 of 2):

```text
+----------------------------------------+
| Add student              Step 1 of 2   |
+----------------------------------------+
| Admission no * [2026/043        ]      |
| First name *   [Neema           ]      |
| Middle name    [Hassan          ]      |
| Last name *    [Mtui            ]      |
| Sex * (o) F ( ) M                      |
| Date of birth  [optional       ]       |
+----------------------------------------+
| How did the student join? *            |
| (o) New admission   ( ) Transfer in    |
| From school (transfer in) [          ] |
| Start date * [13-03-2026]              |
| Class * [Form II A v]                  |
+----------------------------------------+
| (!) Same name and birth date exist in  |
|     Form II B. [Open that student]     |
|     [ ] This is another child          |
+----------------------------------------+
| [ CANCEL ]           [ NEXT ]          |
+----------------------------------------+
```

Kiswahili, step 2 (guardian):

```text
+----------------------------------------+
| Ongeza mwanafunzi     Hatua 2 ya 2     |
+----------------------------------------+
| Mlezi wa kwanza (mkuu)                 |
| Jina kamili * [Rehema Joseph      ]    |
| Simu *  [+255 712 000 111         ]    |
| Uhusiano * [Mama v]                    |
| Fomu ya ridhaa, namba [C-118      ]    |
| Tarehe ya ridhaa      [08-01-2025 ]    |
+----------------------------------------+
| (!) Andika jina na simu tu. Hakuna     |
|     taarifa za afya.                   |
| [+ Mlezi mwingine]                     |
+----------------------------------------+
| [ RUDI ]                 [ HIFADHI ]   |
+----------------------------------------+
```

**Fields**

| Field | Type | Notes |
|-------|------|-------|
| Admission number | text, 1 to 64 characters | Unique in the school (FR-STU-014) |
| First name, last name | text, 1 to 60 characters | Required |
| Middle name | text, 1 to 60 characters | Optional. The full name is built from the three parts and is not a field |
| Sex | M or F | BR-016 |
| Date of birth | date | Optional and empty by default. The hint says "Leave empty unless the school needs it. Every teacher of the class can read it" |
| How joined | radio | New admission (event `admission`) or Transfer in (event `transfer_in`). The other school is free text, 2 to 120 characters, no link to another school (ADR-0010 point 7) |
| Start date | date | Not in the future. Becomes the date of the first event and the start of the enrolment |
| Class | dropdown | The stream for the current academic year. Creates the first enrolment with reason `admission` or `transfer_in` |
| Guardian name | text, 2 to 120 characters | Required for a guardian row |
| Guardian phone | text | E.164, `+` then 8 to 15 digits, no spaces stored (BR-037). Optional in the database, asked for on screen |
| Relationship | dropdown | mother, father, grandparent, sibling, aunt or uncle, guardian, other |
| Primary | tick | One per student. Setting a new primary ends the tick on the old one |
| Consent form number and date | text and date | Both or neither (BR-042). The number of the paper form, not a scan |

**Validations:** admission number unique in the school. A same name and birth date in the same school gives a warning that `school_admin` can override with the tick "This is another child". Phone format. Start date not in the future. Saving step 1 and step 2 is one action: the student, the first event, the first enrolment and the guardians are saved together, so a student never exists without history (BR-040).

**Actions:** next, back, save, cancel. Editing an existing student changes name parts, sex and date of birth, and guardian rows. Ending a guardian link asks for the date (`ended_on`). A guardian row is not deleted while the student is on the roll.

**Errors:** "Admission number already used by Amina Hassan (Form II A)" (Kiswahili: "Namba ya usajili imetumika na Amina Hassan (Kidato II A)"). The message names the student because `school_admin` may read every student of the school.

## S-STU-04 Record a status event and enrolment (Rekodi tukio la mwanafunzi)

**Release:** R1. Bulk promotion of a whole year stays in S-ADM-16 (R2, FR-ORG-008).  
**Roles:** `school_admin` C. No other role has the screen. The class teacher of the current stream reads the recorded events in the Timeline tab of S-STU-02.  
**FR:** FR-STU-004, FR-STU-008, BR-040, BR-041, BR-012

English, for an active student:

```text
+----------------------------------------+
| Record an event          Baraka Joseph |
| Status now: ACTIVE                     |
+----------------------------------------+
| Event * [Transfer out v]               |
|   Promoted / Repeated / Transfer out / |
|   Discontinued / Graduated / Deceased  |
| Effective on * [13-03-2026]            |
|   (not in the future, not before the   |
|    last event of 05-12-2025)           |
| Other school  [Bahari Secondary   ]    |
| Reason        [moved with family  ]    |
|   (!) No illness detail. Reason is     |
|       required for Discontinued.       |
+----------------------------------------+
| What will happen                       |
|  Status: Active -> Transferred         |
|  Enrolment Form II A ends 13-03-2026   |
|  Guardians stay. They stop being       |
|  readable by the class teacher.        |
+----------------------------------------+
| [ CANCEL ]               [ RECORD ]    |
+----------------------------------------+
```

Kiswahili, promotion with the new class:

```text
+----------------------------------------+
| Rekodi tukio            Baraka Joseph  |
| Hali sasa: ANASOMA                     |
+----------------------------------------+
| Tukio * [Amepandishwa darasa v]        |
| Tarehe ya kuanza * [05-12-2025]        |
| Mwaka mpya wa masomo [2027 v]          |
| Darasa jipya * [Kidato III A v]        |
| Sababu  [                     ]        |
+----------------------------------------+
| Kitakachotokea                         |
|  Hali: Anasoma (haibadiliki)           |
|  Tukio la kupandishwa linaandikwa      |
|  Uandikishaji mpya: Kidato III A,      |
|  sababu: kupandishwa                   |
+----------------------------------------+
| [ GHAIRI ]                [ REKODI ]   |
+----------------------------------------+
```

**Fields**

| Field | Type | Notes |
|-------|------|-------|
| Event | dropdown | Only the kinds that are legal from the current status (state-machines.md section 7): Active offers Promoted, Repeated, Transfer out, Discontinued, Graduated, Deceased. Transferred and Withdrawn offer Readmitted and Deceased. Graduated offers Deceased. Deceased offers nothing |
| Effective on | date | Not after today and not before the previous event (BR-041). For a leaving event also not before the start of the open enrolment |
| Other school | text, 2 to 120 characters | Only for Transfer in and Transfer out |
| Reason | text, 3 to 300 characters | Required for Discontinued. Warns when the text looks like a diagnosis (BR-012, advisory) |
| Next class | dropdown | For Promoted and Repeated (reason `promotion` or `repeat`) and Readmitted (reason `readmission`). The screen writes the new enrolment after the event |
| What will happen | read-only | Computed on screen from the rules, so the person sees the effect before recording |

**Validations:** the server repeats every rule and answers with a plain message for each code: `illegal_transition` ("This change is not possible from the current status"), `future_event`, `event_out_of_order`, `reason_required`, `event_before_enrolment_start`.

**Actions:** record, cancel. A recorded event cannot be edited or deleted. A mistaken transfer out or discontinuation is undone with Readmitted and a reason. For Promoted, Repeated and Readmitted the event and the new enrolment are two writes. If the second fails the screen shows "Event saved. The student has no class yet. Add the class." with a retry button, so the roll is never silently empty.

## S-STU-05 Import students from a file (Leta wanafunzi kwa faili)

**Release:** R1.  
**Roles:** `school_admin` C.  
**FR:** FR-STU-003, FR-STU-006, FR-STU-014, NFR-PER-007, BR-037, OQ-007

The file is read in the browser. Only rows that pass the checks are sent, and the file itself is not stored on the server (data minimisation). CSV and spreadsheet (xlsx) files are accepted, with at most 2,000 rows.

English, step 3 of 4 (preview):

```text
+----------------------------------------+
| Import students          Step 3 of 4   |
| File: form2a-2026.csv  42 rows         |
| Class [Form II A v] Start [05-01-26]   |
+----------------------------------------+
| New 36 Dupl.3 Possible 1 Errors 2      |
+----------------------------------------+
| Line Adm no   Name            Result   |
| 2    2026/001 Amina Hassan    New      |
| 8    2026/007 Joseph Mushi  Duplicate  |
|      in Form I B. (o) Skip ( ) Stop    |
| 15   2026/015 Fatma Juma      Error:   |
|      sex must be M or F                |
| 23   2026/023 (blank)         Error:   |
|      first name needed                 |
| 31   2026/031 Neema Mtui      Possible |
|      same name and birth date as 043.  |
|      (o) Import ( ) Skip               |
+----------------------------------------+
| [ Download error report ]              |
| [ < BACK ]     [ IMPORT 37 ]           |
+----------------------------------------+
```

Kiswahili, step 1 (file and template):

```text
+----------------------------------------+
| Leta wanafunzi         Hatua 1 ya 4    |
+----------------------------------------+
| Faili [ Chagua faili ] (CSV au xlsx)   |
| Mistari isiyozidi 2,000.               |
| [ Pakua kiolezo ]                      |
|                                        |
| Kiolezo: namba_ya_usajili,             |
| jina_la_kwanza, jina_la_kati,          |
| jina_la_mwisho, jinsia,                |
| tarehe_ya_kuzaliwa, darasa,            |
| jina_la_mlezi, simu_ya_mlezi,          |
| uhusiano                               |
+----------------------------------------+
| (!) Faili halihifadhiwi kwenye seva.   |
|     Mistari sahihi tu ndiyo inatumwa.  |
| [ GHAIRI ]               [ ENDELEA ]   |
+----------------------------------------+
```

**Steps:** 1 Choose file, 2 Map columns (only when the headers differ from the template), 3 Preview, 4 Result.

**Fields**

| Field | Type | Notes |
|-------|------|-------|
| File | csv or xlsx | Template columns: admission_no, first_name, middle_name, last_name, sex, date_of_birth, class, guardian_name, guardian_phone, guardian_relationship. The last three are optional, and the date of birth may be empty |
| Class | dropdown | Used for rows whose class column is empty. A class name in a row must match a stream of the current year |
| Start date | date | Date of the admission event and the enrolment. Not in the future |
| Duplicate choice | radio per row, and a default for all | Skip (default) or Stop the whole import |
| Possible duplicate choice | radio per row | Import (default) or Skip |

**Validations:** admission number required, unique in the file and in the school (exact match after trimming), sex M or F, first and last name required, a guardian phone in E.164 form, a class that exists. A row with any error is not loaded and is listed with its line number. Nothing is saved before the person presses Import. Possible duplicate means the same name parts and date of birth in the same school with a different admission number (FR-STU-014). Each imported student gets an `admission` event and an enrolment, and a guardian with a link when the guardian columns are filled.

**Result (step 4):** "Loaded 37 students, skipped 3 duplicates, 2 errors. 37 admission events written." with the error report to download. Uploading the same file again finds every admission number already present, so all rows are duplicates and nothing is created (AT-060).

**Limits:** a file above 2,000 rows is refused with "Split the file into parts of 2,000 rows or fewer" (Kiswahili: "Gawa faili vipande vyenye mistari 2,000 au pungufu"). Preview in 10 seconds and load in 60 seconds for 1,500 rows (NFR-PER-007).

## S-STU-06 Tick the absentees, with context (Weka alama kwa wasiokuwepo)

**Release:** R1.  
**Roles:** `class_teacher` CUS (own stream). Other roles do not see this sheet.  
**FR:** FR-ATT-001, FR-ATT-002, FR-STU-009, FR-STU-010, FR-PRV-002, BR-006, BR-012, BR-043

This is the marking step of the class attendance form [S-ATT-01](attendance.md#s-att-01-class-attendance-form-fomu-ya-mahudhurio-ya-darasa), on the same session and with the same rules. The form opens with the whole roll marked present. The teacher ticks the students who are NOT present. Tapping a ticked name opens this sheet, which adds the recent pattern of that student as context.

English:

```text
+----------------------------------------+
| < Form II A        Fri 13-03-2026      |
| Tick only students NOT present.        |
+----------------------------------------+
| [ ] 1 Amina Hassan                     |
| [x] 2 Baraka Joseph      Truant        |
| [ ] 3 Chausiku Omar                    |
| [x] 4 Daudi Mushi        Permitted     |
+----------------------------------------+
| Baraka Joseph                          |
|  (o) Truant ( ) Permitted ( ) Sick     |
|  From approved days: absent 2 days in  |
|  a row before today.                   |
|  (!) A prompt, not a finding.          |
|  No illness detail is stored.          |
+----------------------------------------+
| Absent 2/42  [ SAVE DRAFT ] [ SUBMIT ] |
+----------------------------------------+
```

Kiswahili:

```text
+----------------------------------------+
| < Kidato II A     Ijumaa 13-03-2026    |
| Weka alama kwa wasiokuwepo tu.         |
+----------------------------------------+
| [ ] 1 Amina Hassan                     |
| [x] 2 Baraka Joseph      Mtoro         |
| [ ] 3 Chausiku Omar                    |
| [x] 4 Daudi Mushi        Ruhusa        |
+----------------------------------------+
| Baraka Joseph                          |
|  Hali (o) Mtoro ( ) Ruhusa ( ) Mgonjwa |
|  Kwa siku zilizoidhinishwa: hakuwepo   |
|  siku 2 mfululizo kabla ya leo.        |
|  (!) Kidokezo, si hukumu.              |
|  Hakuna maelezo ya ugonjwa.            |
+----------------------------------------+
| Wasiopo 2 kati ya 42 [HIFADHI] [TUMA]  |
+----------------------------------------+
```

**Fields:** tick per student, status (truant, permitted, sick, default truant when ticked), the context line. The live count of S-ATT-01 stays under the list.

**Validations:** as S-ATT-01. The context line counts approved days only, so the record of yesterday shows only after it is approved, and the line is hidden when there is no approved day. The context never changes the mark and never blocks a submit. The sheet has no note field, so no diagnosis can be typed (FR-PRV-002).

**Actions:** tick, untick (returns to present), choose status, save draft, submit.

## S-STU-07 Student attendance history (Historia ya mahudhurio ya mwanafunzi)

**Release:** R1.  
**Roles:** `head_teacher` R (approved marks); `deputy_head` R; `senior_discipline` R; `assistant_discipline` R; `class_teacher` R (marks of the own stream).  
**FR:** FR-STU-009, FR-STU-010, FR-ATT-006, BR-043, BR-045

English:

```text
+----------------------------------------+
| < Baraka Joseph         Term 1, 2026   |
| Term [Term 1 v]  Show [All days v]     |
+----------------------------------------+
| Days 48  Present 40  Rate 83.3%        |
| Unexcused 5   Excused 3                |
+----------------------------------------+
| Date        Day   Status               |
| 12-03-2026  Thu   Truant               |
| 11-03-2026  Wed   Truant               |
| 10-03-2026  Tue   Present              |
| 09-03-2026  Mon   Permitted            |
| 06-03-2026  Fri   Present              |
+----------------------------------------+
| Approved days only. Days not entered   |
| or not yet approved are not listed.    |
| From the marks you can see.            |
+----------------------------------------+
```

Kiswahili:

```text
+----------------------------------------+
| < Baraka Joseph         Muhula 1, 2026 |
| Muhula [1 v]  Onyesha [Siku zote v]    |
+----------------------------------------+
| Siku 48  Yupo 40  Asilimia 83.3%       |
| Bila ruhusa 5   Ruhusa au mgonjwa 3    |
+----------------------------------------+
| Tarehe      Siku  Hali                 |
| 12-03-2026  Alh   Mtoro                |
| 11-03-2026  Jtn   Mtoro                |
| 10-03-2026  Jnn   Yupo                 |
| 09-03-2026  Jtt   Ruhusa               |
| 06-03-2026  Ijm   Yupo                 |
+----------------------------------------+
| Siku zilizoidhinishwa tu. Siku ambazo  |
| hazijajazwa au kuidhinishwa hazipo.    |
| Kutoka kwa mahudhurio unayoweza kuona. |
+----------------------------------------+
```

**Fields:** term filter, status filter (all, absent only), the totals line (marked days, present, unexcused, excused, rate as in [derived-student-measures.md section 3](../../04-data/derived-student-measures.md#3-measures)), the list of days with status. The statuses shown are Present, Truant, Permitted, Sick. Excused means Permitted or Sick, and the label "Bila ruhusa" / "Unexcused" means Truant (BR-045).

**Validations:** none. The view returns only rows the role may read. A class teacher sees the days of the own stream, so a student who moved shows fewer days, and the footer says so.

**Actions:** change term, filter, open the derived card (S-STU-09), export is not offered here (exports of names carry a watermark, FR-PRV-004, and are an R2 item).

## S-STU-08 At-risk list (Wanafunzi wanaohitaji ufuatiliaji)

**Release:** R1.  
**Roles:** `head_teacher` R; `deputy_head` R, X (dismiss); `senior_discipline` R, X; `assistant_discipline` R, X; `class_teacher` R, X (own stream). `school_admin` has no access unless the same person holds one of these roles.  
**FR:** FR-STU-011, FR-STU-012, FR-STU-010, BR-045, BR-046

English:

```text
+--------------------------------------------------------------+
| Students to follow up          Form II A                     |
| (!) A prompt for staff, not a finding about                  |
|     the child. Dismiss a flag with a reason.                 |
+--------------------------------------------------------------+
| Class [All v]  Reason [All v]  [ ] Dismissed                 |
+--------------------------------------------------------------+
| Name            Class  Reasons          Streak               |
| Daudi Mushi     II A   Consecutive 4d     4                  |
| Eliza Komba     II A   Low rate 75.0      0                  |
| Fatuma Said     II B   Weekday: Mon 100%  0                  |
| Gabriel Ngowi   II B   Declining -30.0    1                  |
| Baraka Joseph   II A   Repeated 5 of 5    2                  |
+--------------------------------------------------------------+
| 5 students. Counts are from approved marks.                  |
| A class teacher sees the own stream only.                    |
+--------------------------------------------------------------+
```

Kiswahili:

```text
+--------------------------------------------------------------+
| Wanafunzi wa kufuatilia          Kidato II A                 |
| (!) Kidokezo kwa walimu, si hukumu kuhusu                    |
|     mtoto. Ondoa tahadhari kwa sababu.                       |
+--------------------------------------------------------------+
| Darasa [Yote v]  Sababu [Zote v]  [ ] Zilizoondolewa         |
+--------------------------------------------------------------+
| Jina            Darasa Sababu            Mfululizo           |
| Daudi Mushi     II A   Siku 4 mfululizo      4               |
| Eliza Komba     II A   Asilimia ndogo 75.0   0               |
| Fatuma Said     II B   Jumatatu 100%         0               |
| Gabriel Ngowi   II B   Inashuka -30.0        1               |
| Baraka Joseph   II A   Utoro 5 kati ya 5     2               |
+--------------------------------------------------------------+
| Wanafunzi 5. Hesabu ni za siku zilizoidhinishwa.             |
| Mwalimu wa darasa huona darasa lake tu.                      |
+--------------------------------------------------------------+
```

**Fields**

| Field | Type | Notes |
|-------|------|-------|
| Class | dropdown | A class teacher has only the own stream |
| Reason | dropdown | low_rate, consecutive_absence, repeated_absence, truancy_pattern, declining_trend (labels in i18n-and-copy.md section 4.3) |
| Show dismissed | tick | Off by default. A dismissed student shows with the reason and the date |
| Row | read-only | Name (from `students`, by the role's own rule), class, reasons, current streak in marked days, term rate |

**Validations:** the list shows `active` students only (BR-046), so a student who left is not listed. The names come from `students`, which the role reads by its own rule (derived-student-measures.md section 5).

**Actions:** open the student (S-STU-09 card, S-STU-07 history), dismiss a flag (S-STU-10), filter. There is no notification and no message to a guardian from this screen (derived-student-measures.md section 9, OQ-015).

## S-STU-09 Derived statistics card (Takwimu za mwanafunzi)

**Release:** R1.  
**Roles:** `head_teacher` R; `deputy_head` R; `senior_discipline` R; `assistant_discipline` R; `class_teacher` R (own stream). A reader sees the card only for students whose marks they may read.  
**FR:** FR-STU-010, FR-STU-011, BR-043, BR-044, BR-045, BR-047

The card shows on the Summary tab of the profile and at the top of S-STU-07. Every number is computed when the screen opens and is never stored.

English:

```text
+--------------------------------------------------------------+
| Baraka Joseph            Summary                             |
+--------------------------------------------------------------+
| Attendance rate, Term 1, 2026                                |
|   83.3%   (40 present of 48 days)                            |
|   Floor 80%   above the floor                                |
| Absent in a row now      2 days                              |
|   Flag at 3                no flag                           |
| Unexcused, last 20 days  5 of limit 5                        |
|   Flag at 5                FLAG                              |
| Weekday pattern (last 40 days)                               |
|   Mon 2 of 5 unexcused (40%)  limit 60%                      |
| Trend   last 20 days 75.0%                                   |
|         before      90.0%   drop 15.0                        |
|   Flag at 10               FLAG                              |
+--------------------------------------------------------------+
| Punctuality: not measured.                                   |
| (!) A prompt for staff, not a finding.                       |
|     From the marks you can see.                              |
| [ Dismiss flags ]      [ History ]                           |
+--------------------------------------------------------------+
```

Kiswahili:

```text
+--------------------------------------------------------------+
| Baraka Joseph            Muhtasari                           |
+--------------------------------------------------------------+
| Asilimia ya mahudhurio, Muhula 1, 2026                       |
|   83.3%   (siku 40 kati ya 48)                               |
|   Kiwango 80%   juu ya kiwango                               |
| Kutokuwepo mfululizo sasa   siku 2                           |
|   Tahadhari kwa 3             hakuna                         |
| Bila ruhusa, siku 20 za mwisho  5 kati ya 5                  |
|   Tahadhari kwa 5             TAHADHARI                      |
| Mtindo wa siku ya wiki (siku 40 za mwisho)                   |
|   Jumatatu 2 kati ya 5 (40%)  kiwango 60%                    |
| Mwelekeo  siku 20 za mwisho 75.0%                            |
|           kabla yake        90.0%  punguzo 15.0              |
|   Tahadhari kwa 10            TAHADHARI                      |
+--------------------------------------------------------------+
| Kuchelewa shuleni: hakipimwi.                                |
| (!) Kidokezo kwa walimu, si hukumu.                          |
|     Kutoka kwa mahudhurio unayoweza kuona.                   |
| [ Ondoa tahadhari ]      [ Historia ]                        |
+--------------------------------------------------------------+
```

**Fields:** the eight rows follow the measures of [derived-student-measures.md section 3](../../04-data/derived-student-measures.md#3-measures): term rate (`rate_floor_pct`, `min_days_for_rate`), absence streak (`consecutive_absence_days`), unexcused days in the window (`repeated_absence_window_days`, `repeated_absence_count`), weekday pattern (`pattern_window_days`, `pattern_min_absences`, `pattern_share_pct`), trend (`trend_window_days`, `trend_drop_points`). The limits on screen are the values of the school's settings row, so a school with other thresholds shows other limits (BR-044). The line "Punctuality: not measured" is always shown so that nobody looks for it (BR-047).

**Validations:** none. A value that cannot be computed shows a dash with the reason: "Not enough days yet" for a trend with fewer than two full windows, "No marked days" for a student without approved marks.

**Actions:** dismiss flags (S-STU-10), open history (S-STU-07). No export.

## S-STU-10 Dismiss a flag (Ondoa tahadhari)

**Release:** R1.  
**Roles:** `head_teacher`, `deputy_head`, `senior_discipline`, `assistant_discipline`, `class_teacher` (own stream) C. `subject_teacher` cannot.  
**FR:** FR-STU-012, BR-046, BR-012

English:

```text
+--------------------------------------------------------------+
| Dismiss the flags       Baraka Joseph                        |
+--------------------------------------------------------------+
| Flags now: Repeated absence, Declining trend                 |
| Reason * [Family event, guardian called on                   |
|           12-03, returns Monday          ]                   |
|   10 to 300 characters. No illness detail.                   |
+--------------------------------------------------------------+
| The date is set by the system (13-03-2026).                  |
| The flags come back if a new absence is                      |
| approved. Your name and the reason are kept.                 |
+--------------------------------------------------------------+
| [ CANCEL ]                   [ DISMISS ]                     |
+--------------------------------------------------------------+
```

Kiswahili:

```text
+--------------------------------------------------------------+
| Ondoa tahadhari         Baraka Joseph                        |
+--------------------------------------------------------------+
| Tahadhari sasa: Utoro unaorudiwa, Inashuka                   |
| Sababu * [Tukio la familia, mlezi alipigiwa                  |
|           simu 12-03, atarudi Jumatatu   ]                   |
|   Herufi 10 hadi 300. Hakuna maelezo ya afya.                |
+--------------------------------------------------------------+
| Tarehe huwekwa na mfumo (13-03-2026).                        |
| Tahadhari zinarudi ikiwa kutokuwepo kwingine                 |
| kutaidhinishwa. Jina lako na sababu vinabaki.                |
+--------------------------------------------------------------+
| [ GHAIRI ]                   [ ONDOA ]                       |
+--------------------------------------------------------------+
```

**Fields:** reason (text, 10 to 300 characters). The date and the person are set by the system (`dismissed_on` by the database, the person from the session).

**Validations:** the reason is required and at least 10 characters (test T21.77). A warning appears when the text looks like a diagnosis (BR-012, advisory). A `subject_teacher` does not see the button, and the database refuses the insert (T21.76).

**Actions:** dismiss, cancel. A dismissal covers all flags the student has at that time. The flag returns in S-STU-08 when an absence on a later day is approved.

## S-STU-11 Alert thresholds of the school (Viwango vya tahadhari)

**Release:** R1.  
**Roles:** `school_admin` RU. Every other staff member R. The screen sits under School settings ([S-SET-05](audit-and-settings.md#s-set-05-school-settings-mipangilio-ya-shule)).  
**FR:** FR-STU-013, BR-044, BR-045

English:

```text
+--------------------------------------------------------------+
| Alert thresholds              School A                       |
| (!) Starting values, not tuned on real                       |
|     school data. Change after the pilot.                     |
+--------------------------------------------------------------+
| Key                        Value  Range                      |
| consecutive_absence_days      3   2-30                       |
| repeated_absence_window_days 20   5-90                       |
| repeated_absence_count        5   2-40                       |
| pattern_window_days          40   10-120                     |
| pattern_min_absences          4   3-20                       |
| pattern_share_pct            60   40-100                     |
| trend_window_days            20   5-60                       |
| trend_drop_points            10   1-50                       |
| rate_floor_pct               80   50-99                      |
| min_days_for_rate            10   1-60                       |
| rate_excludes_excused      [ ]   yes/no                      |
+--------------------------------------------------------------+
| Changes are logged by field name.                            |
| [ RESET TO DEFAULTS ]            [ SAVE ]                    |
+--------------------------------------------------------------+
```

Kiswahili (labels only, the keys stay as written):

```text
+--------------------------------------------------------------+
| Viwango vya tahadhari            Shule A                     |
| (!) Thamani za kuanzia, hazijapimwa kwa data                 |
|     halisi za shule. Badilisha baada ya majaribio.           |
+--------------------------------------------------------------+
| Kigezo (ufunguo)           Thamani  Kiwango                  |
| siku mfululizo (consecutive_absence_days) 3                  |
| dirisha la utoro (repeated_absence_window_days) 20           |
| idadi ya utoro (repeated_absence_count) 5                    |
| dirisha la mtindo (pattern_window_days) 40                   |
| utoro wa chini kwa mtindo (pattern_min_absences) 4           |
| asilimia ya siku moja (pattern_share_pct) 60                 |
| dirisha la mwelekeo (trend_window_days) 20                   |
| punguzo la mwelekeo (trend_drop_points) 10                   |
| kiwango cha chini (rate_floor_pct) 80                        |
| siku za chini kwa asilimia (min_days_for_rate) 10            |
| ruhusa isihesabiwe kama kutokuwepo [ ]                       |
|    (rate_excludes_excused)                                   |
+--------------------------------------------------------------+
| Mabadiliko yanaandikwa kwa jina la kigezo.                   |
| [ RUDISHA ZA KAWAIDA ]            [ HIFADHI ]                |
+--------------------------------------------------------------+
```

**Fields:** the eleven keys of `student_measure_settings`, with the defaults and ranges of [derived-student-measures.md section 4](../../04-data/derived-student-measures.md#4-thresholds-and-their-settings-keys). Values are whole numbers in the range, and the last key is a yes or no tick.

**Validations:** each value inside its range, a count not above its window (`repeated_absence_count` at most `repeated_absence_window_days`, `pattern_min_absences` at most `pattern_window_days`). The database refuses anything else (T21.72, T21.73). A person who is not `school_admin` sees the values read-only.

**Actions:** save, reset to defaults (writes the default values, and is audited like any change, T21.75). The screen states that a change alters flags at once for all readers of the school, because the measures are computed when read.

## Kiswahili coverage

Both languages are drawn for every screen of this file. Strings are keyed `stu.<screen>.<element>` in the string file, and the enumerated values use the keys in [i18n-and-copy.md section 4.3](../i18n-and-copy.md#43-student-statuses-events-guardians-and-flags). The Kiswahili proposals are marked `needs-review` until two teachers of the pilot school check them (i18n-and-copy.md section 6).
