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
| FR-SCH-003 | AT-001 |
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
| FR-STU-001 | AT-021 |
| FR-STU-002 | AT-021 |
| FR-STU-005 | AT-022 |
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
