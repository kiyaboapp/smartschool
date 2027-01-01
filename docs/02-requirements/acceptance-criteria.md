# Acceptance criteria

ID scheme: `AT-NNN`. Each test is Given, When, Then, and names the requirements it covers. The source SRS had six tests. Those are kept as AT-001 to AT-006 (marked **source test**) and extended so that every Must functional requirement in [functional.md](functional.md) is covered by at least one test. The coverage table at the end lists the mapping. Role codes are from [roles-and-permissions.md](roles-and-permissions.md). Names such as "Asha" and "Juma" are test personas only.

Test data baseline: School A "Mlimani Secondary" and School B "Bahari Secondary", each with Form I to Form IV streams, 2 terms, a 7-period timetable, and one holder of each role. Stream Form II A has 40 students (22 F, 18 M) in School A.

## Tenancy and access

| ID | Covers | Given | When | Then |
|----|--------|-------|------|------|
| AT-001 (source test 1) | FR-SCH-003, BR-001 | A user of School A holds `deputy_head` | They request attendance, lessons, students or files of School B by any path, including guessed identifiers | No School B row or file is returned. The response is the same as for a record that does not exist. |
| AT-002 (source test 2) | FR-USR-004, BR-007 | Asha is `class_teacher` of Form II A | She opens attendance of Form II B, including by editing the request | The form is not offered, and a direct write is rejected by the database. |
| AT-003 (source test 3) | FR-ATT-002, BR-006 | Form II A roll has 22 F and 18 M | Asha marks 20 F present, 1 F sick, 1 F truant, and 18 M present, then saves | Totals show F 22 = 20 present + 1 truant + 1 sick + 0 permitted and M 18 = 18 present, derived from the marks. The form starts with every student on the roll marked present, so the protection against a skipped student is the roll check: a set that does not equal the roll of the day (a student added or moved after the form opened) is refused at submission. No way exists to save a total that differs from the roll, and a direct write with mismatching counts is rejected. |
| AT-004 (source test 4) | FR-ATT-009 | A Form II A record is `Submitted`, not yet approved | `head_teacher` opens attendance reports for the day | Head sees "1 stream pending" without figures. `deputy_head` sees the figures. After approval Head sees the figures. While the record is pending the head reads it only from the moment the head's level opens (AT-087). |
| AT-005 (source test 5) | FR-LES-007, FR-LES-009, BR-007 | School mode is `academic_office`. Juma is `subject_teacher` only | He tries to create a lesson record | The create action is not available and a direct write is rejected. He can still open "My information". With mode `both` the same action succeeds for his own periods only. |
| AT-006 (source test 6) | FR-RPT-001, FR-LES-006 | Period 3 of Form II A ended at 10:20. No lesson record exists | The evening report runs | The period appears under "Not entered" (Haijajazwa) for Juma, not under "Not taught". |
| AT-007 | FR-USR-002, FR-USR-003, BR-002 | A user has job title "Headmaster" and no role | They open admin screens | Access is denied. Assigning `school_admin` grants access, removing it revokes access on the next request. |
| AT-008 | FR-USR-003, BR-003 | One membership holds `class_teacher` for Form II A and `assistant_discipline` | They open their menu | Both sets of screens show. Their own submitted attendance is not reviewable by them (AT-024). |
| AT-009 | FR-USR-007, BR-008 | A school has one `school_admin` | Someone tries to remove that role or suspend that account | The action is refused with a message. |
| AT-010 | FR-USR-009, BR-039 | A teacher leaves the school mid-term | `school_admin` deactivates the membership | Sign-in is blocked, roles end, and historic lesson records still show the teacher's name. |

## Accounts and authentication

| ID | Covers | Given | When | Then |
|----|--------|-------|------|------|
| AT-011 | FR-AUT-001, FR-AUT-004, BR-037 | A new account has a temporary password | The user signs in with phone or email and the temporary password | They must set a new password that meets the policy before any other screen. |
| AT-012 | FR-AUT-002, BR-038 | A user has forgotten the password and has a registered phone | They request a reset | A one-time code arrives. A correct code allows a new password once. An expired or reused code fails. |
| AT-013 | FR-AUT-003 | A user is signed in | `school_admin` suspends the account | Within 5 minutes the session is refused, and sign-in fails. Reactivation restores access. |
| AT-014 | FR-AUT-005 | `school_admin` has no second factor enrolled | They sign in | They must enrol an authenticator app before proceeding. |
| AT-015 | FR-AUT-008, FR-SCH-001 | Public sign-up is disabled | Anyone calls the sign-up endpoint | The call is rejected. `platform_admin` can create School A and invite its first `school_admin`. |
| AT-016 | FR-SCH-002 | `school_admin` saves the profile | Timezone is not set | The default Africa/Dar_es_Salaam applies and "today" for the school uses it. |

## Structure

| ID | Covers | Given | When | Then |
|----|--------|-------|------|------|
| AT-017 | FR-ORG-001, FR-ORG-002 | No term is current | `school_admin` creates Year 2027 with Term 1 (from 5 Jan) and Term 2 | Exactly one term is current by date. Overlapping term dates are refused. |
| AT-018 | FR-ORG-003, FR-ORG-004 | A subject Physics for Form II | `chief_academic` imports topics from CSV | Topics and subtopics are stored in order. Invalid rows are reported with line numbers, valid rows load. |
| AT-019 | FR-ORG-005 | Juma teaches Form II A period 3 on Monday | Someone adds Juma to Form II B period 3 on Monday | The clash is shown and the save is refused. |
| AT-020 | FR-ORG-006, FR-ORG-007 | A duty roster and a holiday on 26 April | The holiday date arrives | No attendance or lessons are expected. Evening report lists nothing as "Not entered" for that day. |
| AT-021 | FR-STU-001, FR-STU-002, BR-017 | Student S1 is enrolled in Form I A in 2026 | The next year they are enrolled in Form II A | Both enrolments are kept. The enrolled figure for a 2026 date uses Form I A. A second active enrolment is refused. |
| AT-022 | FR-STU-005, BR-012 | Juma is `subject_teacher` for Form II A | He requests the absentee list of Form II A | Denied. Names are visible only to roles listed in the matrix. |

## Attendance

| ID | Covers | Given | When | Then |
|----|--------|-------|------|------|
| AT-023 | FR-ATT-001, FR-ATT-012 | A school day, Form II A | Asha opens the form | All 40 students default to present. Each can be set to truant, permitted or sick. On a holiday the form is not offered. |
| AT-024 | FR-ATT-003, BR-004, BR-005 | Asha is also `assistant_discipline`. She submits Form II A | She opens the review queue | Her own record is not reviewable by her. Senior discipline can approve. The reviewer has no edit control for figures. |
| AT-025 | FR-ATT-003, BR-005 | A `Submitted` record | The reviewer returns it with reason of 5 characters | Refused. With 10 or more characters it becomes `Returned` and Asha is notified. |
| AT-026 | FR-ATT-004, FR-STF-005, BR-028 | `senior_discipline` did not record any staff attendance for today. The record was submitted 4 school hours ago, unreviewed | `assistant_discipline` opens the queue | The item is eligible by timeout. Approval stores "level 2, timeout". No step needed the senior's data. |
| AT-027 | FR-USR-006, FR-ATT-004 | `senior_discipline` delegated to `assistant_discipline` for Monday | An attendance record is submitted on Monday 07:50 | `assistant_discipline` can review at once. On Tuesday the delegation no longer applies. |
| AT-028 | FR-ATT-004, BR-029 | Two fallback reviewers open the same item | Both press approve | One succeeds. The other sees "already reviewed". |
| AT-029 | FR-ATT-004, BR-030 | No level 1 to 3 reviewer acts within 2 school days (16 school hours at the default opening hours) | `head_teacher` opens the record and approves | The head can read the submitted marks. A comment is required, the approval is flagged "override" and appears in the audit log. |
| AT-030 | FR-ATT-005, BR-033 | 5 school days of approved records for Form II A | A weekly report is produced | It shows student-days and average attendance per sex, and states "5 school days". |
| AT-031 | FR-ATT-006 | Form II A has 3 truants | `senior_discipline` opens absentees | Names and statuses are listed. Reasons are categories. No field accepts a diagnosis. |
| AT-032 | FR-ATT-008 | Three of twelve streams have not submitted by 09:30 | `senior_discipline` opens the dashboard | Exactly those three streams are listed as not submitted. |
| AT-033 | FR-ATT-010, BR-009 | Form II A record is `Approved` | Asha requests a correction with reason | A revision is created. Reports keep the approved figures with a "revision pending" badge until it is approved. |
| AT-034 | FR-ATT-013, BR-014 | No record exists for Form II C today after the cut-off | A daily school report is generated | Form II C shows "Not entered", not zero absent. |

## Staff attendance

| ID | Covers | Given | When | Then |
|----|--------|-------|------|------|
| AT-035 | FR-STF-001, FR-STF-004 | A school of 40 active staff, 25 with `subject_teacher` and 15 without any role | `senior_discipline` opens staff attendance | All 40 are listed. |
| AT-036 | FR-STF-002 | `senior_discipline` opens staff attendance | They try to mark themselves | The action is refused. Another discipline master or `deputy_head` can record it (a school with one discipline master relies on `deputy_head`). |

## Lessons

| ID | Covers | Given | When | Then |
|----|--------|-------|------|------|
| AT-037 | FR-LES-001, FR-LES-002 | Juma has 3 periods today | He opens "Today" | Exactly his 3 periods show. Each can be saved as taught (topic from syllabus) or not taught (category and note). |
| AT-038 | FR-LES-003, BR-015 | A taught period has no exercise | Juma submits | Submission succeeds and the compliance report lists the missing exercise. |
| AT-039 | FR-LES-004 | A plan exists for Physics Form II this term | Juma records a lesson | He can link the plan. Without one the record shows "No plan". |
| AT-040 | FR-LES-005, BR-004 | Assistant academic keys a record for Juma | `chief_academic` reviews | Approve and return work, no edit of content. If the Chief entered and taught it, `deputy_head` is the reviewer, not the Chief. |
| AT-041 | FR-LES-006, BR-013, BR-014 | Six timetable periods in different states | The status view is opened | Each shows its own label from [state-machines.md section 6](state-machines.md#6-what-the-user-sees-for-a-timetable-period-display-semantics) and no two states share a label or colour. |
| AT-042 | FR-LES-008, BR-009 | An approved taught record | Juma edits the topic | A revision is created and the approved version stays in reports until the revision is approved. |
| AT-043 | FR-LES-012, BR-034 | A subject has 20 subtopics, 8 with an approved taught record | Topic coverage is run | It shows 40 percent with the list of untaught subtopics. |

## Documents

| ID | Covers | Given | When | Then |
|----|--------|-------|------|------|
| AT-044 | FR-DOC-001, FR-DOC-004 | Juma uploads a 4 MB PDF | A colleague without a role for it tries the file link | The author and reviewers see it. Others receive 403. A 12 MB file or an executable is refused. |
| AT-045 | FR-DOC-002, FR-DOC-003 | A submitted plan | `chief_academic` returns it with reason, then Juma resubmits and it is approved | States follow `Draft`, `Submitted`, `Returned`, `Submitted`, `Approved`. A paper-only flag is set only by `chief_academic`. |

## Missed lessons

| ID | Covers | Given | When | Then |
|----|--------|-------|------|------|
| AT-046 | FR-FUP-001 | A lesson record is approved as not taught | The approval happens | One follow-up case exists in `Recorded`. A second approval event for the same period creates no duplicate. |
| AT-047 | FR-FUP-002, FR-FUP-003, BR-021 | A case is `Recorded` | `assistant_academic` records a verbal explanation and a promise for next Friday 14:00 | The case becomes `Promised`. A promise in the past is refused. |
| AT-048 | FR-FUP-007, BR-021 | The promised time has passed with no report | The clock passes it | The case shows red "Overdue" on dashboards and in the evening report. The stored state is still `Promised`. |
| AT-049 | FR-FUP-004, FR-FUP-005, BR-020 | Juma reports a make-up lesson | `assistant_academic` confirms | Allowed because Juma's report exists. The case becomes `Compensated`. Without Juma's report the same confirmation by `assistant_academic` is refused. |
| AT-050 | FR-FUP-005, BR-020 | Juma has no working account | `chief_academic` confirms with a reason | Allowed and flagged "confirmed without teacher report". |
| AT-051 | FR-FUP-010, BR-023 | A case is `Compensated` | The original day is viewed | The period still reads "Not taught" with a "compensated on 12 Mar" badge. The teacher's report shows both "taught on schedule" and "delivered including make-up". |
| AT-052 | FR-FUP-006, BR-026 | A case is `Compensated` | `head_teacher` adds a comment and closes it | State is `Closed`. Further edits are refused. Head cannot close an `Overdue` case that has no make-up. |

## Reports, audit, notifications, privacy

| ID | Covers | Given | When | Then |
|----|--------|-------|------|------|
| AT-053 | FR-RPT-001 | Report time is 16:30 | The time passes | Listed users receive it in the app. It groups items by teacher under Not entered, Draft, Returned, Pending long, Not taught (open), Overdue. |
| AT-054 | FR-RPT-002, FR-RPT-003, FR-RPT-004, FR-RPT-007, BR-032 | Approved, pending and returned records exist | Any report is generated | Only approved data is in totals. Pending and returned counts appear in a separate labelled line. |
| AT-055 | FR-RPT-006, BR-018 | A test school has data 4 academic years old | The retention job runs | Detail older than the window is archived and names removed from attendance detail. Aggregates remain. |
| AT-056 | FR-AUD-001, NFR-PRI-006 | A role is changed and an attendance record is approved by fallback | The audit log is read | Both events appear with actor, time, type and IDs. No student name or free text appears. |
| AT-057 | FR-NTF-001 | A record is returned | The author opens the app | A notification shows with the reason link. |
| AT-058 | FR-ANN-001, FR-ANN-002 | Current `duty_teacher` is Juma | He posts an announcement to all staff and files the conduct report | Both save. Next week, when he is off duty, he cannot post. |
| AT-059 | FR-PRV-001, FR-PRV-002 | A first sign-in | The user signs in | A privacy notice is shown in the chosen language and acceptance is recorded. No field for diagnosis exists anywhere. |

## Students, guardians and derived measures

AT-121 to AT-146 cover the student register of [ADR-0018](../decisions/0018-student-as-central-entity.md): name parts, status events, guardians, role access by field, derived measures, thresholds, privacy and hosting gates. Each test names the requirements it covers. The acceptance test catalogue ([acceptance-test-catalogue.md](../07-quality/acceptance-test-catalogue.md) section 3a) repeats them with level and evidence. The numbers AT-095 to AT-099 stay reserved and AT-101 to AT-120 are the quality tests of the catalogue, so new tests continue at AT-121. Persona names are the same as above: Asha is `class_teacher` of Form II A, Juma is `subject_teacher` in Form II A.

| ID | Covers | Given | When | Then |
|----|--------|-------|------|------|
| AT-121 | FR-STU-001, BR-040, BR-016 | `school_admin` adds a student with first name "Neema", middle name "Hassan", last name "Mtui", sex F and no date of birth | They save, then try to write the full name directly and to set the status to `transferred` | The full name reads "Neema Hassan Mtui", built from the parts. A direct write of the full name or of the status is refused by the database. Sex accepts only M or F. The date of birth stays empty. |
| AT-122 | FR-STU-002, BR-048, BR-017 | Student S1 is enrolled in Form I A from 05-01-2025 and in Form II A from 05-01-2026, and Term 1 of 2026 runs from 05-01 to 27-03 | The enrolment terms of S1 are read, and a second enrolment overlapping the first is attempted | Each enrolment shows its form (from the level of its stream) and its term (from the dates). No term or form is typed. The overlapping enrolment is refused. |
| AT-123 | FR-STU-006, BR-042, BR-037 | `school_admin` records a guardian for student S1 | They enter the phone "0712 000 111", then "+255712000111", then mark a second guardian as primary while the first is primary, then enter a consent form number without a date, then link a guardian of School B | The first phone is refused because E.164 is required. The second is saved. The second primary is refused while the first is active. The consent number without a date is refused. The guardian of School B cannot be linked to the student of School A. |
| AT-124 | FR-STU-007, FR-STU-005 | School A has guardians of students in Form II A (class teacher Asha) and Form II B (another class teacher), and Juma is `subject_teacher` in Form II A | `school_admin`, a discipline master, Asha, the Form II B class teacher, Juma, `chief_academic` and `storekeeper` each open the guardians | `school_admin`, `head_teacher`, `deputy_head` and the discipline masters read every guardian of the school. Asha reads only the guardians of students on the roll of Form II A, and the Form II B class teacher only those of Form II B. Juma reads none, although he teaches in Form II A. `chief_academic`, `assistant_academic` and `storekeeper` read none. |
| AT-125 | FR-STU-007, BR-042 | Asha is class teacher of Form II A and reads the guardian of student S1 | Asha tries to add a guardian and to change a phone number. Later `school_admin` records the transfer out of S1 | Both writes are refused. After the transfer out S1 is no longer on the roll, and Asha no longer reads that guardian. |
| AT-126 | FR-STU-005, FR-STU-001, BR-001 | School A has Form II A (class teacher Asha, subject teacher Juma), Form II B with its own class teacher, and a `duty_teacher` without another role | Each of them opens the student list | Asha and Juma read only the students of Form II A. The Form II B class teacher reads none of Form II A. The `duty_teacher` without another role and the `storekeeper` read no student. |
| AT-127 | FR-STU-004, BR-040, BR-041 | An active student has an open enrolment in Form I A | `school_admin` records, in order, promoted (05-12-2025), transfer out to "Bahari Secondary" (13-03-2026) and readmitted, then adds an enrolment with reason `readmission` | After the transfer out the status is Transferred and the enrolment ended on 13-03-2026. Readmitted makes the status Active and does not reopen the roll. The enrolment with reason `readmission` puts the student back on the roll. The timeline lists admission, promotion, transfer out and readmission. The audit entries hold the kind and the states and no name. |
| AT-128 | FR-STU-004, BR-041 | One student is active and another is transferred | `school_admin` tries readmitted for the active student, a second admission, promoted for the transferred student, an event dated tomorrow, an event dated before the last event, and a discontinuation without a reason | Each attempt is refused with its own message (illegal transition, future event, event out of order, reason required). The students are unchanged. |
| AT-129 | FR-STU-004, BR-040 | A student has recorded events | `school_admin` tries to update an event, delete an event, write the status, and create a student with no first event. A `class_teacher` tries to record an event | Every attempt is refused. A new student is saved only as `active` with an admission or transfer-in event. Only `school_admin` records events. |
| AT-130 | FR-STU-008, FR-STU-005 | Student S1 of Form II A has events and enrolments | `school_admin`, `head_teacher`, `deputy_head`, Asha (class teacher), a discipline master and Juma (subject teacher) open the timeline of S1 | The first four read the events with their reasons. The discipline master and Juma read the enrolments and no events. |
| AT-131 | FR-STU-003, FR-STU-014, FR-STU-006 | A file of 42 rows for Form II A has 3 admission numbers that already exist, 2 rows with a missing name or a sex other than M or F, and 1 row with the same name and date of birth as a student with another admission number | `school_admin` previews the file, accepts the defaults (skip duplicates, import the possible duplicate) and confirms, then uploads the same file again | The preview shows 36 new, 3 duplicate, 1 possible duplicate and 2 errors, with line numbers. Confirming loads 37 students, each with an admission event and an enrolment, and the guardians of the rows that have them. The second upload finds every admission number present and creates nothing. The file is not stored on the server. |
| AT-132 | FR-STU-010, BR-043, BR-045 | Students D-01 to D-05 have 40 approved school days and the default thresholds | The measures are read | D-01 has a streak of 4 and the flags consecutive absence and declining trend. D-02 has 100.0 and no flag. D-03 has 8 unexcused Mondays (weekday 1, share 100) and the flag truancy pattern, with a term rate of 80.0 that is not below the floor. D-04 has a rate of 75.0 and the flag low rate. D-05 has 70.0 against 100.0 before, a drop of 30.0, and the flag declining trend. |
| AT-133 | FR-STU-009, BR-043, BR-009 | Student S1 has a day in a submitted session that no reviewer has approved, and a day in an approved session whose revision waits | `deputy_head` opens the attendance history and the derived card of S1 | Only approved marks are listed and counted. The submitted day is absent. The figures of the last approved revision stay in force while the revision waits. |
| AT-134 | FR-STU-010, BR-043, BR-047 | The draft schema is built | The student attendance status values, the materialized views, the columns of the base tables and the text of the views are listed | The status has four values and no `late`. No materialized view exists and no measure column exists in a base table. The views name the settings columns and contain no threshold number. |
| AT-135 | FR-STU-011, BR-046 | School A has four flagged students, one of whom is D-03 | `deputy_head` opens the at-risk list, then `school_admin` records the transfer out of D-03, then the list is opened again | The first list has four students with their reasons. The second has three: a student who left is not listed. The marks of D-03 stay readable for the live window. |
| AT-136 | FR-STU-011, FR-STU-010, BR-043 | School A has flags in stream D and in other streams, and School B has one flag | `deputy_head`, `head_teacher`, the class teacher of stream D, the class teacher of another stream, a subject teacher, `chief_academic` and the admin of School B open the at-risk list and the term rates | `deputy_head` and `head_teacher` read the four flags of School A. The class teacher of stream D reads the flags of the own stream. The other class teacher, the subject teacher and `chief_academic` read none. School B reads only its own flag and School A reads none of School B. |
| AT-137 | FR-STU-012, BR-046 | A student has a flag and the class teacher of the stream reads it | The class teacher dismisses it with a reason of 5 characters, then with a real reason. A subject teacher tries to dismiss. Later an absence is approved for that student | The short reason is refused. The real reason is saved with the date set by the database, and the flag shows as dismissed while the other flags do not. The subject teacher cannot dismiss, and another class teacher cannot read the dismissal. The flag returns in the list after the later absence is approved. |
| AT-138 | FR-STU-013, BR-044 | School A and School B both use the default of 3 consecutive absent days | `school_admin` of School A sets 5, then tries a value outside its range, a count above its window, and the settings of School B. `deputy_head` tries to change a threshold | In School A the streak of 4 no longer raises the consecutive flag, and School B still flags its student. The out-of-range value, the count above the window, the change in School B and the change by `deputy_head` are refused. Each change is audited by field name. |
| AT-139 | FR-STU-013, BR-045 | Student D-04 was permitted on the 10 oldest of 40 days, so the rate is 75.0 and flagged low | `school_admin` sets `rate_excludes_excused` to true, and later back to false | The rate becomes 100.0 (30 of 30) and the low-rate flag goes. With the setting back to false the rate is 75.0 and the flag returns. |
| AT-140 | FR-PRV-003, NFR-PRI-010, BR-042 | A student has two guardians, one of whom is also the guardian of a sibling, status events with a reason and another school name, and a flag dismissal | The operator runs the pseudonymisation of the student | The name reads "Student" and a code, and the date of birth is cleared. The guardian links are deleted. The guardian without another child is deleted and the shared guardian stays. The events keep kind and dates and lose the reason and the other school name. The dismissal is deleted. The audit entry has no name. |
| AT-141 | FR-STU-007, FR-PRV-004 | A school has guardians with phone numbers | The absentee list, the student roll and the attendance report are exported, and the at-risk list is opened | No export contains a guardian phone number. Exports carry the watermark and are logged. The at-risk list offers no export. |
| AT-142 | NFR-PRI-009, BR-049 | A school asks to import its real roll and the project runs on the free database plan | The stage gate checklist is checked before the import: paid plan with daily backups, the ADR-0006 gate, the signed processing agreement, a passed restore drill | The import of real names is not allowed until every item has its evidence on file. Until then only synthetic names are loaded. A screenshot of the plan is kept. |
| AT-143 | NFR-PRI-007 | A rehearsal scenario: a class list was shown to a user of another school (severity B1) | The team runs the breach plan with a stopwatch | The head teacher of each affected school is told within 24 hours of awareness, the decision on notice is taken with the lawyer within 48 hours, and the notice is drafted within 72 hours. Times are logged. The document says the limits are internal policy. |
| AT-144 | NFR-AVA-006, NFR-AVA-007 | A Stage 0 project with synthetic data and the scheduled dump to R2 | The job runs for three days with one day skipped, the latest dump is restored to a fresh project, and the Stage 1 gate is checked | Encrypted dumps appear in the private bucket, the alert fires when no dump succeeded in 30 hours, the restore works with a written result, and dumps older than 35 days are removed. The gate records the drill before any real data is loaded. |
| AT-145 | NFR-PER-006, NFR-PER-007, NFR-SCL-003 | A seeded school has 1,500 students, 250 marked days a year for 3 years (1,125,000 mark rows), and a roll file of 1,500 rows | The student list, the at-risk list, one derived card and the import are timed online | The student list opens in 2 s or less, the at-risk list in 3 s or less, the card in 1 s or less, the preview in 10 s or less and the load in 60 s or less. A file of 2,001 rows is refused. |
| AT-146 | FR-SCH-003, FR-STU-005, BR-001 | Eight personas of School A and the admin of School B | Each persona reads the five new student tables and the five new student views | School A personas read zero rows of School B. The admin of School B reads the rows of School B, so the check is not empty. |

## Coverage of Must requirements

| Requirement | Tests |
|-------------|-------|
| FR-AUT-001 | AT-011 |
| FR-AUT-002 | AT-012 |
| FR-AUT-003 | AT-013 |
| FR-AUT-004 | AT-011 |
| FR-AUT-005 | AT-014 |
| FR-AUT-008 | AT-015 |
| FR-SCH-001 | AT-015 |
| FR-SCH-002 | AT-016 |
| FR-SCH-003 | AT-001, AT-146 |
| FR-USR-001 | AT-011, AT-015 |
| FR-USR-002 | AT-007 |
| FR-USR-003 | AT-007, AT-008 |
| FR-USR-004 | AT-002 |
| FR-USR-006 | AT-027 |
| FR-USR-007 | AT-009 |
| FR-USR-009 | AT-010 |
| FR-ORG-001 | AT-017 |
| FR-ORG-002 | AT-017 |
| FR-ORG-003 | AT-018 |
| FR-ORG-004 | AT-018 |
| FR-ORG-005 | AT-019 |
| FR-ORG-006 | AT-020 |
| FR-ORG-007 | AT-020 |
| FR-STU-001 | AT-021, AT-121, AT-126 |
| FR-STU-002 | AT-021, AT-122 |
| FR-STU-003 | AT-060, AT-131 |
| FR-STU-004 | AT-069, AT-127, AT-128, AT-129 |
| FR-STU-005 | AT-022, AT-124, AT-126, AT-130, AT-146 |
| FR-STU-006 | AT-123, AT-131 |
| FR-STU-007 | AT-124, AT-125, AT-141 |
| FR-STU-008 | AT-130 |
| FR-STU-009 | AT-133 |
| FR-ATT-001 | AT-023 |
| FR-ATT-002 | AT-003 |
| FR-ATT-003 | AT-024, AT-025 |
| FR-ATT-004 | AT-026, AT-027, AT-028, AT-029 |
| FR-ATT-005 | AT-030 |
| FR-ATT-006 | AT-031 |
| FR-ATT-008 | AT-032 |
| FR-ATT-009 | AT-004 |
| FR-ATT-010 | AT-033 |
| FR-ATT-012 | AT-023 |
| FR-ATT-013 | AT-034 |
| FR-STF-001 | AT-035 |
| FR-STF-002 | AT-036 |
| FR-STF-004 | AT-035 |
| FR-STF-005 | AT-026 |
| FR-LES-001 | AT-037 |
| FR-LES-002 | AT-037 |
| FR-LES-003 | AT-038 |
| FR-LES-004 | AT-039 |
| FR-LES-005 | AT-040 |
| FR-LES-006 | AT-006, AT-041 |
| FR-LES-007 | AT-005 |
| FR-LES-008 | AT-042 |
| FR-LES-009 | AT-005 |
| FR-LES-012 | AT-043 |
| FR-DOC-001 | AT-044 |
| FR-DOC-002 | AT-045 |
| FR-DOC-003 | AT-045 |
| FR-DOC-004 | AT-044 |
| FR-FUP-001 | AT-046 |
| FR-FUP-002 | AT-047 |
| FR-FUP-003 | AT-047 |
| FR-FUP-004 | AT-049 |
| FR-FUP-005 | AT-049, AT-050 |
| FR-FUP-006 | AT-052 |
| FR-FUP-007 | AT-048 |
| FR-FUP-010 | AT-051 |
| FR-ANN-001 | AT-058 |
| FR-ANN-002 | AT-058 |
| FR-RPT-001 | AT-006, AT-053 |
| FR-RPT-002 | AT-030, AT-054 |
| FR-RPT-003 | AT-054 |
| FR-RPT-004 | AT-054 |
| FR-RPT-006 | AT-055 |
| FR-RPT-007 | AT-054 |
| FR-AUD-001 | AT-056 |
| FR-NTF-001 | AT-057 |
| FR-PRV-001 | AT-059 |
| FR-PRV-002 | AT-031, AT-059 |
