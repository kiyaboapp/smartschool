# Estimates, work breakdown and backlog

This file answers one question: **can one developer build this in 20 weeks, as the source SRS claims?** It does so with a bottom-up estimate of work packages, three-point ranges, a rework allowance, a conversion to calendar weeks and an explicit buffer. It also holds the work breakdown, the backlog of epics and stories, and the delivery slices that the [pilot plan](pilot-plan.md) uses. Related: [source review SR-053](../00-source-review.md), [OQ-022](../01-vision-and-scope/open-questions.md), [AS-10](../01-vision-and-scope/assumptions.md).

**Status of the numbers.** Every number in this file is an **estimate by the planning team**, not a measurement. No code has been written (ADR-0001). The ranges are judgment, and they are written down so that the first three months of real work can be compared with them and the model corrected (section 8).

## 1. Method

1. The scope is the Must and Should requirements of release R1 and R2 in [functional.md](../02-requirements/functional.md) and [non-functional.md](../02-requirements/non-functional.md). R3 is not estimated here.
2. The scope is cut into **29 work packages** (WP-01 to WP-29, section 3). The database design is **not** zero: a validated draft schema with 50 tables and 561 passing checks exists ([04-data](../04-data/README.md)), so WP-02 is a hardening and migration task, not a design task. The 108 screens have wireframes ([05-ux](../05-ux/README.md)), so no screen design time is included, only build time.
3. Each package has three numbers in **developer days of focused build work**: **Low** (everything goes well), **Likely**, **High** (two or three things go wrong). The **Expected** value is the weighted mean (Low + 4 x Likely + High) / 6, the standard three-point (PERT) formula, rounded to a whole day with an exact half rounded down (WP-11, WP-12 and WP-16 are the three halves). **Every total in this file is the sum of the rounded rows**, so totals and rows always agree. Weeks are computed from unrounded sums and rounded once at the end.
4. **Rework** is added on top: pilot feedback, review findings, changed requirements. 10 percent in the best case, 20 percent expected, 30 percent cautious.
5. Days become calendar weeks at **4.0 productive build days per week**: five days minus a day a week for support, school liaison, lawyer and registration tasks, planning and admin (AS-10 says one developer with part-time help). A further factor of **1.1** covers public holidays, leave and illness (about 5 weeks a year, an assumption).
6. Three scenarios: **Best case** = sum of Low, plus 10 percent rework. **Expected** = sum of Expected, plus 20 percent rework. **Cautious** = sum of Expected plus half the distance to the sum of High ("cautious build days"), plus 30 percent rework. Rework is included in every scenario figure of sections 5 and 6, and the build days before rework are always labelled as such. The cautious case is a judgment, not a statistical percentile. Errors of individual packages partly cancel, but most risks are shared (unfamiliar stack, unclear requirements, slow pilot feedback), so the ranges are **not** narrowed by statistics.
7. Two dates are used (section 6). The **internal plan date** is the expected weeks plus a **risk buffer of 20 percent**. The **commitment date** told to a school or sponsor is the **cautious** scenario, which is never earlier than the internal plan date.

What is **not** in the estimate: the lawyer's and PDPC registration elapsed time (section 7), pilot school waiting time, the school term calendar, the external penetration test, and any time spent on R3.

## 2. Assumptions behind the numbers

| # | Assumption | If wrong |
|---|------------|----------|
| E1 | One experienced full-stack developer who knows TypeScript, PostgreSQL and Supabase, full time, with no other job. | A developer new to row level security adds 20 to 30 percent to WP-02, WP-03, WP-05, WP-08 |
| E2 | The draft schema and RLS tests are reused as the starting point. | Without them add about 60 to 90 days |
| E3 | The UX wireframes are accepted after the pilot school review (OQ-031). | Each redesign costs about 1 day per screen |
| E4 | No native mobile work in R1. R2 uses a Capacitor shell ([ADR-0005](../decisions/0005-tech-stack.md)). | A native rewrite roughly doubles WP-21 to WP-22 |
| E5 | A second person reviews the security-sensitive code (definer register, policies) once per release, about 2 days each. Not counted as build time. | Review is skipped and risk rises (risk R-05 in [risk-register.md](../07-quality/risk-register.md)) |
| E6 | The design tool set exists: component library, form library and test tooling are chosen in week 1 and not rebuilt. | Lower productivity until chosen |
| E7 | Generated code or assistants may speed up routine screens. No productivity gain is assumed. | If 25 percent faster (divide the weeks by 1.25), see the sensitivity paragraph (section 5) |
| E8 | Requirements are stable except for items already in [open-questions.md](../01-vision-and-scope/open-questions.md). | Rework share rises above 30 percent |

## 3. Work breakdown

### 3.1 Release R1 (web, online, pilot)

| WP | Work | Requirements | Low | Likely | High | Expected |
|----|------|--------------|-----|--------|------|----------|
| WP-01 | Repository, CI, environments, migration pipeline, secrets | NFR-MNT-001, NFR-SEC-004, NFR-OPS-002 | 5 | 8 | 12 | 8 |
| WP-02 | Turn the draft schema into ordered migrations, seed data, add `school_settings` columns (OQ-032), backdate approval (OQ-025) | NFR-MNT-001, NFR-MNT-002, FR-ATT-011 | 8 | 12 | 20 | 13 |
| WP-03 | Sign-in, reset, first sign-in, suspension, TOTP for admins, recovery codes, sessions | FR-AUT-001 to 005, 008 | 12 | 18 | 28 | 19 |
| WP-04 | Platform school creation, school profile and settings | FR-SCH-001, 002, 003, 006 | 4 | 6 | 10 | 6 |
| WP-05 | Staff accounts, roles, delegation, server function for account creation | FR-USR-001 to 004, 006, 007, 009 | 8 | 12 | 18 | 12 |
| WP-06 | Academic structure: year and terms, streams, subjects, topics with CSV import, timetable with clash check, duty roster, holidays | FR-ORG-001 to 007 | 15 | 22 | 35 | 23 |
| WP-07 | Student roll, enrolment, CSV import | FR-STU-001 to 003, 005 | 6 | 9 | 14 | 9 |
| WP-08 | Student attendance: form, review queue, fallback chain, revisions, status views | FR-ATT-001 to 006, 008 to 010, 012, 013 | 12 | 18 | 28 | 19 |
| WP-09 | Staff attendance | FR-STF-001 to 005 | 3 | 5 | 8 | 5 |
| WP-10 | Lesson records: today view, form, review, revisions, status view, My information, topic coverage | FR-LES-001 to 010, 012 | 14 | 20 | 32 | 21 |
| WP-11 | Documents: upload, review, compliance view | FR-DOC-001 to 005 | 7 | 10 | 16 | 10 |
| WP-12 | Missed-lesson follow-up and compensation | FR-FUP-001 to 010 | 9 | 14 | 22 | 14 |
| WP-13 | Announcements and duty conduct report | FR-ANN-001, 002 | 3 | 4 | 7 | 4 |
| WP-14 | Twelve role dashboards | FR-ATT-008, FR-FUP-007 | 8 | 12 | 20 | 13 |
| WP-15 | Online reports, print layouts, evening report job | FR-RPT-001 to 004, 007, 008 | 12 | 18 | 28 | 19 |
| WP-16 | In-app notifications, audit viewer, privacy notice, settings screens, retention job | FR-NTF-001, FR-AUD-001, 002, FR-PRV-001, 002, FR-RPT-006 | 7 | 10 | 16 | 10 |
| WP-17 | Kiswahili and English strings, accessibility, low-end device tuning | NFR-USE-001, NFR-PER-001 to 005 | 8 | 12 | 20 | 13 |
| WP-18 | Automated tests: extend RLS suite, end to end tests of the acceptance catalogue, CI wiring | NFR-SEC-002, NFR-MNT-003 | 12 | 18 | 30 | 19 |
| WP-19 | Security self-review, fixes, secret and dependency scans | NFR-SEC-001 to 007 | 4 | 6 | 10 | 6 |
| WP-20 | Pilot preparation: import of roll and timetable, training material, on-site training, first-week support | Pilot plan | 8 | 12 | 18 | 12 |
| | **R1 total** | | **165** | **246** | **392** | **255** |

### 3.2 Release R2 (Android, offline, notifications, PDF, hardening)

| WP | Work | Requirements | Low | Likely | High | Expected |
|----|------|--------------|-----|--------|------|----------|
| WP-21 | Android shell (Capacitor), signing, Play Console, push with FCM | FR-NTF-002, NFR-USE-002 | 10 | 15 | 25 | 16 |
| WP-22 | Offline store, drafts, idempotent sync, conflict screens, cache ageing | FR-SYN-001 to 004, NFR-OFF-001 to 003 | 25 | 35 | 55 | 37 |
| WP-23 | PDF: client PDF, server merge, fonts | FR-RPT-005 | 10 | 15 | 25 | 16 |
| WP-24 | Optional SMS gateway, caps, delivery status | FR-NTF-003, NFR-COS-002 | 5 | 8 | 12 | 8 |
| WP-25 | Multi-school switch, staff CSV import, cover timetable, promotion and rollover, substitute records, waive and reschedule | FR-USR-005, 008, FR-ORG-008, 009, FR-STU-004, FR-LES-011, FR-FUP-008, 009 | 15 | 22 | 35 | 23 |
| WP-26 | Leadership two-factor, device list, lockout, support grants, school export and deletion, data-subject export, watermark | FR-AUT-006, 007, FR-SCH-004, 005, FR-PRV-003, 004 | 10 | 15 | 24 | 16 |
| WP-27 | Upload scanning and type checks, security hardening, penetration test fixes | FR-DOC-007, NFR-SEC-008 to 010 | 8 | 12 | 20 | 13 |
| WP-28 | Load test at twice the design target, tuning, monitoring, alerting, restore drill tooling | NFR-SCL-001, 002, NFR-AVA-001 to 004 | 8 | 14 | 22 | 14 |
| WP-29 | Absent-student discipline follow-up: `absentee_followups` screens, list of open follow-ups, next-action reminders (table and policies exist in the draft schema) | FR-ATT-007 | 3 | 5 | 8 | 5 |
| | **R2 total** | | **94** | **141** | **226** | **148** |

Totals in developer days, before and after rework (section 1, items 4 and 6):

| Scope | Low | Likely | High | Expected | Cautious build days (Expected + half to High) | Best case with 10 percent rework | Expected with 20 percent rework | Cautious with 30 percent rework |
|-------|-----|--------|------|----------|-----|-----|-----|-----|
| R1 | 165 | 246 | 392 | 255 | 323.5 | 181.5 | 306.0 | 420.6 |
| R2 | 94 | 141 | 226 | 148 | 187.0 | 103.4 | 177.6 | 243.1 |
| R1 and R2 | 259 | 387 | 618 | 403 | 510.5 | 284.9 | 483.6 | 663.6 |

Notes on the largest and riskiest packages:

| Package | Why the range is wide |
|---------|-----------------------|
| WP-06 (structure) | The timetable with clash detection and versioning, and the CSV syllabus import, are many small screens with edge cases |
| WP-22 (offline) | Sync, idempotency and conflict screens are the classic place where estimates fail. [ADR-0009](../decisions/0009-offline-sync.md) limits the scope to drafts of attendance and lessons |
| WP-08 and WP-10 | The review chain, revisions and display states carry most of the business logic. The SQL is drafted, the screens and error handling are not |
| WP-18 (tests) | 41 of the 59 baseline acceptance tests have a database part that the draft SQL suite already exercises, 18 have none and need end-to-end or job tests written from scratch ([acceptance-test-catalogue.md](../07-quality/acceptance-test-catalogue.md)) |
| WP-21 (Android) | Signing, store review and device differences cannot be planned from documents. The Play Console fee is US$25 one-time (verified, see [cost-model.md](../08-operations/cost-model.md)), and personal accounts have testing requirements that may delay first release (Medium confidence, read from the Play Console help page) |

## 4. Testing the source claim: 20 weeks, one developer

The source plan has six phases. The table maps each to the work packages that deliver the same scope and compares **working days**. The source phase for Android, offline and notifications is mapped to WP-16, WP-21 and WP-22 (in-app notifications, Android shell, offline). The source phase "Reports and PDF" is mapped to WP-14, WP-15 and WP-23. Mapping is approximate because the source scope is loosely worded. WP-17, WP-18, WP-19 (language, tests, security review), WP-24 to WP-29 and the parts of WP-25 to WP-28 with no source counterpart are left out of the comparison, which favours the source plan.

| Source phase | Source weeks | Source working days | Our packages | Our low | Our expected | Our high | Expected / source |
|---|---|---|---|---|---|---|---|
| 1 Database, sign-in, roles, admin | 4 | 20 | WP-01, WP-02, WP-03, WP-04, WP-05, WP-06, WP-07 | 58 | 90 | 137 | 4.5x |
| 2 Attendance and discipline check | 3 | 15 | WP-08, WP-09 | 15 | 24 | 36 | 1.6x |
| 3 Lessons, topics, documents, academic approval | 4 | 20 | WP-10, WP-11, WP-12, WP-13 | 33 | 49 | 77 | 2.5x |
| 4 Reports and PDF | 3 | 15 | WP-14, WP-15, WP-23 | 30 | 48 | 73 | 3.2x |
| 5 Android, offline, notifications | 3 | 15 | WP-16, WP-21, WP-22 | 42 | 63 | 96 | 4.2x |
| 6 Pilot and training | 3 | 15 | WP-20 | 8 | 12 | 18 | 0.8x |
| **All six** | **20** | **100** | | **186** | **286** | **437** | **2.9x** |

**Reading.** On the same scope, the bottom-up estimate is about **2.9 times** the source plan. Even the all-Low column (186 days, no rework, no buffer) is 1.9 times the 100 days the source allows. The largest gaps are the first phase (database, sign-in, roles, administration: the source leaves out academic structure, roll, two-factor and delegation, which are in scope here) and the phase with Android and offline.

**What 20 weeks buys.** 20 calendar weeks at 4.0 productive days, with 1.1 for leave and 20 percent rework, is about **61 build days** (20 x 4.0 / 1.1 / 1.2). That is the expected cost of WP-01 to WP-05 (58 days): repository, migrations, sign-in, two-factor for admins, school creation, staff, roles and delegation. It is a solid base, but it is not a product a teacher can use.

The source plan also contains no time for: rework after the pilot, the security review, legal registration, data import, restore drills, translation review, or fixing defects found in the pilot term. Those are in the packages above.

**Verdict.** The 20-week claim is **not supported** for one developer and the full scope. It is plausible only for a **smaller scope** (section 6) or with a **larger team** (section 5).

## 5. Scenarios in calendar weeks

Calendar weeks from the first day of coding, excluding legal waiting time.

| Scope | Best case | Expected | Cautious |
|-------|-----------|----------|----------|
| R1 only, one developer | 50 | 84 | 116 |
| R2 only, one developer | 28 | 49 | 67 |
| R1 and R2, one developer | 78 | 133 | 183 |
| R1 only, two developers (factor 1.7) | 29 | 50 | 68 |
| R2 only, two developers | 17 | 29 | 39 |
| R1 and R2, two developers | 46 | 78 | 107 |

The factor 1.7 for two developers is an assumption (communication and merge overhead). It is not measured. Weeks for R1 and R2 together are computed from the summed days and rounded once, so they can differ by 1 from the sum of the two rows above.

**Sensitivity of R1, expected days, one developer** (calendar weeks):

| Productive build days per week | Rework 10 percent | Rework 20 percent | Rework 30 percent |
|---|---|---|---|
| 3.0 | 103 | 112 | 122 |
| 3.5 | 88 | 96 | 104 |
| 4.0 | 77 | 84 | 91 |
| 4.5 | 69 | 75 | 81 |

A 25 percent productivity gain (for example from a good component library and generated forms) means work is done 1.25 times as fast, so the expected 84 weeks for R1 become 84 / 1.25 = about 67 weeks. (Taking 25 percent off the duration, 0.75 x 84, would be 63 weeks and is not what "25 percent faster" means.) It does not bring R1 near 20 weeks.

## 6. Slices, a smaller first scope and the committed date

R1 is built in six slices so that something usable exists early and the pilot can start before everything is done ([pilot-plan.md](pilot-plan.md)).

| Slice | Packages | Expected days | Calendar weeks, expected | Cumulative week, expected | Cumulative week, cautious |
|---|---|---|---|---|---|
| S1 Foundation and accounts | WP-01, WP-02, WP-03, WP-04, WP-05 | 58 | 19 | 19 | 26 |
| S2 Structure and student roll | WP-06, WP-07 | 32 | 11 | 30 | 41 |
| S3 Attendance and staff attendance | WP-08, WP-09 | 24 | 8 | 38 | 51 |
| S4 Lessons and documents | WP-10, WP-11 | 31 | 10 | 48 | 65 |
| S5 Follow-up, announcements, dashboards, reports, notifications | WP-12, WP-13, WP-14, WP-15, WP-16 | 60 | 20 | 68 | 93 |
| S6 Language, tests, security review, pilot preparation | WP-17, WP-18, WP-19, WP-20 | 50 | 17 | 84 | 116 |

**Attendance-first path.** Attendance needs only the year, terms, streams, holidays and the student roll. The timetable, topics and duty roster are needed only by lessons. If these three parts of WP-06 (about 13 of its 23 expected days, and about 20 of its 35 High days) move from S2 to S4, a school can start a **pilot stage A (attendance and staff attendance)** at expected week 33 instead of week 38 (the cautious week moves from 51 to 45). This is the earliest realistic point for real use by one developer, about 8 months after the first line of code. Lessons, follow-up and reports then arrive in stage B and C.

**Commitment rule.** There are two dates and they are never mixed. The **commitment date** told to the school and the sponsor is the **cautious** week of the slice (30 percent rework, half way to High). The **internal plan date** is the expected week plus the 20 percent risk buffer. For all of R1 the internal plan is 84 x 1.2 = about 101 weeks and the commitment is 116 weeks. For stage A the internal plan is 33 x 1.2 = about 40 weeks and the commitment is about week 45. The commitment is the later of the two in both cases. These are **planning figures**, to be replaced by velocity after slice S1.

### Options to shorten the plan

| Option | Effect | Cost or risk |
|--------|--------|--------------|
| Second developer from the start | R1 about 40 percent shorter (section 5: factor 1.7) | Budget. Needs the module boundaries of WP list. Do not add a third |
| Cut scope to the attendance product | Stage A only: expected week 33 to 38 (section 6) | Follow-up and lesson tracking (goals G-02, G-03) come later. Approvers' queue stays |
| Use `lesson_entry_mode = academic_office` in the pilot | Saves nothing in build, saves training and phone dependence | The Chief's office keys the data. See OQ-009 |
| Defer S5 reports to CSV export plus 3 printed layouts | Saves about 10 days | Reports (FR-RPT-002 to 004) are Must in R1. Needs a decision to downgrade. Not recommended |
| Defer two-factor UI | Saves 4 to 6 days | FR-AUT-005 is Must for admins. Do not defer (NFR-SEC, threat model) |

## 7. Non-build critical path (elapsed time, runs in parallel)

| Task | Owner | Needed before | Duration |
|------|-------|---------------|----------|
| Lawyer engaged, scope agreed (OQ-001, OQ-002, OQ-004, OQ-006, OQ-013) | Product owner | Week 1 | Not estimated. Depends on the firm |
| PDPC registration of the operator (documents: TIN, BRELA certificate and audited report for a private organisation, per the PDPC page) | Product owner | Any processing of real student data | **Unknown.** The PDPC page gave no processing time. Ask. Plan at least 2 months until known (Low confidence, an assumption) |
| Cross-border transfer permit, if hosting outside Tanzania ([ADR-0006](../decisions/0006-hosting-and-data-residency.md)) | Lawyer | Real data on Supabase | **Unknown** |
| Pilot agreement with Nundu Secondary School (AS-02) | Product owner | Start of pilot | About 2 to 4 weeks (assumption) |
| Device and network survey at the pilot school (OQ-010) | Product owner | Week 4 (so NFR-PER targets can be fixed) | 1 week |
| Kiswahili copy review by two teachers (OQ-031) | Product owner | S1 screens, then each slice | 2 days per slice |
| External penetration test (NFR-SEC-009) | Product owner | First paying school (R2) | 2 to 4 weeks elapsed (assumption), vendor to be chosen |

## 8. Backlog

Epics with requirements, priority, packages and expected days. Stories are short titles, each one an independently testable increment. All story acceptance tests are in [acceptance-test-catalogue.md](../07-quality/acceptance-test-catalogue.md). Story IDs are `US-<epic>-<n>`.

| Epic | Name | Requirements | Pri | Rel | Packages | Exp. days | Stories |
|------|------|--------------|-----|-----|----------|-----------|---------|
| E01 | Foundation | NFR-MNT-001, NFR-MNT-002, FR-SCH-001 to 003 | M | R1 | WP-01, WP-02, WP-04 | 27 | US-E01-1 repository and CI. US-E01-2 first migration applies on an empty project. US-E01-3 create school by `platform_admin`. US-E01-4 school profile and settings |
| E02 | Accounts and access | FR-AUT-001 to 005, FR-AUT-008, FR-USR-001 to 004, 006, 007, 009 | M | R1 | WP-03, WP-05 | 31 | US-E02-1 sign-in. US-E02-2 reset by code. US-E02-3 temporary password and first change. US-E02-4 admin two-factor. US-E02-5 create staff. US-E02-6 assign roles with scope and dates. US-E02-7 delegation. US-E02-8 suspend, deactivate |
| E03 | School structure | FR-ORG-001 to 007 | M | R1 | WP-06 | 23 | US-E03-1 year and terms. US-E03-2 streams and subjects. US-E03-3 topics CSV import. US-E03-4 timetable with clash check. US-E03-5 duty roster and holidays |
| E04 | Student roll | FR-STU-001 to 003, 005 | M | R1 | WP-07 | 9 | US-E04-1 add and edit students. US-E04-2 enrol in a stream. US-E04-3 CSV import with preview |
| E05 | Attendance | FR-ATT-001 to 006, 008 to 013, FR-STF-001 to 005 | M | R1 | WP-08, WP-09 | 24 | US-E05-1 mark a stream. US-E05-2 submit. US-E05-3 review queue, approve, return. US-E05-4 fallback levels. US-E05-5 correction by revision. US-E05-6 unsubmitted streams. US-E05-7 absentee list. US-E05-8 staff attendance |
| E06 | Lessons | FR-LES-001 to 010, 012 | M | R1 | WP-10 | 21 | US-E06-1 today view. US-E06-2 record taught. US-E06-3 record not taught. US-E06-4 exercises. US-E06-5 review. US-E06-6 revision. US-E06-7 period status view. US-E06-8 My information. US-E06-9 topic coverage |
| E07 | Documents | FR-DOC-001 to 005 | M | R1 | WP-11 | 10 | US-E07-1 upload plan. US-E07-2 review and return. US-E07-3 paper-only flag. US-E07-4 compliance view |
| E08 | Follow-up | FR-FUP-001 to 010 | M | R1 | WP-12 | 14 | US-E08-1 case created. US-E08-2 explanation and promise. US-E08-3 teacher report. US-E08-4 confirm or waive. US-E08-5 overdue alert. US-E08-6 head comment and close |
| E09 | Communication | FR-ANN-001, 002, FR-NTF-001 | M | R1 | WP-13, WP-16 (part) | 9 | US-E09-1 announcements. US-E09-2 conduct report. US-E09-3 in-app notification list |
| E10 | Dashboards and reports | FR-RPT-001 to 004, 007, 008 | M | R1 | WP-14, WP-15 | 32 | US-E10-1 twelve dashboards. US-E10-2 evening report. US-E10-3 attendance reports. US-E10-4 teaching reports. US-E10-5 staff, absentee and conduct reports |
| E11 | Audit, privacy, retention | FR-AUD-001, 002, FR-PRV-001, 002, FR-RPT-006 | M | R1 | WP-16 (part) | 5 | US-E11-1 audit viewer. US-E11-2 privacy notice. US-E11-3 retention job |
| E12 | Quality and pilot | NFR-USE-001, NFR-PER-001 to 005, NFR-SEC-001 to 007 | M | R1 | WP-17, WP-18, WP-19, WP-20 | 50 | US-E12-1 language strings. US-E12-2 accessibility and low-end pass. US-E12-3 end-to-end tests. US-E12-4 security self-review. US-E12-5 pilot data import and training |
| E13 | Android and push | FR-NTF-002, NFR-USE-002 | S | R2 | WP-21 | 16 | US-E13-1 Capacitor shell. US-E13-2 store release. US-E13-3 push |
| E14 | Offline | FR-SYN-001 to 004, NFR-OFF-001 to 003 | S | R2 | WP-22 | 37 | US-E14-1 local drafts. US-E14-2 idempotent submit. US-E14-3 conflict screens. US-E14-4 reference cache |
| E15 | PDF | FR-RPT-005 | S | R2 | WP-23 | 16 | US-E15-1 client PDF. US-E15-2 merged PDF |
| E16 | SMS | FR-NTF-003, NFR-COS-002 | C | R2 | WP-24 | 8 | US-E16-1 gateway. US-E16-2 cap and delivery status |
| E17 | School lifecycle | FR-USR-005, 008, FR-ORG-008, 009, FR-STU-004, FR-LES-011, FR-FUP-008, 009, FR-SCH-004, 005, FR-PRV-003, 004 | S | R2 | WP-25, WP-26 | 39 | US-E17-1 rollover and promotion. US-E17-2 cover timetable. US-E17-3 school export and deletion. US-E17-4 support grant. US-E17-5 data-subject export |
| E18 | Hardening | FR-DOC-007, NFR-SEC-008 to 010, NFR-SCL-001, 002, NFR-AVA-001 to 004 | S | R2 | WP-27, WP-28 | 27 | US-E18-1 upload checks. US-E18-2 penetration test fixes. US-E18-3 load test. US-E18-4 monitoring and restore drill |
| E19 | Absent-student follow-up | FR-ATT-007 | S | R2 | WP-29 | 5 | US-E19-1 record contact and outcome. US-E19-2 next-action list for the discipline masters |

Epic days are the sum of the expected days of the packages (rounded rows of section 3). WP-16 is shared by two epics and is split 5 and 5 by judgment (E09 and E11), so it is counted once in the total. The epics E01 to E12 add up to 255 days, which is the R1 expected total of section 3 (255). The epics E13 to E19 add up to 148 days, which is the R2 expected total (148). Every total, week figure and epic sum in this file was recomputed from the rows of section 3 by script when it was last edited, using the rounding rule of section 1, item 3.

## 9. How to update this file

After slice S1 (about 5 months), replace the Likely values with **measured** days per package, recompute the velocity factor (measured days divided by estimated days), and re-issue the table. Record the change in this file with the date. If the velocity factor is above 1.3, act on the options in section 6 **before** the pilot, not after.
