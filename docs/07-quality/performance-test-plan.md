# Performance test plan

Requirements: NFR-PER-001 to NFR-PER-005, NFR-SCL-001, NFR-SCL-002, NFR-AVA-001. Budgets and arithmetic come from [accessibility-and-low-end-devices.md](../05-ux/accessibility-and-low-end-devices.md) section 3 and [scalability-and-cost.md](../03-architecture/scalability-and-cost.md). The real devices and speeds at the pilot school are unknown (OQ-010), so the profile below is a **planning value** to be replaced by measurement.

## 1. Conflict in the budgets, resolved in the requirements (OQ-033)

NFR-PER-001 needs the sign-in page in 8 s at 400 kbit/s and 400 ms round trip. NFR-PER-002 as first written allowed 500 KB of route data for every route. At 400 kbit/s, 500 KB takes 500 x 1024 x 8 / 400,000 = 10.2 s, so the two figures cannot both hold for one page. NFR-PER-002 now states the budget per route, and the plan uses it (OQ-033, confirm on real devices under OQ-010):

| Budget | Value | Transfer time at 400 kbit/s | Note |
|--------|-------|-----------------------------|------|
| Sign-in route, all bytes | 250 KB or less | 5.1 s | Plus about 4 round trips of 0.4 s = 1.6 s, total about 6.7 s before parse, leaving about 1.3 s for parse and paint |
| Sign-in JavaScript | 150 KB or less compressed | 3.1 s | Part of the 250 KB |
| Initial JavaScript, main route | 200 KB or less compressed (NFR-PER-002) | 4.1 s | Loaded once, then cached by the service worker |
| Whole main route data | 500 KB or less (NFR-PER-002) | 10.2 s | Only on the first visit. The shell is cached after sign-in, so repeat visits should meet 3 s (NFR-PER-001) |
| Lazy PDF library and font subset | 400 KB or less | 8.2 s | Loaded only when PDF is pressed ([reports-and-pdf.md](../03-architecture/reports-and-pdf.md)) |

If OQ-033 is decided otherwise, change this table and the CI size check together.

## 2. Reference conditions

| Item | Value |
|------|-------|
| Device | One real Android phone of the lowest class the pilot school uses. Until known: 2 GB RAM, Android 8.0 or later, 360 dp wide screen. Also one 320 dp emulator run |
| Browser | Chrome (version from the last 3 years). Spot check on Firefox and Samsung Internet |
| Network profile A | 400 kbit/s, 400 ms round trip, throttled by browser tools and repeated once with a real throttled access point |
| Network profile B | 1 Mbit/s, 150 ms, as a "better" case |
| Network profile C | Offline and flaky (drops for 10 s) for R2 |
| Runs | 5 cold and 5 warm loads, **median** reported, with the worst value kept |
| Server | Staging project of the same plan and region as production |
| Data | Generated design-target school (1,500 students, 40 streams, 375,000 marks a year, three years live) |

Device models are not named because none was verified. When the device survey is done (OQ-010), record the models here.

## 3. Client scenarios

| ID | Scenario | Budget | Requirement | Test |
|----|----------|--------|-------------|------|
| P-01 | Cold load of the sign-in page, profile A | 8 s or less median | NFR-PER-001 | AT-107 |
| P-02 | Warm load of sign-in, profile A | 3 s or less | NFR-PER-001 | AT-107 |
| P-03 | Bundle sizes checked in CI | Sign-in 250 KB, 150 KB JS, main JS 200 KB | NFR-PER-002 | AT-107 |
| P-04 | Open attendance form of 60 students | 2 s or less | NFR-PER-003 | AT-108 |
| P-05 | Submit attendance for 60 students | 3 s or less | NFR-PER-003 | AT-108 |
| P-06 | Approval queue with 50 items, open and approve one | 3 s open, 2 s approve (proposal) | Usability | To add |
| P-07 | Lesson form open and save | 2 s open, 2 s save (proposal) | NFR-USE-003 | To add |
| P-08 | Dashboard of each role, warm | 3 s or less (proposal) | G-06 | To add |
| P-09 | A report with 250 rows on a phone | 5 s or less to first rows (proposal) | NFR-PER-004 | To add |
| P-10 | First PDF (library and fonts load) | 15 s or less on profile A (proposal, 400 KB = 8.2 s transfer plus generation) | FR-RPT-005 | To add |
| P-11 | Memory: 30 minutes of normal use on the 2 GB device | No out-of-memory kill, JS heap below a set value chosen from the first run | NFR-PER-005 | To add |
| P-12 | Layout at 320 dp and 200 percent text | No horizontal scroll on main screens | NFR-PER-005 | AT-108 |

Items marked "proposal" are **not** in the requirements. If the product owner accepts them, add them as NFRs. Otherwise they stay as internal targets.

## 4. Server scenarios

| ID | Scenario | Budget | Requirement |
|----|----------|--------|-------------|
| S-01 | Term attendance report, 1,500 students, 3 years of data | 5 s or less on the online path | NFR-PER-004 (AT-109) |
| S-02 | Evening report tick for 50 schools at 16:30 | Completes within the 5 minute tick, idempotent | [notifications.md](../03-architecture/notifications.md) |
| S-03 | Review queue query with 10,000 rows of history | 300 ms or less (proposal) | Indexes in [scalability-and-cost.md](../03-architecture/scalability-and-cost.md) section 4 |
| S-04 | Per-student history across 3 years | 500 ms or less (proposal) | Index `(school_id, student_id, day)` |
| S-05 | Archive job for one school-year | Completes outside school hours | [retention-and-archive.md](../04-data/retention-and-archive.md) |
| S-06 | Explain plans of the 20 most used queries | No sequential scan on tables above 100,000 rows | Review before release |
| S-07 | Student list of a school of 1,500, paged by 50, with search by name or admission number | 2 s or less on the online path | NFR-PER-006 (AT-145) |
| S-08 | At-risk list of the whole school (view `student_at_risk`) over 1,500 students with 250 marked days a year for 3 years (1,125,000 mark rows) | 3 s or less. If it fails, compute one stream at a time (derived-student-measures.md section 1) | NFR-PER-006 (AT-145) |
| S-09 | Derived card of one student (three views, one student id) | 1 s or less. Served by the index `attendance_marks_student_idx` | NFR-PER-006 (AT-145) |
| S-10 | Roll import of 1,500 rows: preview, then load with one admission event and one enrolment per student | Preview 10 s or less, load 60 s or less. 2,001 rows refused | NFR-PER-007 (AT-145) |

## 5. Load test

| Item | Setting |
|------|---------|
| Goal | Show that the morning peak of NFR-SCL-002 works, and find the first limit |
| Population | 20 schools, 80 class teachers each, 1,600 users. Each user signs in, opens the attendance form and submits within a 30 minute window with random arrival |
| Expected rate | 1,600 submits in 30 minutes, about 0.9 per second average. Bursts of about 10 per second modelled by arrival clustering at 07:45 to 08:15 |
| Second run | 2x load (NFR-SCL-001 says load test at twice the design) |
| Background | Reviewers approve at 0.5 per second, dashboards refresh, evening report tick |
| Measures | Error rate, p50 and p95 latency per function, database connections in use and pooler waits, CPU, memory, disk growth |
| Pass | No failed submit, p95 submit under 3 s at the server, no pooler exhaustion, zero cross-tenant reads (the isolation suite runs during the load) |
| Plan | Production-like Pro plan with the compute size to be decided. Connection limits per compute size are in the [Supabase pricing page](https://supabase.com/pricing) and are listed in [scalability-and-cost.md](../03-architecture/scalability-and-cost.md) (retrieved 2027-01-01). Run on Small first, then Medium, to learn the step |
| Tool | A scripted HTTP load tool against the gateway (candidate k6, verify). Login tokens pre-created, because sign-in rate limits would block a burst of fake sign-ins (NFR-SEC-006) |
| When | Before R2 completes, and repeated after any schema change that touches a hot table. The R1 pilot has one school, so a smaller smoke run (1 school, 80 users) is enough for R1 |

Expected, by design: the constraint is connection count and not CPU ([scalability-and-cost.md](../03-architecture/scalability-and-cost.md) section 3). The test proves or disproves this.

## 6. Availability measurement

An external probe (not inside the provider) checks the sign-in page and one authenticated API health function every minute between 06:00 and 18:00 East Africa Time on school days. The monthly figure is compared with 99.5 percent (NFR-AVA-001). Alerts and owner are in [monitoring-and-incidents.md](../08-operations/monitoring-and-incidents.md).

## 7. Reporting results

Each run is recorded as a table in the release notes.

| Field | Content |
|-------|---------|
| Date, build, environment | |
| Device, browser, network profile | |
| Scenario ID | P-xx or S-xx |
| Runs, median, worst | |
| Budget and pass or fail | |
| Action if fail | Cut bundle, lazy load, index, query change, or change the budget through an NFR change and OQ |

A failed client budget blocks the release for the affected screen. A failed server budget opens a defect S2.

## 8. Changes after the pilot

After stage 0 of the pilot ([pilot-plan.md](../06-delivery/pilot-plan.md)) the device survey replaces the planning profile. Record the median phone and the measured download speed at the school, recompute the table in section 1 and close OQ-010 and OQ-033.
