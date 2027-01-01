# Acceptance test catalogue

This catalogue lists every acceptance test of the product with its requirement links, steps, expected result and **automation level**. It reuses the 59 tests of [acceptance-criteria.md](../02-requirements/acceptance-criteria.md) **unchanged in number and meaning** (AT-001 to AT-059, the first six are the source tests) and extends them so that every requirement that is Must **and** every Should or Could requirement has a test, and every measurable non-functional requirement has a check.

- **AT-001 to AT-059:** defined in [acceptance-criteria.md](../02-requirements/acceptance-criteria.md). If the wording there and here differ, that file is the baseline and this file must be corrected. Columns here add the level and the evidence.
- **AT-060 to AT-086:** new functional tests for Should and Could requirements that had no test. Defined here. AT-083 (absent-student follow-up) now has a database part.
- **AT-087 to AT-094:** functional tests added after the review of the first version (head visibility, role grants, support grants, school-time deadlines, follow-up rules, staff attendance entry, Saturday schools). Defined here.
- **AT-095 to AT-099:** reserved for functional tests found during the build.
- **AT-101 to AT-120:** quality attribute tests for NFR targets (security, performance, availability, operations, maintainability). Defined here.
- **AT-121 to AT-146:** student register tests (ADR-0018): name and status, guardians, role access by field, events, derived measures, thresholds, privacy and hosting gates. Defined in [acceptance-criteria.md](../02-requirements/acceptance-criteria.md) (Given, When, Then) and repeated in section 3a with level and evidence. They continue the numbering, because AT-095 to AT-099 stay reserved and AT-100 is unused.

New IDs do not reuse or renumber any existing ID. Role codes, state names and names such as Asha and Juma follow the acceptance-criteria file. Test data baseline: School A "Mlimani Secondary" and School B "Bahari Secondary", as defined there.

## 1. Automation levels

| Level | Meaning | Runs in | Evidence |
|-------|---------|---------|----------|
| SQL | The rule is checked in the database suite under a non-owner role with `request.jwt.claim.sub` set per person | CI on every pull request | [rls-tests.sql](../04-data/rls-tests.sql), section T-number in the column "Suite evidence today" |
| SQL + E2E | The rule is proven in SQL. The screen behaviour (button hidden, message shown) needs an end-to-end test | CI, then staging | SQL section plus a browser test |
| E2E | Browser or API test against a running stack with seeded synthetic data. Includes real identity provider behaviour | Staging on merge | Test script per AT |
| Job | A scheduled job or function tested directly with controlled time | CI with a fake clock, and staging | Job log and result rows |
| Unit | Pure function or string check | CI | Test file |
| Measured | A tool produces a number that is compared to a budget | CI or scheduled run | Report. See [performance-test-plan.md](performance-test-plan.md) |
| Drill | A rehearsed operation with a written result | Each term or release | Drill report |
| Manual | A person performs it and records the result | Before each release | Checklist |

Combined levels such as "E2E + Job" mean both parts are needed.

**What "Suite evidence today" means.** It names the sections of the validated draft suite (581 checks on PostgreSQL 19.0 with a Supabase stub, see [04-data README](../04-data/README.md)) that already exercise the database rule. It is **not** a claim that the whole AT passes: where the level also names E2E, the user-visible part is still to be written. "none" means no check exists yet. "partial" means related checks exist but not the exact scenario. The mapping from tests to acceptance tests was done by reading the test labels and was not machine-checked (the SQL file does not cite AT IDs). Confirm it in WP-18 ([estimates.md](../06-delivery/estimates.md)).

## 2. Tests AT-001 to AT-059 (from the requirements)

### Tenancy and access

| ID | Covers | Steps | Expected | Level | Suite evidence today | Rel |
|----|--------|-------|----------|-------|----------------------|-----|
| AT-001 (source test) | FR-SCH-003, BR-001 | Given: A user of School A holds `deputy_head`. When: They request attendance, lessons, students or files of School B by any path, including guessed identifiers. | No School B row or file is returned. The response is the same as for a record that does not exist. | SQL | T2 | R1 |
| AT-002 (source test) | FR-USR-004, BR-007 | Given: Asha is `class_teacher` of Form II A. When: She opens attendance of Form II B, including by editing the request. | The form is not offered, and a direct write is rejected by the database. | SQL + E2E | T3 | R1 |
| AT-003 (source test) | FR-ATT-002, BR-006 | Given: Form II A roll has 22 F and 18 M. When: Asha marks 20 F present, 1 F sick, 1 F truant, and 18 M present, then saves. | Totals show F 22 = 20 present + 1 truant + 1 sick + 0 permitted and M 18 = 18 present, derived from the marks. The form starts with every student on the roll marked present, so the protection against a skipped student is the roll check: a set that does not equal the roll of the day is refused at submission. No way exists to save a total that differs from the roll, and a direct write with mismatching counts is rejected. | SQL | T3 | R1 |
| AT-004 (source test) | FR-ATT-009 | Given: A Form II A record is `Submitted`, not yet approved. When: `head_teacher` opens attendance reports for the day. | Head sees "1 stream pending" without figures. `deputy_head` sees the figures. After approval Head sees the figures. While the record is pending the head reads it only from the moment the head's level opens (AT-087). | SQL + E2E | T4 | R1 |
| AT-005 (source test) | FR-LES-007, FR-LES-009, BR-007 | Given: School mode is `academic_office`. Juma is `subject_teacher` only. When: He tries to create a lesson record. | The create action is not available and a direct write is rejected. He can still open "My information". With mode `both` the same action succeeds for his own periods only. | SQL + E2E | T7 | R1 |
| AT-006 (source test) | FR-RPT-001, FR-LES-006 | Given: Period 3 of Form II A ended at 10:20. No lesson record exists. When: The evening report runs. | The period appears under "Not entered" (Haijajazwa) for Juma, not under "Not taught". | E2E + Job | none yet | R1 |
| AT-007 | FR-USR-002, FR-USR-003, BR-002 | Given: A user has job title "Headmaster" and no role. When: They open admin screens. | Access is denied. Assigning `school_admin` grants access, removing it revokes access on the next request. | E2E | T12 partial | R1 |
| AT-008 | FR-USR-003, BR-003 | Given: One membership holds `class_teacher` for Form II A and `assistant_discipline`. When: They open their menu. | Both sets of screens show. Their own submitted attendance is not reviewable by them (AT-024). | E2E | T4 partial | R1 |
| AT-009 | FR-USR-007, BR-008 | Given: A school has one `school_admin`. When: Someone tries to remove that role or suspend that account. | The action is refused with a message. | SQL | T12.12 | R1 |
| AT-010 | FR-USR-009, BR-039 | Given: A teacher leaves the school mid-term. When: `school_admin` deactivates the membership. | Sign-in is blocked, roles end, and historic lesson records still show the teacher's name. | SQL + E2E | T15.13, T15.14 | R1 |

### Accounts and authentication

| ID | Covers | Steps | Expected | Level | Suite evidence today | Rel |
|----|--------|-------|----------|-------|----------------------|-----|
| AT-011 | FR-AUT-001, FR-AUT-004, BR-037 | Given: A new account has a temporary password. When: The user signs in with phone or email and the temporary password. | They must set a new password that meets the policy before any other screen. | SQL + E2E | T12.1 to T12.5 | R1 |
| AT-012 | FR-AUT-002, BR-038 | Given: A user has forgotten the password and has a registered phone. When: They request a reset. | A one-time code arrives. A correct code allows a new password once. An expired or reused code fails. | E2E | real identity provider only | R1 |
| AT-013 | FR-AUT-003 | Given: A user is signed in. When: `school_admin` suspends the account. | Within 5 minutes the session is refused, and sign-in fails. Reactivation restores access. | E2E | real identity provider only | R1 |
| AT-014 | FR-AUT-005 | Given: `school_admin` has no second factor enrolled. When: They sign in. | They must enrol an authenticator app before proceeding. | SQL + E2E | T12.7, T12.8 | R1 |
| AT-015 | FR-AUT-008, FR-SCH-001 | Given: Public sign-up is disabled. When: Anyone calls the sign-up endpoint. | The call is rejected. `platform_admin` can create School A and invite its first `school_admin`. | SQL + E2E | T12.14 to T12.16 | R1 |
| AT-016 | FR-SCH-002 | Given: `school_admin` saves the profile. When: Timezone is not set. | The default Africa/Dar_es_Salaam applies and "today" for the school uses it. | SQL | T15.8 | R1 |

### Structure

| ID | Covers | Steps | Expected | Level | Suite evidence today | Rel |
|----|--------|-------|----------|-------|----------------------|-----|
| AT-017 | FR-ORG-001, FR-ORG-002 | Given: No term is current. When: `school_admin` creates Year 2027 with Term 1 (from 5 Jan) and Term 2. | Exactly one term is current by date. Overlapping term dates are refused. | SQL + E2E | T15.6, T15.7 | R1 |
| AT-018 | FR-ORG-003, FR-ORG-004 | Given: A subject Physics for Form II. When: `chief_academic` imports topics from CSV. | Topics and subtopics are stored in order. Invalid rows are reported with line numbers, valid rows load. | E2E | none | R1 |
| AT-019 | FR-ORG-005 | Given: Juma teaches Form II A period 3 on Monday. When: Someone adds Juma to Form II B period 3 on Monday. | The clash is shown and the save is refused. | SQL | T15.4, T15.5 | R1 |
| AT-020 | FR-ORG-006, FR-ORG-007 | Given: A duty roster and a holiday on 26 April. When: The holiday date arrives. | No attendance or lessons are expected. Evening report lists nothing as "Not entered" for that day. | E2E + Job | none | R1 |
| AT-021 | FR-STU-001, FR-STU-002, BR-017 | Given: Student S1 is enrolled in Form I A in 2026. When: The next year they are enrolled in Form II A. | Both enrolments are kept. The enrolled figure for a 2026 date uses Form I A. A second active enrolment is refused. | SQL | T15.1 to T15.3 | R1 |
| AT-022 | FR-STU-005, BR-012 | Given: Juma is `subject_teacher` for Form II A. When: He requests the absentee list of Form II A. | Denied. Names are visible only to roles listed in the matrix. | SQL + E2E | T3 partial | R1 |

### Attendance

| ID | Covers | Steps | Expected | Level | Suite evidence today | Rel |
|----|--------|-------|----------|-------|----------------------|-----|
| AT-023 | FR-ATT-001, FR-ATT-012 | Given: A school day, Form II A. When: Asha opens the form. | All 40 students default to present. Each can be set to truant, permitted or sick. On a holiday the form is not offered. | E2E | T3 partial | R1 |
| AT-024 | FR-ATT-003, BR-004, BR-005 | Given: Asha is also `assistant_discipline`. She submits Form II A. When: She opens the review queue. | Her own record is not reviewable by her. Senior discipline can approve. The reviewer has no edit control for figures. | SQL | T4 | R1 |
| AT-025 | FR-ATT-003, BR-005 | Given: A `Submitted` record. When: The reviewer returns it with reason of 5 characters. | Refused. With 10 or more characters it becomes `Returned` and Asha is notified. | SQL | T4 | R1 |
| AT-026 | FR-ATT-004, FR-STF-005, BR-028 | Given: `senior_discipline` did not record any staff attendance for today. The record was submitted 4 school hours ago, unreviewed. When: `assistant_discipline` opens the queue. | The item is eligible by timeout. Approval stores "level 2, timeout". No step needed the senior's data. | SQL | T6 | R1 |
| AT-027 | FR-USR-006, FR-ATT-004 | Given: `senior_discipline` delegated to `assistant_discipline` for Monday. When: An attendance record is submitted on Monday 07:50. | `assistant_discipline` can review at once. On Tuesday the delegation no longer applies. | SQL | T6 | R1 |
| AT-028 | FR-ATT-004, BR-029 | Given: Two fallback reviewers open the same item. When: Both press approve. | One succeeds. The other sees "already reviewed". | SQL | T4 | R1 |
| AT-029 | FR-ATT-004, BR-030 | Given: No level 1 to 3 reviewer acts within 2 school days (16 school hours at the default opening hours). When: `head_teacher` opens the record and approves. | The head can read the submitted marks. A comment is required, the approval is flagged "override" and appears in the audit log. | SQL | T6.13 to T6.17 | R1 |
| AT-030 | FR-ATT-005, BR-033 | Given: 5 school days of approved records for Form II A. When: A weekly report is produced. | It shows student-days and average attendance per sex, and states "5 school days". | E2E | none | R1 |
| AT-031 | FR-ATT-006 | Given: Form II A has 3 truants. When: `senior_discipline` opens absentees. | Names and statuses are listed. Reasons are categories. No field accepts a diagnosis. | E2E | T3 partial | R1 |
| AT-032 | FR-ATT-008 | Given: Three of twelve streams have not submitted by 09:30. When: `senior_discipline` opens the dashboard. | Exactly those three streams are listed as not submitted. | E2E | none | R1 |
| AT-033 | FR-ATT-010, BR-009 | Given: Form II A record is `Approved`. When: Asha requests a correction with reason. | A revision is created. Reports keep the approved figures with a "revision pending" badge until it is approved. | SQL | T5 | R1 |
| AT-034 | FR-ATT-013, BR-014 | Given: No record exists for Form II C today after the cut-off. When: A daily school report is generated. | Form II C shows "Not entered", not zero absent. | E2E | none | R1 |

### Staff attendance

| ID | Covers | Steps | Expected | Level | Suite evidence today | Rel |
|----|--------|-------|----------|-------|----------------------|-----|
| AT-035 | FR-STF-001, FR-STF-004 | Given: A school of 40 active staff, 25 with `subject_teacher` and 15 without any role. When: `senior_discipline` opens staff attendance. | All 40 are listed. | SQL + E2E | T10 | R1 |
| AT-036 | FR-STF-002 | Given: `senior_discipline` opens staff attendance. When: They try to mark themselves. | The action is refused. Another discipline master or `deputy_head` can record it (a school with one discipline master relies on `deputy_head`). | SQL | T10.2, T10.15 to T10.18 | R1 |

### Lessons

| ID | Covers | Steps | Expected | Level | Suite evidence today | Rel |
|----|--------|-------|----------|-------|----------------------|-----|
| AT-037 | FR-LES-001, FR-LES-002 | Given: Juma has 3 periods today. When: He opens "Today". | Exactly his 3 periods show. Each can be saved as taught (topic from syllabus) or not taught (category and note). | SQL + E2E | T7 | R1 |
| AT-038 | FR-LES-003, BR-015 | Given: A taught period has no exercise. When: Juma submits. | Submission succeeds and the compliance report lists the missing exercise. | E2E | T7 partial | R1 |
| AT-039 | FR-LES-004 | Given: A plan exists for Physics Form II this term. When: Juma records a lesson. | He can link the plan. Without one the record shows "No plan". | SQL + E2E | T7 partial | R1 |
| AT-040 | FR-LES-005, BR-004 | Given: Assistant academic keys a record for Juma. When: `chief_academic` reviews. | Approve and return work, no edit of content. If the Chief entered and taught it, `deputy_head` is the reviewer, not the Chief. | SQL | T7 | R1 |
| AT-041 | FR-LES-006, BR-013, BR-014 | Given: Six timetable periods in different states. When: The status view is opened. | Each shows its own label from [state-machines.md section 6](../02-requirements/state-machines.md#6-what-the-user-sees-for-a-timetable-period-display-semantics) and no two states share a label or colour. | E2E | none | R1 |
| AT-042 | FR-LES-008, BR-009 | Given: An approved taught record. When: Juma edits the topic. | A revision is created and the approved version stays in reports until the revision is approved. | SQL | T7 | R1 |
| AT-043 | FR-LES-012, BR-034 | Given: A subject has 20 subtopics, 8 with an approved taught record. When: Topic coverage is run. | It shows 40 percent with the list of untaught subtopics. | E2E | none | R1 |

### Documents

| ID | Covers | Steps | Expected | Level | Suite evidence today | Rel |
|----|--------|-------|----------|-------|----------------------|-----|
| AT-044 | FR-DOC-001, FR-DOC-004 | Given: Juma uploads a 4 MB PDF. When: A colleague without a role for it tries the file link. | The author and reviewers see it. Others receive 403. A 12 MB file or an executable is refused. | SQL + E2E | T9 | R1 |
| AT-045 | FR-DOC-002, FR-DOC-003 | Given: A submitted plan. When: `chief_academic` returns it with reason, then Juma resubmits and it is approved. | States follow `Draft`, `Submitted`, `Returned`, `Submitted`, `Approved`. A paper-only flag is set only by `chief_academic`. | SQL | T9 | R1 |

### Missed lessons

| ID | Covers | Steps | Expected | Level | Suite evidence today | Rel |
|----|--------|-------|----------|-------|----------------------|-----|
| AT-046 | FR-FUP-001 | Given: A lesson record is approved as not taught. When: The approval happens. | One follow-up case exists in `Recorded`. A second approval event for the same period creates no duplicate. | SQL | T8 | R1 |
| AT-047 | FR-FUP-002, FR-FUP-003, BR-021 | Given: A case is `Recorded`. When: `assistant_academic` records a verbal explanation and a promise for next Friday 14:00. | The case becomes `Promised`. A promise in the past is refused. | SQL | T8 | R1 |
| AT-048 | FR-FUP-007, BR-021 | Given: The promised time has passed with no report. When: The clock passes it. | The case shows red "Overdue" on dashboards and in the evening report. The stored state is still `Promised`. | SQL + E2E | T8 | R1 |
| AT-049 | FR-FUP-004, FR-FUP-005, BR-020 | Given: Juma reports a make-up lesson. When: `assistant_academic` confirms. | Allowed because Juma's report exists. The case becomes `Compensated`. Without Juma's report the same confirmation by `assistant_academic` is refused. | SQL | T8, T17 | R1 |
| AT-050 | FR-FUP-005, BR-020 | Given: Juma has no working account. When: `chief_academic` confirms with a reason. | Allowed and flagged "confirmed without teacher report". | SQL | T17 | R1 |
| AT-051 | FR-FUP-010, BR-023 | Given: A case is `Compensated`. When: The original day is viewed. | The period still reads "Not taught" with a "compensated on 12 Mar" badge. The teacher's report shows both "taught on schedule" and "delivered including make-up". | SQL + E2E | T8 | R1 |
| AT-052 | FR-FUP-006, BR-026 | Given: A case is `Compensated`. When: `head_teacher` adds a comment and closes it. | State is `Closed`. Further edits are refused. Head cannot close an `Overdue` case that has no make-up. | SQL | T8 | R1 |

### Reports, audit, notifications, privacy

| ID | Covers | Steps | Expected | Level | Suite evidence today | Rel |
|----|--------|-------|----------|-------|----------------------|-----|
| AT-053 | FR-RPT-001 | Given: Report time is 16:30. When: The time passes. | Listed users receive it in the app. It groups items by teacher under Not entered, Draft, Returned, Pending long, Not taught (open), Overdue. | Job + E2E | none | R1 |
| AT-054 | FR-RPT-002, FR-RPT-003, FR-RPT-004, FR-RPT-007, BR-032 | Given: Approved, pending and returned records exist. When: Any report is generated. | Only approved data is in totals. Pending and returned counts appear in a separate labelled line. | E2E | none | R1 |
| AT-055 | FR-RPT-006, BR-018 | Given: A test school has data 4 academic years old. When: The retention job runs. | Detail older than the window is archived and names removed from attendance detail. Aggregates remain. | SQL | T16 | R1 |
| AT-056 | FR-AUD-001, NFR-PRI-006 | Given: A role is changed and an attendance record is approved by fallback. When: The audit log is read. | Both events appear with actor, time, type and IDs. No student name or free text appears. | SQL | T13 | R1 |
| AT-057 | FR-NTF-001 | Given: A record is returned. When: The author opens the app. | A notification shows with the reason link. | SQL + E2E | T11.9 | R1 |
| AT-058 | FR-ANN-001, FR-ANN-002 | Given: Current `duty_teacher` is Juma. When: He posts an announcement to all staff and files the conduct report. | Both save. Next week, when he is off duty, he cannot post. | SQL | T11 | R1 |
| AT-059 | FR-PRV-001, FR-PRV-002 | Given: A first sign-in. When: The user signs in. | A privacy notice is shown in the chosen language and acceptance is recorded. No field for diagnosis exists anywhere. | E2E | none | R1 |

## 3. New functional tests AT-060 to AT-094

| ID | Covers | Steps | Expected | Level | Suite evidence today | Rel |
|----|--------|-------|----------|-------|----------------------|-----|
| AT-060 | FR-STU-003 | Given: A CSV of 120 students with 3 duplicate admission numbers and 2 rows with a missing name. When: `school_admin` uploads it. | A preview lists 115 valid rows and 5 errors with line numbers. Confirming loads the valid rows only. A second upload of the same file creates no duplicates. | E2E | none yet | R1 |
| AT-061 | FR-ATT-011, OQ-025 | Given: `backdate_days` is 3 and Tuesday is a school day. When: Asha enters Form II A for Friday of last week, and then for yesterday. | Yesterday is accepted. The older date is refused with a message that `deputy_head` approval is needed. (The approval path is open, OQ-025. Until decided the test expects the refusal.) | SQL + E2E | partial in draft suite | R1 |
| AT-062 | FR-STF-003 | Given: A staff attendance day submitted by `senior_discipline`. When: `deputy_head` reviews, and then `head_teacher` tries first in a second case. | `deputy_head` approves. `head_teacher` must wait (fallback level), and reads approved rows only. | SQL | partial in draft suite | R1 |
| AT-063 | FR-LES-010 | Given: `backdate_days` is 3. When: Juma records a lesson for a period of 2 school days ago. | The record is accepted and marked late. Older than the limit is refused. | SQL + E2E | partial in draft suite | R1 |
| AT-064 | FR-DOC-005 | Given: Physics Form II has 20 taught lessons this term, 6 of them without an approved plan, and Chemistry has no approved scheme of work. When: `chief_academic` opens the compliance view. | 6 lessons are listed under no approved plan and Chemistry under no scheme of work. Counts match the database. | E2E | none yet | R1 |
| AT-065 | FR-FUP-008 | Given: A case is `Promised` and the date falls on a public holiday. When: `chief_academic` waives the make-up with a reason, and `deputy_head` acknowledges. | The case is waived with both names in history. A waive without a reason, or without `deputy_head` acknowledgement, is refused. | SQL | partial in draft suite | R1 |
| AT-066 | FR-FUP-009 | Given: The reschedule limit is 2. When: A third reschedule is requested. | It needs `deputy_head` approval. All earlier promises stay in history. | SQL | partial in draft suite | R1 |
| AT-067 | FR-RPT-008 | Given: Any report is generated. When: The header is read. | It states date range, generated time, data cut-off and filters. The same parameters give the same figures when run again with the same cut-off. | E2E | none yet | R1 |
| AT-068 | FR-AUD-002 | Given: The audit log holds role changes and overrides. When: `school_admin` searches by date, actor and event type. | Matching rows only. A `class_teacher` sees no audit screen. | E2E | none yet | R1 |
| AT-069 | FR-ORG-008, FR-STU-004 | Given: Term 2 ends and a new year starts. When: `school_admin` runs rollover and promotion with one repeater and one transfer-out. | The timetable copy is a draft. Students move to the next form, the repeater stays, the transfer-out is closed. No history is deleted. | E2E | none yet | R2 |
| AT-070 | FR-USR-005 | Given: A person is a member of School A and School B. When: They switch school. | Every screen shows only the chosen school. Roles are independent. A token from one school cannot read the other (see AT-001). | SQL + E2E | partial in draft suite | R2 |
| AT-071 | FR-AUT-006, FR-AUT-007 | Given: `head_teacher` has no second factor. A user fails sign-in 6 times in 15 minutes. When: Each signs in. | The head must enrol a second factor. The sixth failure is delayed. The device list shows and revokes sessions. | E2E | none yet | R2 |
| AT-072 | FR-SCH-004, FR-SCH-005, FR-SCH-006 | Given: A school asks to leave. `platform_admin` needs to help with a fault. When: The school exports, then `school_admin` grants a read-only support grant, then the school status is set to suspended. | The export has all data in CSV and PDF. The grant is time-boxed, read-only and logged. The suspended school cannot sign in. `platform_admin` has no content access without a grant. | SQL + E2E | partial in draft suite | R2 |
| AT-073 | FR-PRV-003, FR-PRV-004 | Given: A student record is the subject of a deletion request. A user exports names. When: The operator runs the documented procedure. The export is downloaded. | The student is pseudonymised across all tables, an audit entry lists tables touched. The export file is watermarked with user and date and the export is logged. | Job + Manual | none yet | R2 |
| AT-074 | FR-DOC-007 | Given: A file named .pdf that is really an executable. When: Juma uploads it. | The magic-byte check refuses it. A valid PDF passes. | E2E | none yet | R2 |
| AT-075 | FR-RPT-005 | Given: A weekly report with 6 layouts. When: The user downloads a PDF and merges three reports. | Fonts render Kiswahili and English characters. The merged PDF has the three reports in order and page numbers. Size is below the limit in the performance plan. | E2E | none yet | R2 |
| AT-076 | FR-NTF-002 | Given: A device token is registered and a record is returned. When: The return is saved. | A push arrives with generic text, no name, no reason. Tapping it opens the item. | E2E + Manual | none yet | R2 |
| AT-077 | FR-NTF-003, NFR-COS-002 | Given: SMS is on for a school with a monthly cap of 10. When: 11 critical events occur. | 10 SMS are sent, the 11th is blocked and shown as capped. SMS text carries no personal data. Default for a new school is off. | Job + E2E | none yet | R2 |
| AT-078 | FR-SYN-001, FR-SYN-002, NFR-OFF-001, NFR-OFF-002 | Given: The phone is offline. When: Asha saves a draft, restarts the phone, goes online. The first submit response is lost and the app retries. | The draft survives the restart. Exactly one submitted record exists. The retry returns the same result. | SQL + E2E | partial in draft suite | R2 |
| AT-079 | FR-SYN-003 | Given: A record for Form II A was submitted by another user while Asha was offline. When: Asha syncs her draft. | The conflict screen says it was already submitted by someone else, with discard or request revision. Nothing merges silently. | SQL + E2E | partial in draft suite | R2 |
| AT-080 | FR-SYN-004, NFR-OFF-003 | Given: Reference data was cached 20 days ago. When: The user opens the app offline, then signs out. | The cache age is shown. The cache of entries older than the purge window is removed. Sign-out wipes the cache. | E2E + Manual | none yet | R2 |
| AT-081 | FR-BOK-001, FR-BOK-002 | Given: Form II has 90 students, target 1 book per student, Physics has 70 usable and 5 damaged. When: The ratio report is opened, then the target changes to 3 students per book. | Required = ceil(90 / 1) = 90, shortfall = max(0, 90 - 70) = 20. With 3: required = 30, shortfall = 0. Damaged books are excluded. | Unit | none yet | R3 |
| AT-082 | FR-ORG-009, FR-LES-011 | Given: Juma is absent Monday period 3. When: `assistant_academic` proposes cover by Sara and `chief_academic` accepts. Sara records the lesson. | The base timetable is unchanged. The record shows Juma as timetabled and Sara as teacher. (Storage for covers is OQ-028.) | E2E | none yet | R2 |
| AT-083 | FR-ATT-007 | Given: A student was truant 3 days. When: `senior_discipline` records contact made, outcome and next action date. | The entry saves for a student who was absent in an approved session, and is refused for a present student or an unapproved session. No field accepts health detail. Discipline masters write, `deputy_head`, `head_teacher` and the class teacher of the stream read. | SQL + E2E | T19.1 to T19.14 (screens: none yet) | R2 |
| AT-084 | FR-USR-008 | Given: A staff CSV of 30 rows with 2 invalid phone numbers. When: `school_admin` uploads it. | Preview with errors. Valid rows create accounts with temporary passwords. | E2E | none yet | R2 |
| AT-085 | FR-ANN-003 | Given: An announcement with an expiry of tomorrow. When: Tomorrow passes. | It disappears from lists. The author sees the read count. | E2E | none yet | R3 |
| AT-086 | FR-DOC-006 | Given: A structured lesson plan form exists. When: Juma fills and submits it. | It becomes a document version and follows the same review. | E2E | none yet | R3 |
| AT-087 | FR-ATT-004, FR-ATT-009, BR-030 | Given: Form II A is submitted and waits, and the head's level is not open. When: `head_teacher` opens the record, first now and then after the level 4 deadline has passed (or when every reviewer below is excluded). | Now: the row and its status only, no marks and no figures (AT-004). Once the level is open: the submitted marks are readable and the override needs a comment. Lesson records and staff attendance follow the same rule. | SQL + E2E | T4.19, T6.13a, T6.15a, T6.15b, T10.11, T10.19 | R1 |
| AT-088 | FR-LES-008, FR-ATT-009 | Given: An approved lesson record has a revision waiting (a new note and a reason). When: `head_teacher` opens the lesson list. | The head sees neither the pending note nor the reason. The record is visible again when it is approved, or when the head's level opens. | SQL | T7.41, T7.41a | R1 |
| AT-089 | FR-USR-007 | Given: A school has one `school_admin`, a head and a deputy. When: The administrator tries to give their own membership `deputy_head`, and then gives `assistant_discipline` to another member. | The first is refused by the database. The second succeeds, the head and the deputy are notified and the audit log has the entry. | SQL + E2E | T12.13a to T12.13e | R1 |
| AT-090 | FR-SCH-005 | Given: A `school_admin` issues a support grant for `streams`, `holidays` and `attendance_summaries` to a platform staff member, and tries one for a school member and one naming `students`. When: The supporter reads before and after `head_teacher` confirms, with and without two-factor, and tries students, marks, staff attendance and writes. | The two bad grants are refused. Before confirmation, without two-factor, after expiry or revocation, or after losing the platform role, nothing is readable. After confirmation only the named tables are readable. Student names, marks and staff rows never are, and writes fail. | SQL | T14.1 to T14.17 | R2 |
| AT-091 | FR-ATT-004, OQ-026 | Given: Attendance submitted on Friday at 14:00 with default opening hours and no reviewer acting. When: Eligibility is checked on Saturday, Sunday and Monday at 09:00 and 14:00, and again with a Monday holiday. | Level 2 opens Monday 09:00 and level 3 Monday 14:00, never on the weekend. Lesson records reach level 2 on Monday 14:00 and staff attendance reaches the head then. A holiday moves each by one school day. | SQL | T18.1 to T18.6, T18.13 to T18.18 | R1 |
| AT-092 | FR-FUP-005, FR-FUP-008 | Given: A case is promised and overdue for a teacher who has left, and another case concerns the chief's own missed lesson. When: `chief_academic` and `deputy_head` waive the first. The chief tries to waive the second. `deputy_head` tries to confirm a make-up while the chief is available, and again after the chief has declared unavailability. | The first ends `Waived` (never `Compensated`) and the head can close it. The second is refused. The deputy is refused while the chief is available and succeeds afterwards. | SQL | T20.3 to T20.12 | R1 |
| AT-093 | FR-STF-001, FR-STF-002 | Given: A school has one discipline master. When: `deputy_head` enters and submits the discipline master's attendance, and tries one for a teacher. `school_admin` opens staff attendance. | The discipline master's row is saved and goes to `head_teacher` (the deputy is its author). The teacher's row is refused. `school_admin` sees daily counts and no rows or reasons. | SQL + E2E | T10.15 to T10.23 | R1 |
| AT-094 | FR-ORG-007, BR-011 | Given: A school sets `working_days` to Monday to Saturday. When: Asha opens attendance for a Saturday in term, and for a Sunday. | Saturday is offered and Sunday is refused. Review deadlines count Saturday school hours. | SQL + E2E | T18.7 to T18.9 for the calendar and the deadline. The Saturday attendance form is not yet in the suite | R1 |

## 3a. Student register tests AT-121 to AT-146

Evidence names the checks T21.1 to T21.97 of [rls-tests.sql](../04-data/rls-tests.sql) (section 21, student entity) and earlier checks where they apply. "Gap" marks a scenario of the AT that the suite does not check yet.

| ID | Covers | Steps | Expected | Level | Suite evidence today | Rel |
|----|--------|-------|----------|-------|----------------------|-----|
| AT-121 | FR-STU-001, BR-040, BR-016 | Given: `school_admin` adds a student with first name "Neema", middle name "Hassan", last name "Mtui", sex F and no date of birth. When: They save, then try to write the full name directly and to set the status to `transferred`. | The full name reads "Neema Hassan Mtui", built from the parts. A direct write of the full name or of the status is refused by the database. Sex accepts only M or F. The date of birth stays empty. | SQL + E2E | T21.1, T21.40, T21.41 | R1 |
| AT-122 | FR-STU-002, BR-048, BR-017 | Given: Student S1 is enrolled in Form I A from 05-01-2025 and in Form II A from 05-01-2026, and Term 1 of 2026 runs from 05-01 to 27-03. When: The enrolment terms of S1 are read, and a second enrolment overlapping the first is attempted. | Each enrolment shows its form (from the level of its stream) and its term (from the dates). No term or form is typed. The overlapping enrolment is refused. | SQL | T21.47, T21.48 | R1 |
| AT-123 | FR-STU-006, BR-042, BR-037 | Given: `school_admin` records a guardian for student S1. When: They enter the phone "0712 000 111", then "+255712000111", then mark a second guardian as primary while the first is primary, then enter a consent form number without a date, then link a guardian of School B. | The first phone is refused because E.164 is required. The second is saved. The second primary is refused while the first is active. The consent number without a date is refused. The guardian of School B cannot be linked to the student of School A. | SQL | T21.21 to T21.25 | R1 |
| AT-124 | FR-STU-007, FR-STU-005 | Given: School A has guardians of students in Form II A (class teacher Asha) and Form II B (another class teacher), and Juma is `subject_teacher` in Form II A. When: `school_admin`, a discipline master, Asha, the Form II B class teacher, Juma, `chief_academic` and `storekeeper` each open the guardians. | `school_admin`, `head_teacher`, `deputy_head` and the discipline masters read every guardian of the school. Asha reads only the guardians of students on the roll of Form II A, and the Form II B class teacher only those of Form II B. Juma reads none, although he teaches in Form II A. `chief_academic`, `assistant_academic` and `storekeeper` read none. | SQL + E2E | T21.12 to T21.18, T21.87b, T21.88b, T21.89b, T21.90c (`head_teacher`, `deputy_head`, `chief_academic` and a duty teacher) | R1 |
| AT-125 | FR-STU-007, BR-042 | Given: Asha is class teacher of Form II A and reads the guardian of student S1. When: Asha tries to add a guardian and to change a phone number. Later `school_admin` records the transfer out of S1. | Both writes are refused. After the transfer out S1 is no longer on the roll, and Asha no longer reads that guardian. | SQL | T21.19, T21.20, T21.34 | R1 |
| AT-126 | FR-STU-005, FR-STU-001, BR-001 | Given: School A has Form II A (class teacher Asha, subject teacher Juma), Form II B with its own class teacher, and a `duty_teacher` without another role. When: Each of them opens the student list. | Asha and Juma read only the students of Form II A. The Form II B class teacher reads none of Form II A. The `duty_teacher` without another role and the `storekeeper` read no student. | SQL + E2E | T2.8, T3.23, T3.28, T21.8 to T21.11, T21.87 to T21.90d (head, deputy, chief academic, duty teacher and storekeeper) | R1 |
| AT-127 | FR-STU-004, BR-040, BR-041 | Given: An active student has an open enrolment in Form I A. When: `school_admin` records, in order, promoted (05-12-2025), transfer out to "Bahari Secondary" (13-03-2026) and readmitted, then adds an enrolment with reason `readmission`. | After the transfer out the status is Transferred and the enrolment ended on 13-03-2026. Readmitted makes the status Active and does not reopen the roll. The enrolment with reason `readmission` puts the student back on the roll. The timeline lists admission, promotion, transfer out and readmission. The audit entries hold the kind and the states and no name. | SQL | T21.26, T21.31, T21.32, T21.36, T21.36b, T21.37, T21.46 | R1 |
| AT-128 | FR-STU-004, BR-041 | Given: One student is active and another is transferred. When: `school_admin` tries readmitted for the active student, a second admission, promoted for the transferred student, an event dated tomorrow, an event dated before the last event, and a discontinuation without a reason. | Each attempt is refused with its own message (illegal transition, future event, event out of order, reason required). The students are unchanged. | SQL | T21.27 to T21.30, T21.33, T21.35, T21.35b | R1 |
| AT-129 | FR-STU-004, BR-040 | Given: A student has recorded events. When: `school_admin` tries to update an event, delete an event, write the status, and create a student with no first event. A `class_teacher` tries to record an event. | Every attempt is refused. A new student is saved only as `active` with an admission or transfer-in event. Only `school_admin` records events. | SQL | T21.2, T21.3, T21.38 to T21.42 | R1 |
| AT-130 | FR-STU-008, FR-STU-005 | Given: Student S1 of Form II A has events and enrolments. When: `school_admin`, `head_teacher`, `deputy_head`, Asha (class teacher), a discipline master and Juma (subject teacher) open the timeline of S1. | The first four read the events with their reasons. The discipline master and Juma read the enrolments and no events. | SQL + E2E | T21.43 to T21.45, T21.87c, T21.88c, T21.89c | R1 |
| AT-131 | FR-STU-003, FR-STU-014, FR-STU-006 | Given: A file of 42 rows for Form II A has 3 admission numbers that already exist, 2 rows with a missing name or a sex other than M or F, and 1 row with the same name and date of birth as a student with another admission number. When: `school_admin` previews the file, accepts the defaults (skip duplicates, import the possible duplicate) and confirms, then uploads the same file again. | The preview shows 36 new, 3 duplicate, 1 possible duplicate and 2 errors, with line numbers. Confirming loads 37 students, each with an admission event and an enrolment, and the guardians of the rows that have them. The second upload finds every admission number present and creates nothing. The file is not stored on the server. | E2E | none yet (T21.3 proves the first-event rule) | R1 |
| AT-132 | FR-STU-010, BR-043, BR-045 | Given: Students D-01 to D-05 have 40 approved school days and the default thresholds. When: The measures are read. | D-01 has a streak of 4 and the flags consecutive absence and declining trend. D-02 has 100.0 and no flag. D-03 has 8 unexcused Mondays (weekday 1, share 100) and the flag truancy pattern, with a term rate of 80.0 that is not below the floor. D-04 has a rate of 75.0 and the flag low rate. D-05 has 70.0 against 100.0 before, a drop of 30.0, and the flag declining trend. | SQL | T21.49 to T21.54 | R1 |
| AT-133 | FR-STU-009, BR-043, BR-009 | Given: Student S1 has a day in a submitted session that no reviewer has approved, and a day in an approved session whose revision waits. When: `deputy_head` opens the attendance history and the derived card of S1. | Only approved marks are listed and counted. The submitted day is absent. The figures of the last approved revision stay in force while the revision waits. | SQL + E2E | T21.91 to T21.94: three submitted days and a revising revision that no one approved are excluded, and count once approved. Approved days: T21.49 to T21.54 | R1 |
| AT-134 | FR-STU-010, BR-043, BR-047 | Given: The draft schema is built. When: The student attendance status values, the materialized views, the columns of the base tables and the text of the views are listed. | The status has four values and no `late`. No materialized view exists and no measure column exists in a base table. The views name the settings columns and contain no threshold number. | SQL | T21.5, T21.6, T21.7 | R1 |
| AT-135 | FR-STU-011, BR-046 | Given: School A has four flagged students, one of whom is D-03. When: `deputy_head` opens the at-risk list, then `school_admin` records the transfer out of D-03, then the list is opened again. | The first list has four students with their reasons. The second has three: a student who left is not listed. The marks of D-03 stay readable for the live window. | SQL + E2E | T21.55, T21.83, T21.84 | R1 |
| AT-136 | FR-STU-011, FR-STU-010, BR-043 | Given: School A has flags in stream D and in other streams, and School B has one flag. When: `deputy_head`, `head_teacher`, the class teacher of stream D, the class teacher of another stream, a subject teacher, `chief_academic` and the admin of School B open the at-risk list and the term rates. | `deputy_head` and `head_teacher` read the four flags of School A. The class teacher of stream D reads the flags of the own stream. The other class teacher, the subject teacher and `chief_academic` read none. School B reads only its own flag and School A reads none of School B. | SQL + E2E | T21.55 to T21.62 | R1 |
| AT-137 | FR-STU-012, BR-046 | Given: A student has a flag and the class teacher of the stream reads it. When: The class teacher dismisses it with a reason of 5 characters, then with a real reason. A subject teacher tries to dismiss. Later an absence is approved for that student. | The short reason is refused. The real reason is saved with the date set by the database, and the flag shows as dismissed while the other flags do not. The subject teacher cannot dismiss, and another class teacher cannot read the dismissal. The flag returns in the list after the later absence is approved. | SQL + E2E | T21.76 to T21.80, T21.95 to T21.97. The dismissal is moved back a day to simulate the later absence, because a session cannot be dated in the future (`future_day`). The full screen path stays E2E | R1 |
| AT-138 | FR-STU-013, BR-044 | Given: School A and School B both use the default of 3 consecutive absent days. When: `school_admin` of School A sets 5, then tries a value outside its range, a count above its window, and the settings of School B. `deputy_head` tries to change a threshold. | In School A the streak of 4 no longer raises the consecutive flag, and School B still flags its student. The out-of-range value, the count above the window, the change in School B and the change by `deputy_head` are refused. Each change is audited by field name. | SQL | T21.63 to T21.67, T21.70, T21.72 to T21.75 | R1 |
| AT-139 | FR-STU-013, BR-045 | Given: Student D-04 was permitted on the 10 oldest of 40 days, so the rate is 75.0 and flagged low. When: `school_admin` sets `rate_excludes_excused` to true, and later back to false. | The rate becomes 100.0 (30 of 30) and the low-rate flag goes. With the setting back to false the rate is 75.0 and the flag returns. | SQL | T21.68, T21.69, T21.71 | R1 |
| AT-140 | FR-PRV-003, NFR-PRI-010, BR-042 | Given: A student has two guardians, one of whom is also the guardian of a sibling, status events with a reason and another school name, and a flag dismissal. When: The operator runs the pseudonymisation of the student. | The name reads "Student" and a code, and the date of birth is cleared. The guardian links are deleted. The guardian without another child is deleted and the shared guardian stays. The events keep kind and dates and lose the reason and the other school name. The dismissal is deleted. The audit entry has no name. | SQL | T16.9, T21.85, T21.86 | R1 |
| AT-141 | FR-STU-007, FR-PRV-004 | Given: A school has guardians with phone numbers. When: The absentee list, the student roll and the attendance report are exported, and the at-risk list is opened. | No export contains a guardian phone number. Exports carry the watermark and are logged. The at-risk list offers no export. | E2E | none yet | R1 |
| AT-142 | NFR-PRI-009, BR-049 | Given: A school asks to import its real roll and the project runs on the free database plan. When: The stage gate checklist is checked before the import: paid plan with daily backups, the ADR-0006 gate, the signed processing agreement, a passed restore drill. | The import of real names is not allowed until every item has its evidence on file. Until then only synthetic names are loaded. A screenshot of the plan is kept. | Manual | Gate checklist in [pilot-plan.md](../06-delivery/pilot-plan.md) | R1 |
| AT-143 | NFR-PRI-007 | Given: A rehearsal scenario: a class list was shown to a user of another school (severity B1). When: The team runs the breach plan with a stopwatch. | The head teacher of each affected school is told within 24 hours of awareness, the decision on notice is taken with the lawyer within 48 hours, and the notice is drafted within 72 hours. Times are logged. The document says the limits are internal policy. | Drill | Rehearsal log ([breach-notification-policy.md](../08-operations/breach-notification-policy.md)) | R1 |
| AT-144 | NFR-AVA-006, NFR-AVA-007 | Given: A Stage 0 project with synthetic data and the scheduled dump to R2. When: The job runs for three days with one day skipped, the latest dump is restored to a fresh project, and the Stage 1 gate is checked. | Encrypted dumps appear in the private bucket, the alert fires when no dump succeeded in 30 hours, the restore works with a written result, and dumps older than 35 days are removed. The gate records the drill before any real data is loaded. | Job + Drill | none yet | R1 |
| AT-145 | NFR-PER-006, NFR-PER-007, NFR-SCL-003 | Given: A seeded school has 1,500 students, 250 marked days a year for 3 years (1,125,000 mark rows), and a roll file of 1,500 rows. When: The student list, the at-risk list, one derived card and the import are timed online. | The student list opens in 2 s or less, the at-risk list in 3 s or less, the card in 1 s or less, the preview in 10 s or less and the load in 60 s or less. A file of 2,001 rows is refused. | Measured | none yet ([performance-test-plan.md](performance-test-plan.md)) | R1 |
| AT-146 | FR-SCH-003, FR-STU-005, BR-001 | Given: Eight personas of School A and the admin of School B. When: Each persona reads the five new student tables and the five new student views. | School A personas read zero rows of School B. The admin of School B reads the rows of School B, so the check is not empty. | SQL | T21.81, T21.82 | R1 |

## 4. Quality attribute tests AT-101 to AT-120

| ID | Covers | Steps | Expected | Level | Suite evidence today | Rel |
|----|--------|-------|----------|-------|----------------------|-----|
| AT-101 | NFR-SEC-001 | Given: The public host. When: An automated TLS scan runs. | Grade A or better, HSTS present, TLS 1.2 or higher only. | Measured | none yet | R1 |
| AT-102 | NFR-SEC-003 | Given: The migrations are applied, and a later migration adds a function under a platform default that grants execute to `anon`. When: The SQL lint runs. | No definer function without a fixed empty search path, none executable by `public` or `anon`, none with a user ID argument, and no `private` function executable by `authenticated` outside the allow-list. The later migration fails. | SQL | T1.6 to T1.10, T1.14 to T1.18, section 22 of the schema | R1 |
| AT-103 | NFR-SEC-004 | Given: The build output. When: A secret scanner runs on the repository and the bundle. | No service key found. The bundle holds only the public anon key. | Measured | none yet | R1 |
| AT-104 | NFR-SEC-005, NFR-SEC-006 | Given: A new account. When: A 9 character password, a common password and a valid 10 character password are tried. Then 6 failed sign-ins in 15 minutes. | First two refused, third accepted. The sixth failure is delayed. | E2E | none yet | R1 |
| AT-105 | NFR-SEC-007 | Given: A stored plan file. When: A signed link is used at minute 9 and at minute 11, and the path is requested without a link. | Works at minute 9, fails at minute 11, 403 without a link. | E2E | none yet | R1 |
| AT-106 | NFR-SEC-010 | Given: A web session idle for 12 hours. A suspended user. When: The next requests are made. | The idle session is refused. The suspended user is refused within 5 minutes. | E2E | none yet | R2 |
| AT-107 | NFR-PER-001, NFR-PER-002 | Given: A mid-range Android phone on the throttled profile (400 kbit/s, 400 ms). When: The sign-in page loads 5 times cold and 5 times warm. | Median cold 8 s or less, warm 3 s or less. Bundle sizes within budget. | Measured | none yet | R1 |
| AT-108 | NFR-PER-003, NFR-PER-005 | Given: Form of 60 students on the 2 GB RAM, 360 px test device. When: The attendance form opens and submits. | Open in 2 s or less, submit in 3 s or less, no layout overflow. | Measured | none yet | R1 |
| AT-109 | NFR-PER-004 | Given: A seeded school of 1,500 students for a term. When: The term attendance report runs. | Returns in 5 s or less. | Measured | none yet | R1 |
| AT-110 | NFR-SCL-001, NFR-SCL-002 | Given: 20 schools seeded, 80 concurrent class teachers per school. When: All submit attendance within 30 minutes. Then the load doubles. | No failed submits, no pooler exhaustion, p95 within target, zero cross-tenant reads. | Measured | none yet | R2 |
| AT-111 | NFR-AVA-002, NFR-AVA-003 | Given: A daily provider backup, a weekly logical dump and a daily file copy exist. A file uploaded 20 hours ago and one changed 20 hours ago. When: A restore to a fresh project is done. | Data and files restored, the newest restored file is at most 24 hours old, RTO within 1 school day, written drill report. A missing provider backup raises the alert at 36 hours and starts an on-demand dump. | Drill | none yet | R1 |
| AT-112 | NFR-OPS-002 | Given: A release is deployed. When: A rollback is performed. | Previous front end serves within 15 minutes. Database stays compatible. | Drill | none yet | R2 |
| AT-113 | NFR-MNT-001, NFR-MNT-002 | Given: An empty database. When: All migrations are applied, twice in two separate databases. | No error. Same structure. No migration redefines an earlier object. | SQL | partial in draft suite | R1 |
| AT-114 | NFR-USE-001 | Given: The string files. When: The coverage check runs. | Every key has English and Kiswahili text. Every enumerated value has both labels. | Unit | none yet | R1 |
| AT-115 | NFR-USE-003 | Given: Five trained teachers. When: Each submits a stream and records a lesson. | Median 2 minutes or less and 1 minute or less. | Manual | none yet | R1 |
| AT-116 | NFR-USE-004 | Given: The ten main screens. When: An accessibility check runs. | Targets 44 px or larger, contrast 4.5 to 1 or better, labels for inputs, focus order logical. | Manual + Measured | none yet | R1 |
| AT-117 | NFR-PRI-005 | Given: Synthetic old data. When: The retention job runs twice. | Same result both times. Job log shows counts only. | SQL | partial in draft suite | R1 |
| AT-118 | NFR-PRI-006 | Given: Marker strings in names and reasons. When: Workflows run, then logs, audit and monitoring payloads are searched. | No marker found. | SQL + Measured | partial in draft suite | R1 |
| AT-119 | NFR-SEC-009 | Given: The release candidate. When: An external party runs the penetration test. | Report on file, no open high finding. | Manual | none yet | R2 |
| AT-120 | NFR-AVA-001, NFR-OPS-001 | Given: The production external probe and the error monitor. When: A month passes. A test error with a marker is raised. | Availability on school days 06:00 to 18:00 is measured against 99.5 percent. The error payload has no personal data. | Measured | none yet | R2 |

The suite evidence for the new tests is a judgment: rows with a SQL part say "partial in draft suite" because the related checks exist (for example T10 and T8) but the exact scenario, for example a limit or a function that the draft does not yet have, may not. Tests with no SQL part say "none yet".

## 5. Coverage of requirements

### 5.1 Must functional requirements

Every requirement with priority Must in [functional.md](../02-requirements/functional.md) is listed with its tests. The check is automatic: **81 of 81** Must requirements have at least one test (NFR-MNT-003).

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
| FR-USR-007 | AT-009, AT-089 |
| FR-USR-009 | AT-010 |
| FR-ORG-001 | AT-017 |
| FR-ORG-002 | AT-017 |
| FR-ORG-003 | AT-018 |
| FR-ORG-004 | AT-018 |
| FR-ORG-005 | AT-019 |
| FR-ORG-006 | AT-020 |
| FR-ORG-007 | AT-020, AT-094 |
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
| FR-ATT-004 | AT-026, AT-027, AT-028, AT-029, AT-087, AT-091 |
| FR-ATT-005 | AT-030 |
| FR-ATT-006 | AT-031 |
| FR-ATT-008 | AT-032 |
| FR-ATT-009 | AT-004, AT-087, AT-088 |
| FR-ATT-010 | AT-033 |
| FR-ATT-012 | AT-023 |
| FR-ATT-013 | AT-034 |
| FR-STF-001 | AT-035, AT-093 |
| FR-STF-002 | AT-036, AT-093 |
| FR-STF-004 | AT-035 |
| FR-STF-005 | AT-026 |
| FR-LES-001 | AT-037 |
| FR-LES-002 | AT-037 |
| FR-LES-003 | AT-038 |
| FR-LES-004 | AT-039 |
| FR-LES-005 | AT-040 |
| FR-LES-006 | AT-006, AT-041 |
| FR-LES-007 | AT-005 |
| FR-LES-008 | AT-042, AT-088 |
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
| FR-FUP-005 | AT-049, AT-050, AT-092 |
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

### 5.2 Should and Could functional requirements

| Requirement | Pri | Rel | Tests |
|-------------|-----|-----|-------|
| FR-AUT-006 | S | R2 | AT-071 |
| FR-AUT-007 | S | R2 | AT-071 |
| FR-SCH-004 | S | R2 | AT-072 |
| FR-SCH-005 | S | R2 | AT-072, AT-090 |
| FR-SCH-006 | S | R2 | AT-072 |
| FR-USR-005 | S | R2 | AT-070 |
| FR-USR-008 | C | R2 | AT-084 |
| FR-ORG-008 | S | R2 | AT-069 |
| FR-ORG-009 | S | R2 | AT-082 |
| FR-STU-010 | S | R1 | AT-132, AT-134, AT-136 |
| FR-STU-011 | S | R1 | AT-135, AT-136 |
| FR-STU-012 | S | R1 | AT-137 |
| FR-STU-013 | S | R1 | AT-138, AT-139 |
| FR-STU-014 | S | R1 | AT-131 |
| FR-ATT-007 | S | R2 | AT-083 |
| FR-ATT-011 | S | R1 | AT-061 |
| FR-STF-003 | S | R1 | AT-062 |
| FR-LES-010 | S | R1 | AT-063 |
| FR-LES-011 | S | R2 | AT-082 |
| FR-DOC-005 | S | R1 | AT-064 |
| FR-DOC-006 | C | R3 | AT-086 |
| FR-DOC-007 | S | R2 | AT-074 |
| FR-FUP-008 | S | R1 | AT-065, AT-092 |
| FR-FUP-009 | S | R1 | AT-066 |
| FR-ANN-003 | C | R3 | AT-085 |
| FR-RPT-005 | S | R2 | AT-075 |
| FR-RPT-008 | S | R1 | AT-067 |
| FR-AUD-002 | S | R1 | AT-068 |
| FR-NTF-002 | S | R2 | AT-076 |
| FR-NTF-003 | C | R2 | AT-077 |
| FR-SYN-001 | S | R2 | AT-078 |
| FR-SYN-002 | S | R2 | AT-078 |
| FR-SYN-003 | S | R2 | AT-079 |
| FR-SYN-004 | S | R2 | AT-080 |
| FR-BOK-001 | S | R3 | AT-081 |
| FR-BOK-002 | S | R3 | AT-081 |
| FR-PRV-003 | S | R2 | AT-073, AT-140 |
| FR-PRV-004 | S | R2 | AT-073, AT-141 |

Should and Could requirements without a test: none.

### 5.3 Non-functional requirements

Requirements without an automated or repeatable test are reviewed by a document or decision check, named in the last column.

| Requirement | Pri | Rel | Tests | Otherwise checked by |
|-------------|-----|-----|-------|---------------------|
| NFR-SEC-001 | M | R1 | AT-101 | - |
| NFR-SEC-002 | M | R1 | AT-001, AT-002 | - |
| NFR-SEC-003 | M | R1 | AT-102 | - |
| NFR-SEC-004 | M | R1 | AT-103 | - |
| NFR-SEC-005 | M | R1 | AT-104 | - |
| NFR-SEC-006 | M | R1 | AT-104 | - |
| NFR-SEC-007 | M | R1 | AT-105 | - |
| NFR-SEC-008 | S | R2 | - | CI dependency report |
| NFR-SEC-009 | M | R2 | AT-119 | - |
| NFR-SEC-010 | S | R2 | AT-106 | - |
| NFR-PRI-001 | M | R1 | - | Certificate on file ([legal-checklist.md](../06-delivery/legal-checklist.md) L-03) |
| NFR-PRI-002 | M | R1 | - | Field register review |
| NFR-PRI-003 | M | R1 | - | ADR-0006 and lawyer note (L-07) |
| NFR-PRI-004 | M | R1 | - | Signed agreement (L-06) |
| NFR-PRI-005 | M | R1 | AT-117 | - |
| NFR-PRI-006 | M | R1 | AT-056, AT-118 | - |
| NFR-PRI-007 | M | R1 | AT-143 | Incident rehearsal ([monitoring-and-incidents.md](../08-operations/monitoring-and-incidents.md)) |
| NFR-PRI-008 | M | R1 | AT-124, AT-126 | Reviewed notice text (L-09), DPIA ([data-protection-checklist-and-dpia.md](data-protection-checklist-and-dpia.md)) |
| NFR-PRI-009 | M | R1 | AT-142 | - |
| NFR-PRI-010 | M | R1 | AT-140 | - |
| NFR-PER-001 | M | R1 | AT-107 | - |
| NFR-PER-002 | M | R1 | AT-107 | - |
| NFR-PER-003 | M | R1 | AT-108 | - |
| NFR-PER-004 | S | R1 | AT-109 | - |
| NFR-PER-005 | M | R1 | AT-108 | - |
| NFR-PER-006 | S | R1 | AT-145 | - |
| NFR-PER-007 | S | R1 | AT-145 | - |
| NFR-AVA-001 | S | R2 | AT-120 | - |
| NFR-AVA-002 | M | R1 | AT-111 | - |
| NFR-AVA-003 | M | R1 | AT-111 | - |
| NFR-AVA-004 | S | R2 | - | Runbook rule |
| NFR-AVA-005 | M | R1 | AT-142 | Plan screenshot in the pilot preconditions |
| NFR-AVA-006 | M | R1 | AT-144 | - |
| NFR-AVA-007 | M | R1 | AT-144 | - |
| NFR-USE-001 | M | R1 | AT-114 | - |
| NFR-USE-002 | M | R2 | - | Device matrix in the [performance test plan](performance-test-plan.md) |
| NFR-USE-003 | M | R1 | AT-115 | - |
| NFR-USE-004 | S | R1 | AT-116 | - |
| NFR-USE-005 | S | R1 | - | Unit tests of format helpers |
| NFR-USE-006 | S | R1 | - | Copy review |
| NFR-OFF-001 | S | R2 | AT-078 | - |
| NFR-OFF-002 | S | R2 | AT-078 | - |
| NFR-OFF-003 | S | R2 | AT-080 | - |
| NFR-OPS-001 | S | R1 | AT-120 | - |
| NFR-OPS-002 | S | R2 | AT-112 | - |
| NFR-OPS-003 | S | R1 | - | Runbook exists |
| NFR-MNT-001 | M | R1 | AT-113 | - |
| NFR-MNT-002 | M | R1 | AT-113 | - |
| NFR-MNT-003 | S | R1 | - | This catalogue, section 5.1 (script check) |
| NFR-COS-001 | S | R1 | - | [cost-model.md](../08-operations/cost-model.md) |
| NFR-COS-002 | C | R2 | AT-077 | - |
| NFR-SCL-001 | S | R2 | AT-110 | - |
| NFR-SCL-002 | S | R2 | AT-110 | - |
| NFR-SCL-003 | S | R2 | AT-145 | - |

Non-functional requirements with neither a test nor a check: none.

### 5.4 Student business rules BR-040 to BR-049

Every business rule of the student register has at least one test.

| Rule | Tests |
|------|-------|
| BR-040 | AT-121, AT-127, AT-129 |
| BR-041 | AT-127, AT-128 |
| BR-042 | AT-123, AT-125, AT-140 |
| BR-043 | AT-132, AT-133, AT-134, AT-136 |
| BR-044 | AT-138 |
| BR-045 | AT-132, AT-139 |
| BR-046 | AT-135, AT-137 |
| BR-047 | AT-134 |
| BR-048 | AT-122 |
| BR-049 | AT-142 |


## 6. Counts

| Measure | Value |
|---|---|
| Tests in the catalogue | 140 (59 baseline, 57 new functional, 24 quality) |
| Baseline tests whose level is SQL only | 25 |
| Baseline tests with a SQL part (SQL, or SQL + E2E) | 41 |
| Baseline tests that need E2E, Job or other work and have no SQL part | 18 |

## 7. Running the catalogue

1. Every pull request runs the SQL level and the Unit level.
2. Every merge to main runs the E2E and Job levels on staging with seeded synthetic data (School A and School B).
3. Each release runs Measured, Drill and Manual levels and records the result in the release notes.
4. Each test has an owner story in [estimates.md](../06-delivery/estimates.md). WP-18 writes the E2E tests, in the order of the slices: attendance tests first.
5. A test that cannot be automated stays Manual and is listed on the release checklist, not dropped.
6. A changed requirement changes its test in the same pull request ([development-process.md](../06-delivery/development-process.md) definition of done).
7. When the build starts, add the test ID to the name of each SQL check so that the mapping in this file becomes machine-checkable.
