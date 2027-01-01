# Estimates, work breakdown and backlog

This file answers one question: **can one developer build this in 20 weeks, as the source SRS claims?** It does so with a bottom-up estimate of work packages, three-point ranges, a rework allowance, a conversion to calendar weeks and an explicit buffer. It also holds the work breakdown, the backlog of epics and stories, and the delivery slices that the [pilot plan](pilot-plan.md) uses. Related: [source review SR-053](../00-source-review.md), [OQ-022](../01-vision-and-scope/open-questions.md), [AS-10](../01-vision-and-scope/assumptions.md).

**Status of the numbers.** Every number in this file is an **estimate by the planning team**, not a measurement. No code has been written (ADR-0001). The ranges are judgment, and they are written down so that the first three months of real work can be compared with them and the model corrected (section 9).

**Re-issued on 2027-01-01 (sandbox clock) after the student register moved into the core release** ([ADR-0018](../decisions/0018-student-as-central-entity.md), [roadmap](../09-roadmap/student-register-and-parent-sms.md)). The release R1 now holds the student roll with guardians, status events, derived measures and the hosting stage gates. The earlier figures (255 expected days, 84 weeks) are kept beside the new ones in section 3.3 so that the effect is visible. **The effect is plainly a larger and later R1: plus 52 expected days (plus 20 percent), plus 17 weeks expected and plus 24 weeks cautious for one developer. R2 does not change.**

## 1. Method

1. The scope is the Must and Should requirements of release R1 and R2 in [functional.md](../02-requirements/functional.md) and [non-functional.md](../02-requirements/non-functional.md). R3 is not estimated here.
2. The scope is cut into **35 work packages** (WP-01 to WP-35, section 3; WP-30 to WP-35 were added in the re-plan of 2027-01-01 and keep their numbers so that earlier references stay valid). The database design is **not** zero: a validated draft schema with 50 tables and 583 passing checks exists ([04-data](../04-data/README.md)), so WP-02 is a hardening and migration task, not a design task. The 108 screens have wireframes ([05-ux](../05-ux/README.md)), so no screen design time is included, only build time.
3. Each package has three numbers in **developer days of focused build work**: **Low** (everything goes well), **Likely**, **High** (two or three things go wrong). The **Expected** value is the weighted mean (Low + 4 x Likely + High) / 6, the standard three-point (PERT) formula, rounded to a whole day with an exact half rounded down (WP-02, WP-07, WP-11, WP-12, WP-16 and WP-33 are the six halves). **Every total in this file is the sum of the rounded rows**, so totals and rows always agree. Weeks are computed from unrounded sums and rounded once at the end.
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

### 3.1 Release R1 (web, online, student register, pilot)

| WP | Work | Requirements | Low | Likely | High | Expected |
|----|------|--------------|-----|--------|------|----------|
| WP-01 | Repository, CI, environments (Cloudflare Pages previews and production, one Supabase project per environment), migration pipeline, secrets | NFR-MNT-001, NFR-SEC-004, NFR-OPS-002 | 5 | 9 | 13 | 9 |
| WP-02 | Turn the draft schema into ordered migrations (now 50 tables, 8 views, the status state machine and its triggers), seed data, add `school_settings` columns (OQ-032), backdate approval (OQ-025) | NFR-MNT-001, NFR-MNT-002, FR-ATT-011 | 9 | 14 | 22 | 14 |
| WP-03 | Sign-in, reset, first sign-in, suspension, TOTP for admins, recovery codes, sessions | FR-AUT-001 to 005, 008 | 12 | 18 | 28 | 19 |
| WP-04 | Platform school creation, school profile and settings | FR-SCH-001, 002, 003, 006 | 4 | 6 | 10 | 6 |
| WP-05 | Staff accounts, roles, delegation, server function for account creation | FR-USR-001 to 004, 006, 007, 009 | 8 | 12 | 18 | 12 |
| WP-06 | Academic structure: year and terms, streams, subjects, topics with CSV import, timetable with clash check, duty roster, holidays | FR-ORG-001 to 007 | 15 | 22 | 35 | 23 |
| WP-07 | Student roll core: list (S-STU-01), add and edit with name parts (S-STU-03), status events and enrolment with the state machine (S-STU-04), role and field access | FR-STU-001, 002, 004, 005 | 7 | 10 | 16 | 10 |
| WP-08 | Student attendance: form, review queue, fallback chain, revisions, status views | FR-ATT-001 to 006, 008 to 010, 012, 013 | 12 | 18 | 28 | 19 |
| WP-09 | Staff attendance | FR-STF-001 to 005 | 3 | 5 | 8 | 5 |
| WP-10 | Lesson records: today view, form, review, revisions, status view, My information, topic coverage | FR-LES-001 to 010, 012 | 14 | 20 | 32 | 21 |
| WP-11 | Documents: upload, review, compliance view | FR-DOC-001 to 005 | 7 | 10 | 16 | 10 |
| WP-12 | Missed-lesson follow-up and compensation | FR-FUP-001 to 010 | 9 | 14 | 22 | 14 |
| WP-13 | Announcements and duty conduct report | FR-ANN-001, 002 | 3 | 4 | 7 | 4 |
| WP-14 | Twelve role dashboards | FR-ATT-008, FR-FUP-007 | 8 | 12 | 20 | 13 |
| WP-15 | Online reports, print layouts, evening report job | FR-RPT-001 to 004, 007, 008 | 12 | 18 | 28 | 19 |
| WP-16 | In-app notifications, audit viewer, privacy notice, settings screens, retention job | FR-NTF-001, FR-AUD-001, 002, FR-PRV-001, 002, FR-RPT-006 | 7 | 10 | 16 | 10 |
| WP-17 | Kiswahili and English strings, accessibility, low-end device tuning, measured run of the student lists on a seeded school of 1,500 | NFR-USE-001, NFR-PER-001 to 005, NFR-PER-006, 007 | 9 | 14 | 23 | 15 |
| WP-18 | Automated tests: extend RLS suite, end to end tests of the acceptance catalogue (now 140 tests, 26 of them for the student register), CI wiring | NFR-SEC-002, NFR-MNT-003 | 14 | 22 | 36 | 23 |
| WP-19 | Security self-review, fixes, secret and dependency scans | NFR-SEC-001 to 007 | 4 | 6 | 10 | 6 |
| WP-20 | Pilot preparation: import of roll, guardians and timetable, consent or notice forms at the school, training material, on-site training, first-week support | Pilot plan | 9 | 14 | 21 | 14 |
| WP-30 | Guardians and student profile: guardian records with consent reference, role-limited contact reads, profile with timeline (S-STU-02, guardian part of S-STU-03) | FR-STU-006, 007, 008 | 5 | 8 | 12 | 8 |
| WP-31 | Roll import from a CSV or spreadsheet file, parsed in the browser: preview, line-numbered errors, duplicate refusal and warning, second upload creates nothing (S-STU-05) | FR-STU-003, 014 | 4 | 6 | 10 | 6 |
| WP-32 | Student attendance by ticking absentees with context (S-STU-06) and student attendance history (S-STU-07) | FR-STU-009 | 5 | 8 | 12 | 8 |
| WP-33 | Derived measures screens: at-risk list, statistics card, dismiss a flag, thresholds of the school (S-STU-08 to S-STU-11). The five views exist in the draft schema | FR-STU-010 to 013 | 7 | 10 | 16 | 10 |
| WP-34 | Hosting stages: Cloudflare Pages and Supabase projects, daily encrypted `pg_dump` to R2 with the 30 hour alert and 35 day removal, restore drill script, Stage 0 to Stage 1 gate checklist | NFR-AVA-005 to 007, NFR-PRI-009 | 4 | 6 | 10 | 6 |
| WP-35 | Breach plan rehearsal with a stopwatch, pseudonymisation of guardians and event reasons in the retention job | NFR-PRI-007, NFR-PRI-010 | 2 | 3 | 5 | 3 |
| | **R1 total** | | **198** | **299** | **474** | **307** |

### 3.2 Release R2 (Android, offline, notifications, PDF, hardening)

| WP | Work | Requirements | Low | Likely | High | Expected |
|----|------|--------------|-----|--------|------|----------|
| WP-21 | Android shell (Capacitor), signing, Play Console, push with FCM | FR-NTF-002, NFR-USE-002 | 10 | 15 | 25 | 16 |
| WP-22 | Offline store, drafts, idempotent sync, conflict screens, cache ageing | FR-SYN-001 to 004, NFR-OFF-001 to 003 | 25 | 35 | 55 | 37 |
| WP-23 | PDF: client PDF, server merge, fonts | FR-RPT-005 | 10 | 15 | 25 | 16 |
| WP-24 | Optional SMS gateway, caps, delivery status | FR-NTF-003, NFR-COS-002 | 5 | 8 | 12 | 8 |
| WP-25 | Multi-school switch, staff CSV import, cover timetable, bulk promotion and rollover, substitute records, waive and reschedule. Promotion of one student (FR-STU-004) moved to WP-07 in R1. **No saving is taken for it here**, because bulk promotion reuses the event logic of WP-07 in an unknown share | FR-USR-005, 008, FR-ORG-008, 009, FR-LES-011, FR-FUP-008, 009 | 15 | 22 | 35 | 23 |
| WP-26 | Leadership two-factor, device list, lockout, support grants, school export and deletion, data-subject export, watermark | FR-AUT-006, 007, FR-SCH-004, 005, FR-PRV-003, 004 | 10 | 15 | 24 | 16 |
| WP-27 | Upload scanning and type checks, security hardening, penetration test fixes | FR-DOC-007, NFR-SEC-008 to 010 | 8 | 12 | 20 | 13 |
| WP-28 | Load test at twice the design target, tuning, monitoring, alerting, restore drill tooling | NFR-SCL-001, 002, NFR-AVA-001 to 004 | 8 | 14 | 22 | 14 |
| WP-29 | Absent-student discipline follow-up: `absentee_followups` screens, list of open follow-ups, next-action reminders (table and policies exist in the draft schema) | FR-ATT-007 | 3 | 5 | 8 | 5 |
| | **R2 total** | | **94** | **141** | **226** | **148** |

Totals in developer days, before and after rework (section 1, items 4 and 6):

| Scope | Low | Likely | High | Expected | Cautious build days (Expected + half to High) | Best case with 10 percent rework | Expected with 20 percent rework | Cautious with 30 percent rework |
|-------|-----|--------|------|----------|-----|-----|-----|-----|
| R1 | 198 | 299 | 474 | 307 | 390.5 | 217.8 | 368.4 | 507.7 |
| R2 | 94 | 141 | 226 | 148 | 187.0 | 103.4 | 177.6 | 243.1 |
| R1 and R2 | 292 | 440 | 700 | 455 | 577.5 | 321.2 | 546.0 | 750.8 |

Notes on the largest and riskiest packages:

| Package | Why the range is wide |
|---------|-----------------------|
| WP-06 (structure) | The timetable with clash detection and versioning, and the CSV syllabus import, are many small screens with edge cases |
| WP-22 (offline) | Sync, idempotency and conflict screens are the classic place where estimates fail. [ADR-0009](../decisions/0009-offline-sync.md) limits the scope to drafts of attendance and lessons |
| WP-08 and WP-10 | The review chain, revisions and display states carry most of the business logic. The SQL is drafted, the screens and error handling are not |
| WP-18 (tests) | 41 of the 59 baseline acceptance tests have a database part that the draft SQL suite already exercises, 18 have none and need end-to-end or job tests written from scratch. Of the 26 student tests (AT-121 to AT-146), 12 are pure SQL and already pass in the draft suite, 8 have a database part plus an end-to-end part and 6 (AT-131, AT-141 to AT-145) have no database part. The 14 that still need end-to-end, job, drill or measured work at about 0.3 days each give 4.2, the basis of the added 4 expected days ([acceptance-test-catalogue.md](../07-quality/acceptance-test-catalogue.md)) |
| WP-21 (Android) | Signing, store review and device differences cannot be planned from documents. The Play Console fee is US$25 one-time (verified, see [cost-model.md](../08-operations/cost-model.md)), and personal accounts have testing requirements that may delay first release (Medium confidence, read from the Play Console help page) |

### 3.3 Before and after the student register re-plan

**Before** is the issue of the earlier plan (WP-01 to WP-29, student roll with CSV import as one package of 9 expected days, no guardians, no derived measures, hosting stages not costed). **After** is this file. Both were computed with the same rules (section 1) by the same script, and the *before* figures reproduce the earlier tables exactly.

| Release R1, one developer | Before | After | Change |
|---|---|---|---|
| Work packages | 20 | 26 | +6 |
| Low, Likely, High build days | 165, 246, 392 | 198, 299, 474 | +33, +53, +82 |
| **Expected build days** | **255** | **307** | **+52 (+20 percent)** |
| Cautious build days | 323.5 | 390.5 | +67.0 |
| Best case weeks (Low, 10 percent rework) | 50 | 60 | +10 |
| **Expected weeks** (20 percent rework) | **84** | **101** | **+17** |
| **Cautious weeks** (30 percent rework) | **116** | **140** | **+24** |
| Expected weeks, two developers (factor 1.7) | 50 | 60 | +10 |
| Internal plan date (expected weeks plus 20 percent buffer) | 101 | 122 | +21 |
| Commitment date (cautious weeks) | 116 | 140 | +24 |
| R1 and R2 together, expected and cautious weeks | 133 and 183 | 150 and 206 | +17 and +23 |

R2 is unchanged at 148 expected days and 49 expected weeks (67 cautious).

Where the 52 expected days go:

| Part | Packages | Expected days | Note |
|---|---|---|---|
| Existing packages that grow | WP-01 +1, WP-02 +1, WP-07 +1, WP-17 +2, WP-18 +4, WP-20 +2 | +11 | Environments for Cloudflare and Supabase, 5 more tables and 5 views to migrate, a performance run on 1,500 students, 26 more acceptance tests, import of guardians at the pilot school |
| Student register, new packages | WP-30 guardians and profile 8, WP-31 roll import 6, WP-32 ticking absentees and history 8 | +22 | Screens S-STU-02, 03 (guardians), 05, 06, 07. WP-07 and WP-31 replace the old single roll package of 9 days: the whole register (WP-07, WP-30, WP-31) is now 24 days, 15 more |
| Derived measures | WP-33 at-risk list, card, dismissal, thresholds 10 | +10 | Screens S-STU-08 to 11. **Should** priority, the only part that can be cut without touching the roll, guardians or events |
| Hosting and breach readiness | WP-34 stage gates, R2 dump and restore drill 6, WP-35 breach rehearsal and pseudonymisation 3 | +9 | NFR-AVA-005 to 007, NFR-PRI-007, NFR-PRI-009, NFR-PRI-010. The restore drill of NFR-AVA-006 must exist before Stage 1, so it cannot wait for the hardening package WP-28 (no saving is taken in WP-28) |
| **Total** | | **+52** | 11 + 22 + 10 + 9 |

Honest reading:

1. The register is not a small add-on. It is one fifth more build work and four more months of calendar time for one developer. The database part is already drafted and tested (50 tables, 583 checks), which is why the packages are 6 to 10 days each and not 15 to 20. Without that draft the effect would be larger (assumption E2).
2. **Cutting the Should items (WP-33) does not fix the plan.** R1 without WP-33 is 297 expected days and 98 expected weeks, against 101 with it. The register itself (roll, guardians, events, import) is Must and stays.
3. No productivity gain is assumed (E7). The new packages have the same relative spread as the old ones (High about 1.5 times Likely), so the uncertainty grew in proportion.
4. Not in these numbers: the lawyer and PDPC elapsed time, the Supabase Pro subscription and R2 costs (they are money, in [hosting-and-costs.md](../03-architecture/hosting-and-costs.md) and [cost-model.md](../08-operations/cost-model.md)), and any parent portal or parent SMS (R3).

## 4. Testing the source claim: 20 weeks, one developer

The source plan has six phases. The table maps each to the work packages that deliver the same scope and compares **working days**. The source phase for Android, offline and notifications is mapped to WP-16, WP-21 and WP-22 (in-app notifications, Android shell, offline). The source phase "Reports and PDF" is mapped to WP-14, WP-15 and WP-23. Mapping is approximate because the source scope is loosely worded. WP-17, WP-18, WP-19 (language, tests, security review), WP-24 to WP-29, WP-30 to WP-35 (guardians, import, student attendance, derived measures, hosting stages, breach rehearsal: none is in the source) and the parts of WP-25 to WP-28 with no source counterpart are left out of the comparison, which favours the source plan. WP-01, WP-02, WP-07 and WP-20 are in the comparison with their new, larger values.

| Source phase | Source weeks | Source working days | Our packages | Our low | Our expected | Our high | Expected / source |
|---|---|---|---|---|---|---|---|
| 1 Database, sign-in, roles, admin | 4 | 20 | WP-01, WP-02, WP-03, WP-04, WP-05, WP-06, WP-07 | 60 | 93 | 142 | 4.7x |
| 2 Attendance and discipline check | 3 | 15 | WP-08, WP-09 | 15 | 24 | 36 | 1.6x |
| 3 Lessons, topics, documents, academic approval | 4 | 20 | WP-10, WP-11, WP-12, WP-13 | 33 | 49 | 77 | 2.5x |
| 4 Reports and PDF | 3 | 15 | WP-14, WP-15, WP-23 | 30 | 48 | 73 | 3.2x |
| 5 Android, offline, notifications | 3 | 15 | WP-16, WP-21, WP-22 | 42 | 63 | 96 | 4.2x |
| 6 Pilot and training | 3 | 15 | WP-20 | 9 | 14 | 21 | 0.9x |
| **All six** | **20** | **100** | | **189** | **291** | **445** | **2.9x** |

**Reading.** On the same scope, the bottom-up estimate is about **2.9 times** the source plan. Even the all-Low column (189 days, no rework, no buffer) is 1.9 times the 100 days the source allows. The largest gaps are the first phase (database, sign-in, roles, administration: the source leaves out academic structure, roll, two-factor and delegation, which are in scope here) and the phase with Android and offline.

**What 20 weeks buys.** 20 calendar weeks at 4.0 productive days, with 1.1 for leave and 20 percent rework, is about **61 build days** (20 x 4.0 / 1.1 / 1.2). That is the expected cost of WP-01 to WP-05 (60 days after the re-plan, 58 before): repository, migrations, sign-in, two-factor for admins, school creation, staff, roles and delegation. It is a solid base, but it is not a product a teacher can use. The ratio of 2.9 is the same before and after the re-plan, because the student register is not part of the source scope and the mapping leaves it out. Counting it, R1 is **307 expected days, 3.1 times the 100 days** of the source.

The source plan also contains no time for: rework after the pilot, the security review, legal registration, data import, restore drills, translation review, or fixing defects found in the pilot term. Those are in the packages above.

**Verdict.** The 20-week claim is **not supported** for one developer and the full scope. It is plausible only for a **smaller scope** (section 6) or with a **larger team** (section 5).

## 5. Scenarios in calendar weeks

Calendar weeks from the first day of coding, excluding legal waiting time.

| Scope | Best case | Expected | Cautious |
|-------|-----------|----------|----------|
| R1 only, one developer | 60 | 101 | 140 |
| R2 only, one developer | 28 | 49 | 67 |
| R1 and R2, one developer | 88 | 150 | 206 |
| R1 only, two developers (factor 1.7) | 35 | 60 | 82 |
| R2 only, two developers | 17 | 29 | 39 |
| R1 and R2, two developers | 52 | 88 | 121 |

The factor 1.7 for two developers is an assumption (communication and merge overhead). It is not measured. Weeks for R1 and R2 together are computed from the summed days and rounded once, so they can differ by 1 from the sum of the two rows above.

**Sensitivity of R1, expected days, one developer** (calendar weeks):

| Productive build days per week | Rework 10 percent | Rework 20 percent | Rework 30 percent |
|---|---|---|---|
| 3.0 | 124 | 135 | 146 |
| 3.5 | 106 | 116 | 125 |
| 4.0 | 93 | 101 | 110 |
| 4.5 | 83 | 90 | 98 |

A 25 percent productivity gain (for example from a good component library and generated forms) means work is done 1.25 times as fast, so the expected 101 weeks for R1 become 101 / 1.25 = about 81 weeks. (Taking 25 percent off the duration, 0.75 x 101, would be 76 weeks and is not what "25 percent faster" means.) It does not bring R1 near 20 weeks.

## 6. Slices, a smaller first scope and the committed date

R1 is built in six slices so that something usable exists early and the pilot can start before everything is done ([pilot-plan.md](pilot-plan.md)). The student register is now part of S2 and S3, and the hosting stage gates are part of S1.

| Slice | Packages | Expected days | Calendar weeks, expected | Cumulative week, expected | Cumulative week, cautious |
|---|---|---|---|---|---|
| S1 Foundation, accounts, hosting stages | WP-01, WP-02, WP-03, WP-04, WP-05, WP-34 | 66 | 22 | 22 | 30 |
| S2 Structure and student register | WP-06, WP-07, WP-30, WP-31 | 47 | 16 | 37 | 51 |
| S3 Attendance, student tracking, readiness | WP-08, WP-09, WP-32, WP-33, WP-35 | 45 | 15 | 52 | 72 |
| S4 Lessons and documents | WP-10, WP-11 | 31 | 10 | 62 | 86 |
| S5 Follow-up, announcements, dashboards, reports, notifications | WP-12, WP-13, WP-14, WP-15, WP-16 | 60 | 20 | 82 | 113 |
| S6 Language, tests, security review, pilot preparation | WP-17, WP-18, WP-19, WP-20 | 58 | 19 | 101 | 140 |

Before the re-plan the slices were S1 58 days (week 19), S2 32 (30), S3 24 (38), S4 31 (48), S5 60 (68), S6 50 (84), with cautious weeks 26, 41, 51, 65, 93, 116.

**Attendance-first path.** Attendance needs only the year, terms, streams, holidays and the student roll. The timetable, topics and duty roster are needed only by lessons. If these three parts of WP-06 (about 13 of its 23 expected days, and about 20 of its 35 High days) move from S2 to S4, a school can start a **pilot stage A (roll, attendance and staff attendance, with student tracking)** at expected week 48 instead of week 52 (cumulative 158 days less 13 is 145 days, 145 x 1.2 / 4.0 x 1.1 = 47.9). The cautious week moves from 72 to 66 (184 cautious days x 1.3 / 4.0 x 1.1 = 65.8). **Before the register re-plan the same stage A was week 33 expected and week 45 cautious**, so real use by one developer moves about 15 weeks later and now sits about 11 months after the first line of code. Lessons, follow-up and reports then arrive in stage B and C.

**Smaller stage A, Must only.** Without the derived measures (WP-33, Should) stage A is 135 days, **expected week 45** (135 x 1.2 / 4.0 x 1.1 = 44.6) and **cautious week 61** (171 cautious days). That is the earliest real use of the student register with attendance. It is still 12 weeks later than the plan before the re-plan (week 33).

**Commitment rule.** There are two dates and they are never mixed. The **commitment date** told to the school and the sponsor is the **cautious** week of the slice (30 percent rework, half way to High). The **internal plan date** is the expected week plus the 20 percent risk buffer. For all of R1 the internal plan is 101.3 x 1.2 = about 122 weeks and the commitment is 140 weeks. For stage A the internal plan is 47.9 x 1.2 = about 57 weeks and the commitment is about week 66. For the smaller stage A the internal plan is 44.6 x 1.2 = about 53 weeks and the commitment is week 61. The commitment is the later of the two in every case. These are **planning figures**, to be replaced by velocity after slice S1.

### Options to shorten the plan

| Option | Effect | Cost or risk |
|--------|--------|--------------|
| Second developer from the start | R1 about 40 percent shorter (section 5: factor 1.7), 101 expected weeks become 60 | Budget. Needs the module boundaries of WP list. Do not add a third |
| Cut scope to the attendance and student register product | Stage A only: expected week 45 to 48 (section 6) | Follow-up and lesson tracking (goals G-02, G-03) come later. Approvers' queue stays |
| Defer the derived measures (WP-33, Should) | Saves 10 expected days, about 3 weeks. R1 becomes 98 weeks, stage A week 45 | At-risk list, statistics card, dismissal and thresholds wait. The roll, guardians, events and attendance history stay. The views already exist in the draft schema, so no design is lost |
| Use `lesson_entry_mode = academic_office` in the pilot | Saves nothing in build, saves training and phone dependence | The Chief's office keys the data. See OQ-009 |
| Defer S5 reports to CSV export plus 3 printed layouts | Saves about 10 days | Reports (FR-RPT-002 to 004) are Must in R1. Needs a decision to downgrade. Not recommended |
| Defer two-factor UI | Saves 4 to 6 days | FR-AUT-005 is Must for admins. Do not defer (NFR-SEC, threat model) |

## 7. Non-build critical path (elapsed time, runs in parallel)

| Task | Owner | Needed before | Duration |
|------|-------|---------------|----------|
| Lawyer engaged, scope agreed (OQ-001, OQ-002, OQ-004, OQ-006, OQ-013) | Product owner | Week 1 | Not estimated. Depends on the firm |
| PDPC registration of the operator (documents: TIN, BRELA certificate and audited report for a private organisation, per the PDPC page) | Product owner | Any processing of real student data | **Unknown.** The PDPC page gave no processing time. Ask. Plan at least 2 months until known (Low confidence, an assumption) |
| Cross-border transfer permit, if hosting outside Tanzania ([ADR-0006](../decisions/0006-hosting-and-data-residency.md)) | Lawyer | Real data on Supabase | **Unknown** |
| Stage 0 to Stage 1 gate: paid Supabase plan with daily backups, processing agreement signed, restore drill passed (NFR-AVA-005, NFR-AVA-006, NFR-PRI-009, AT-142; see [pilot-plan.md](pilot-plan.md) section 2) | Product owner with the developer | The first import of a real roll, guardian or name | Plan switch is same day. The agreement and the drill depend on the lawyer and on WP-34. The Pro price is in [hosting-and-costs.md](../03-architecture/hosting-and-costs.md) |
| Pilot agreement with Nundu Secondary School (AS-02) | Product owner | Start of pilot | About 2 to 4 weeks (assumption) |
| Device and network survey at the pilot school (OQ-010) | Product owner | Week 4 (so NFR-PER targets can be fixed) | 1 week |
| Kiswahili copy review by two teachers (OQ-031) | Product owner | S1 screens, then each slice | 2 days per slice |
| External penetration test (NFR-SEC-009) | Product owner | First paying school (R2) | 2 to 4 weeks elapsed (assumption), vendor to be chosen |

## 8. Backlog

Epics with requirements, priority, packages and expected days (after the re-plan of 2027-01-01). Stories are short titles, each one an independently testable increment. All story acceptance tests are in [acceptance-test-catalogue.md](../07-quality/acceptance-test-catalogue.md). Story IDs are `US-<epic>-<n>`.

| Epic | Name | Requirements | Pri | Rel | Packages | Exp. days | Stories |
|------|------|--------------|-----|-----|----------|-----------|---------|
| E01 | Foundation | NFR-MNT-001, NFR-MNT-002, FR-SCH-001 to 003 | M | R1 | WP-01, WP-02, WP-04 | 29 | US-E01-1 repository and CI. US-E01-2 first migration applies on an empty project. US-E01-3 create school by `platform_admin`. US-E01-4 school profile and settings |
| E02 | Accounts and access | FR-AUT-001 to 005, FR-AUT-008, FR-USR-001 to 004, 006, 007, 009 | M | R1 | WP-03, WP-05 | 31 | US-E02-1 sign-in. US-E02-2 reset by code. US-E02-3 temporary password and first change. US-E02-4 admin two-factor. US-E02-5 create staff. US-E02-6 assign roles with scope and dates. US-E02-7 delegation. US-E02-8 suspend, deactivate |
| E03 | School structure | FR-ORG-001 to 007 | M | R1 | WP-06 | 23 | US-E03-1 year and terms. US-E03-2 streams and subjects. US-E03-3 topics CSV import. US-E03-4 timetable with clash check. US-E03-5 duty roster and holidays |
| E04 | Student register | FR-STU-001 to 009, FR-STU-014 | M | R1 | WP-07, WP-30, WP-31 | 24 | US-E04-1 add and edit students with name parts. US-E04-2 enrol in a stream. US-E04-3 roll import with preview and duplicates. US-E04-4 status events: transfer, promotion, repeat, graduation, discontinuation, readmission. US-E04-5 guardians and consent reference. US-E04-6 profile with timeline |
| E05 | Attendance | FR-ATT-001 to 006, 008 to 013, FR-STF-001 to 005 | M | R1 | WP-08, WP-09 | 24 | US-E05-1 mark a stream. US-E05-2 submit. US-E05-3 review queue, approve, return. US-E05-4 fallback levels. US-E05-5 correction by revision. US-E05-6 unsubmitted streams. US-E05-7 absentee list. US-E05-8 staff attendance |
| E06 | Lessons | FR-LES-001 to 010, 012 | M | R1 | WP-10 | 21 | US-E06-1 today view. US-E06-2 record taught. US-E06-3 record not taught. US-E06-4 exercises. US-E06-5 review. US-E06-6 revision. US-E06-7 period status view. US-E06-8 My information. US-E06-9 topic coverage |
| E07 | Documents | FR-DOC-001 to 005 | M | R1 | WP-11 | 10 | US-E07-1 upload plan. US-E07-2 review and return. US-E07-3 paper-only flag. US-E07-4 compliance view |
| E08 | Follow-up | FR-FUP-001 to 010 | M | R1 | WP-12 | 14 | US-E08-1 case created. US-E08-2 explanation and promise. US-E08-3 teacher report. US-E08-4 confirm or waive. US-E08-5 overdue alert. US-E08-6 head comment and close |
| E09 | Communication | FR-ANN-001, 002, FR-NTF-001 | M | R1 | WP-13, WP-16 (part) | 9 | US-E09-1 announcements. US-E09-2 conduct report. US-E09-3 in-app notification list |
| E10 | Dashboards and reports | FR-RPT-001 to 004, 007, 008 | M | R1 | WP-14, WP-15 | 32 | US-E10-1 twelve dashboards. US-E10-2 evening report. US-E10-3 attendance reports. US-E10-4 teaching reports. US-E10-5 staff, absentee and conduct reports |
| E11 | Audit, privacy, retention | FR-AUD-001, 002, FR-PRV-001, 002, FR-RPT-006 | M | R1 | WP-16 (part) | 5 | US-E11-1 audit viewer. US-E11-2 privacy notice. US-E11-3 retention job |
| E12 | Quality and pilot | NFR-USE-001, NFR-PER-001 to 007, NFR-SEC-001 to 007 | M | R1 | WP-17, WP-18, WP-19, WP-20 | 58 | US-E12-1 language strings. US-E12-2 accessibility and low-end pass. US-E12-3 end-to-end tests. US-E12-4 security self-review. US-E12-5 pilot data import and training |
| E13 | Android and push | FR-NTF-002, NFR-USE-002 | S | R2 | WP-21 | 16 | US-E13-1 Capacitor shell. US-E13-2 store release. US-E13-3 push |
| E14 | Offline | FR-SYN-001 to 004, NFR-OFF-001 to 003 | S | R2 | WP-22 | 37 | US-E14-1 local drafts. US-E14-2 idempotent submit. US-E14-3 conflict screens. US-E14-4 reference cache |
| E15 | PDF | FR-RPT-005 | S | R2 | WP-23 | 16 | US-E15-1 client PDF. US-E15-2 merged PDF |
| E16 | SMS | FR-NTF-003, NFR-COS-002 | C | R2 | WP-24 | 8 | US-E16-1 gateway. US-E16-2 cap and delivery status |
| E17 | School lifecycle | FR-USR-005, 008, FR-ORG-008, 009, FR-LES-011, FR-FUP-008, 009, FR-SCH-004, 005, FR-PRV-003, 004 | S | R2 | WP-25, WP-26 | 39 | US-E17-1 rollover and bulk promotion. US-E17-2 cover timetable. US-E17-3 school export and deletion. US-E17-4 support grant. US-E17-5 data-subject export |
| E18 | Hardening | FR-DOC-007, NFR-SEC-008 to 010, NFR-SCL-001, 002, NFR-AVA-001 to 004 | S | R2 | WP-27, WP-28 | 27 | US-E18-1 upload checks. US-E18-2 penetration test fixes. US-E18-3 load test. US-E18-4 monitoring and restore drill |
| E19 | Absent-student follow-up | FR-ATT-007 | S | R2 | WP-29 | 5 | US-E19-1 record contact and outcome. US-E19-2 next-action list for the discipline masters |
| E20 | Student tracking | FR-STU-009 to 013 | M, S | R1 | WP-32, WP-33 | 18 | US-E20-1 tick the absentees with context. US-E20-2 student attendance history. US-E20-3 derived statistics card. US-E20-4 at-risk list. US-E20-5 dismiss a flag. US-E20-6 thresholds of the school |
| E21 | Hosting stages and breach readiness | NFR-AVA-005 to 007, NFR-PRI-007, 009, 010 | M | R1 | WP-34, WP-35 | 9 | US-E21-1 daily dump to R2 and the missing-dump alert. US-E21-2 restore drill. US-E21-3 Stage 0 to Stage 1 gate checklist. US-E21-4 breach rehearsal. US-E21-5 pseudonymise guardians and event reasons |

Epic days are the sum of the expected days of the packages (rounded rows of section 3). WP-16 is shared by two epics and is split 5 and 5 by judgment (E09 and E11), so it is counted once in the total. The epics E01 to E12 plus E20 and E21 add up to 307 days, which is the R1 expected total of section 3 (307). The epics E13 to E19 add up to 148 days, which is the R2 expected total (148). The two epics E20 and E21 are new in the re-plan, E04 grew from 9 to 24 days and E12 from 50 to 58. Every total, week figure and epic sum in this file was recomputed from the rows of section 3 by script when it was last edited, using the rounding rule of section 1, item 3.

## 9. How to update this file

After slice S1 (about 5 months), replace the Likely values with **measured** days per package, recompute the velocity factor (measured days divided by estimated days), and re-issue the table. Record the change in this file with the date. If the velocity factor is above 1.3, act on the options in section 6 **before** the pilot, not after.
