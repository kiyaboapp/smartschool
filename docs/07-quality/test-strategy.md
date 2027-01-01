# Test strategy

Requirements: NFR-SEC-002, NFR-MNT-001, NFR-MNT-003, NFR-PER-001 to 005, NFR-OFF-001 to 003, NFR-USE-001, NFR-USE-004. The list of tests is in [acceptance-test-catalogue.md](acceptance-test-catalogue.md). This file says how they are built and run. Tool names are **candidates** to confirm when the build starts. No tool version was verified in this session.

## 1. Levels

| Level | Purpose | Where it runs | Speed |
|-------|---------|---------------|-------|
| Static checks | Lint, type check, SQL lint (policy on every tenant table, definer search path, no public execute), secret scan, dependency scan, link and Mermaid check | Every pull request | Seconds to minutes |
| Unit | Pure functions: date and school-day helpers, format helpers, copy coverage, textbook formula, contrast table, sync state machine | Every pull request | Seconds |
| Database suite (SQL) | Tenant isolation, role matrix, state machines, review chains, derived totals, audit rules, retention. Each check sets one person with `set role authenticated` and `request.jwt.claim.sub` | Every pull request, on an empty database built from the migrations | Under a minute (the draft suite runs 561 checks) |
| API and function tests | Workflow functions through the gateway with real JWTs from the identity service, including two-factor level claims | Staging, on merge | Minutes |
| End to end (E2E) | Browser tests of the main flows in both languages on the reference viewport (360 px) | Staging, on merge | Minutes |
| Measured | Performance, bundle size, accessibility scan, TLS scan | Pull request (size), staging (speed), scheduled (TLS) | Minutes |
| Drill | Restore, rollback, breach rehearsal | Each term or release | Hours |
| Manual | Screen reader walk, sunlight check, usability timing, real phone tests | Before the pilot and before each release | Hours |

Candidate tools: a SQL test runner that works with plain PostgreSQL (the draft suite is plain SQL with helper functions in a `tests` schema and needs nothing else), Vitest for unit tests, Playwright for E2E, Lighthouse and axe for accessibility, a load tool such as k6 for the load test. **Verify** that each is maintained, licensed for the use, and runs in CI when the build starts.

## 2. Tenant isolation and role tests (the most important suite)

| Rule | How it is enforced in tests |
|------|-----------------------------|
| Every table with `school_id` has a policy and forced row level security | Structure check T1 runs on every pull request. A new table without a policy fails the build |
| A person of school A reads and writes **zero** rows of school B on **every** table | Test T2 iterates all tenant tables with several roles, and then runs the policy expressions so that a broken policy function shows up as an error and not as "zero rows" |
| Composite keys stop cross-school children | Inserts that mix a school A parent with a school B child must fail (T2) |
| Role matrix | For every role and every resource in [roles-and-permissions.md](../02-requirements/roles-and-permissions.md), one positive and one negative check, generated from a table in the test code, not written by hand. The matrix has 303 entries, so a table-driven test is cheaper than scripts |
| Head sees approved only | AT-004, T4 |
| Student data by role and field | One positive and one negative check per cell of [roles-and-permissions.md section 7](../02-requirements/roles-and-permissions.md#7-student-data-by-role-and-field): guardians, status events, derived measures, flag dismissals, thresholds (AT-124, AT-126, AT-130, AT-136, T21). Known gaps: `head_teacher`, `deputy_head`, `duty_teacher` and `chief_academic` on the student tables are not in T21 yet |
| Derived views | Every derived view is `security_invoker` with no stored measure, and the same fixture is read by each persona (T21.55 to T21.62, AT-136). Thresholds change the result per school and never leak across schools (AT-138) |
| Denied path | A denied action must fail **for the right reason** (permission or policy, not a syntax error). The test helper matches the error text |
| Definer functions | Each function in the definer register has a test that a non-permitted caller cannot use it, a test that it ignores a forged user argument (there is none by design), and a test in a second school |
| Storage | Path forgery, foreign uploads, read by non-owner (T9). Re-run against **real** Supabase storage, because the draft used a stub |
| Support grants | Time box, read only, revoke (T14) |

**Release rule (ADR-0007):** a change that adds a table, a policy, a view or a definer function cannot merge without its tests in the same pull request.

**Known gap.** The draft suite ran on a stubbed identity and storage layer and on one calendar day only ([04-data README](../04-data/README.md)). The first task of WP-18 is to run it on the real Supabase stack, fix the expected two edits and add a second-day run with a fake clock (for timeouts, delegation windows and the archive job).

## 3. State machines

The five state machines (attendance, lesson record, document, missed-lesson case, student status) and the fallback levels are in [state-machines.md](../02-requirements/state-machines.md) and mapped to SQL in [state-diagrams-reference.md](../04-data/state-diagrams-reference.md).

| Technique | Detail |
|-----------|--------|
| Transition table test | For each state machine, enumerate every (state, action, role) triple from the diagram. Allowed triples must succeed. **All other triples must fail.** The number of allowed triples is small, and the table is generated from the diagram file, so diagram and code cannot drift silently |
| Derived states | Display statuses such as "Not entered", "Not taught", "Compensated", "Overdue" are derived. They are tested with a fake clock (before, at and after the boundary) and must be distinct in label and colour (AT-041, BR-013, BR-014) |
| Concurrency | Two reviewers press approve at once. Compare-and-set on `submission_no` means one succeeds (AT-028, T4) |
| Idempotency | Repeating a submit with the same request ID returns the first result (T4, AT-078) |
| Time | The clock is injected. Tests cover the 3 hour, 24 hour and 48 hour review windows, promise overdue, and the archive job date |

## 4. Mutation checks on the security tests

Once per release, run the suite against deliberately broken copies and require failures:

| Mutation | Expected |
|----------|----------|
| Remove the no-self-review condition | T4, T6 fail |
| Widen the head teacher policy on marks to include submitted rows | T4 fails (AT-004) |
| Drop one restrictive tenant floor policy | T2 fails |
| Make a view `security_definer` (no invoker) | T1, T2 fail |
| Add a definer function with a mutable search path | SQL lint fails |
| Remove `force row level security` on one table | T1 fails |
| Let `student_next_status` allow `readmitted` from `active` | T21.27 fails (done once on the draft) |
| Replace the class teacher branch of the guardian and guardian link policies with `true` | T21.14 fails (done once on the draft). Weakening only `guardians_select` is not caught, because the invoker policy of `student_guardians` still filters it (defence in depth) |
| Write a threshold number inside a derived view | T21.7 fails |

These first four were run once on the draft and all were caught ([04-data README](../04-data/README.md)). Automating them as a scheduled job is part of WP-18.

## 5. Offline and sync (R2)

Design: [offline-first-and-sync.md](../03-architecture/offline-first-and-sync.md), [ADR-0009](../decisions/0009-offline-sync.md). Tests are written against the sync state machine with a fake network.

| Fault | Test |
|-------|------|
| Response lost after the server accepted | Retry returns the same result, one record (AT-078) |
| Duplicate delivery | Second submit with the same request ID changes nothing |
| Reordered requests | A revision is never applied before its base |
| Server state changed while offline | Conflict screen, no silent merge (AT-079) |
| Clock skew of the device by hours | Server time decides dates ([ADR-0014](../decisions/0014-time-zone-handling.md)). The draft shows a warning |
| App killed during save | Draft survives restart (NFR-OFF-001) |
| Roll changed while offline | Conflict "roll changed" (S-STA-03) |
| Sign-out with unsent drafts | Clear warning, then wipe (NFR-OFF-003) |
| Storage full on the device | Draft save fails loudly, not silently |

Real-phone tests: airplane mode, weak signal, phone sleep, battery saver. These are Manual and run before each R2 release.

## 6. Load and network

See [performance-test-plan.md](performance-test-plan.md). Summary: a throttled 3G-like profile on a real low-end phone for pages, a seeded database for report queries, a 20 school by 80 teacher morning peak for the submit path at 1x and 2x.

## 7. Accessibility

Targets in [accessibility-and-low-end-devices.md](../05-ux/accessibility-and-low-end-devices.md) (WCAG 2.2 AA mapping). Automated scan on every screen in the screen index on each release. TalkBack walk of the four hardest screens (S-AUT-01, S-ATT-01, S-REV-02, S-LES-02) before the pilot. Text at 200 percent, 320 dp reflow. Contrast table as a unit test over the theme file.

## 8. PDF and reports

| Check | Method |
|-------|--------|
| Figures | Each report layout has a golden dataset. The numbers in the report equal a direct SQL count (the report functions compute in the database, [ADR-0012](../decisions/0012-reports-and-pdf.md)) |
| Approved only | Pending and returned records never enter totals (AT-054) |
| Header | Date range, generated time, cut-off and filters present (AT-067) |
| Fonts | Kiswahili and English text with accents render. No missing glyph boxes |
| Layout | A4, portrait for lists, landscape for wide tables. Black and white print legible |
| Merge | Three reports merge in order with page numbers (AT-075) |
| Size | A merged PDF of a term report stays under the budget in the performance plan |
| Privacy | Exports with names carry the watermark and create an audit event (FR-PRV-004) |

## 9. Test data

| Rule | Detail |
|------|--------|
| Synthetic only | Names, phone numbers and emails are invented. Phone numbers use a reserved test pattern and go to sinks |
| Baseline | School A "Mlimani Secondary" and School B "Bahari Secondary", one person per role, 3 streams, 9 students for the SQL suite. The full E2E baseline has Form I to IV with 40 students in Form II A ([acceptance-criteria.md](../02-requirements/acceptance-criteria.md)) |
| Volume | A generator builds the design-target school: 1,500 students, 40 streams, 250 school days (375,000 marks per year), with guardians, status events, enrolments for 3 years and a roll file of 1,500 rows for the import test (AT-145) |
| Reset | Each test run builds from migrations and seed. No test depends on another |
| No production data | Copying production to staging is forbidden ([environments-and-ci.md](../06-delivery/environments-and-ci.md)) |
| Privacy markers | Fixtures include marker strings in names and reasons, so tests can detect leaks into logs, audit rows, notifications and monitoring payloads (AT-056, AT-118) |

## 10. Defects, severity and exit

| Severity | Definition | Rule |
|----------|------------|------|
| S1 | Cross-school data exposure, wrong person can approve, data loss, privacy breach | Stop release. Incident process ([monitoring-and-incidents.md](../08-operations/monitoring-and-incidents.md)) |
| S2 | A Must requirement fails, data wrong in a report, a role cannot do its daily task | Fix before the release |
| S3 | A Should requirement fails, or workaround exists | Fix in the next release, listed in release notes |
| S4 | Cosmetic, copy | Backlog |

Release exit: no open S1 or S2, all Must tests pass, security review complete, restore drill of the term done, known S3 listed.

## 11. What testing will not show

| Limit | Mitigation |
|-------|------------|
| Real usage patterns at the pilot school | The pilot ([pilot-plan.md](../06-delivery/pilot-plan.md)) |
| Attacks by a skilled outsider | Independent penetration test (NFR-SEC-009) |
| Provider outages and region behaviour | Monitoring, restore drill, exit plan (ADR-0005) |
| Legal correctness | The lawyer ([legal-checklist.md](../06-delivery/legal-checklist.md)) |
| Kiswahili quality | Native-speaker review (OQ-031) |
