# Pilot plan

The pilot is release R1 used for real at **one** school for **one full term** (AS-02). The school named in the source is Nundu Secondary School. Nothing here is agreed with that school yet. The pilot agreement is a required item (section 2).

Related: [estimates.md](estimates.md) for dates (re-issued 2027-01-01 with the student register in R1), [hosting-and-costs.md](../03-architecture/hosting-and-costs.md) for the hosting stages, [training-and-onboarding.md](training-and-onboarding.md), [legal-checklist.md](legal-checklist.md) for Gate 1, [risk-register.md](../07-quality/risk-register.md), goals G-01 to G-10 in [goals-and-non-goals.md](../01-vision-and-scope/goals-and-non-goals.md).

## 1. Aims of the pilot

| Aim | Question answered |
|-----|-------------------|
| Fit | Do the roles, review chain and fallback match how the school really works (AT-024 to AT-029)? |
| Adoption | Do teachers and reviewers do the work in the app instead of on paper (AS-07, AS-16)? |
| Speed | Can a class teacher submit a stream in two minutes and record a lesson in one (NFR-USE-003)? |
| Devices and network | What phones and connections exist, and do the performance targets hold (OQ-010, NFR-PER-001 to 005)? |
| Data quality | Are the roll, guardians, timetable and syllabus importable with acceptable effort (OQ-007, FR-STU-003, FR-ORG-004)? Do class teachers find the at-risk list useful or noisy (FR-STU-011, thresholds untuned)? |
| Safety | Did any cross-school leak, wrong approval or privacy incident occur (must be zero)? |
| Cost | What is the real effort per week of support and what does the school want to pay (OQ-014)? |

## 2. Preconditions (Gate 1: real data allowed)

All of these are required before any real student name or guardian contact is entered. They are owned by the product owner, with the lawyer. The operator is "SmartSchool" ([ADR-0021](../decisions/0021-operator-and-processor-roles.md)). Its registered company name and registration numbers are placeholders until they exist.

| # | Precondition | Evidence | Note |
|---|--------------|----------|------|
| 1 | Written pilot agreement with the school: purpose, duration, data, roles, who may stop the pilot, data return and deletion at the end, free of charge during the pilot | Signed document | AS-02 |
| 2 | Processing agreement: school is controller, operator is processor (AS-11, NFR-PRI-004, ADR-0021, **to confirm with a lawyer**) | Signed document | Lawyer drafts |
| 3 | Lawyer's written view on the operator's registration status and any pilot exception (OQ-001), and PDPC registration of the operator if required | Note on file | If the answer is "register first", the pilot waits for registration |
| 4 | Hosting region and transfer route decided (OQ-002, [ADR-0006](../decisions/0006-hosting-and-data-residency.md) status changes from Proposed to Accepted), with the cross-border permit question answered by the lawyer | ADR | Supabase has no African region ([hosting-and-costs.md](../03-architecture/hosting-and-costs.md) section 8) |
| 5 | Privacy notice text reviewed by the lawyer in both languages, **including the notice to guardians about the student record, guardian contact and derived measures** (NFR-PRI-008, FR-PRV-001, L-09) | Reviewed text | |
| 6 | Breach response contacts and notification route agreed, and the rehearsal done once with the stopwatch (NFR-PRI-007, AT-143, [breach-notification-policy.md](../08-operations/breach-notification-policy.md)). The 24, 48 and 72 hour times are internal policy, and the lawyer confirms whether a legal limit exists | Contact list, rehearsal log | |
| 7 | Retention defaults accepted for the pilot, or provisional periods written into the agreement (OQ-006) | Agreement clause | |
| 8 | Break-glass key custody procedure written ([environments-and-ci.md](environments-and-ci.md) section 4) | Procedure | |
| 9 | The school has its paper form or notice for guardians and a named person who keeps the form reference in the system (FR-STU-006, BR-042, OQ-040) | Form sample, name | |
| 10 | **Stage 0 to Stage 1 gate passed** (section 2.1) | Checklist signed | NFR-AVA-006, NFR-PRI-009, AT-142 |

Until Gate 1 passes, the school can see the product **with synthetic data only** (a demo school with invented names). That is allowed and useful for training. **No real roll is imported before item 10.**

### 2.1 Stage 0 to Stage 1 gate (hosting)

Stage 0 is the free pilot: Cloudflare Pages Free, Supabase Free, dump to R2, synthetic data only. Stage 1 is real data on a paid database plan ([ADR-0019](../decisions/0019-staged-hosting.md)). All rows are required, and the evidence is kept before the first import of a real name.

| # | Check | Evidence | Requirement |
|---|-------|----------|-------------|
| G1 | The production project is on the paid Supabase plan (Pro or better), not the free plan, so it does not pause and has daily backups | Screenshot of the plan page, dated | NFR-AVA-005, BR-049 |
| G2 | The [ADR-0006](../decisions/0006-hosting-and-data-residency.md) gate list is complete (lawyer's note, permit answer, region chosen by measured latency) | ADR status and notes | OQ-002 |
| G3 | Processing agreement signed (item 2 above) | Signed document | NFR-PRI-004 |
| G4 | A restore drill passed: the latest dump from R2 was restored into a fresh project and the row counts matched | Written drill result | NFR-AVA-006, NFR-AVA-007, AT-144 |
| G5 | The daily encrypted dump to the private R2 bucket ran for at least 7 days with the 30 hour alert proven by one skipped day | Job log, alert log | NFR-AVA-007 |
| G6 | The front end is not on a host that bars commercial use (Vercel Hobby is not allowed once the school is a paying school) | Hosting note | NFR-PRI-009, ADR-0019 |
| G7 | Budget for the paid plan and the R2 storage is approved by the product owner (price in [hosting-and-costs.md](../03-architecture/hosting-and-costs.md), re-read before the decision) | Decision note | [cost-model.md](../08-operations/cost-model.md) |

A failed or missing row means the school keeps using synthetic data. The gate from Stage 1 to Stage 2 (own server or nearer host) is a later decision record with a restore rehearsal on the new host (NFR-AVA-006).

## 3. Stages

The build slices are in [estimates.md](estimates.md) section 6. The pilot follows them.

| Stage | Scope | Starts when | Paper registers | Length |
|-------|-------|-------------|-----------------|--------|
| 0 Demo | Demo school with synthetic data. Walk-through by role. Device and network survey (OQ-010) | S1 done | Unchanged | 2 to 3 weeks, in parallel with build |
| A Register and attendance | Year, terms, streams, **student roll with guardians and status events, import of the roll**, attendance with review and ticking absentees, student attendance history, **derived measures and at-risk list (if WP-33 is done)**, staff attendance, unsubmitted list, attendance reports | S1 to S3 done and Gate 1 passed. **Expected week 48 for one developer, week 45 without the derived measures** ([estimates.md](estimates.md) section 6) | **Kept in parallel.** Class teachers enter in the app and the paper register stays the official record. The roll is loaded once by `school_admin` from the school file | At least 4 school weeks |
| B Lessons | Timetable, lesson records, documents, missed-lesson follow-up | S4 and the follow-up part of S5 done | Kept for attendance. Lesson tracking was paper or nothing before | At least 4 school weeks |
| C Full R1 | Announcements, dashboards, evening report, reports, audit viewer | S5 done | Attendance register may be retired at the school's decision (OQ-016) | Rest of the term |

**Each stage starts only when the previous stage has met its exit measures (section 5).** A stage may be repeated.

Term dates are not hard-coded. The school enters them (FR-ORG-001, OQ-011). Because school term dates were not verified ([tanzania-context.md](../01-vision-and-scope/tanzania-context.md), Low confidence), the stage calendar is planned with the school when the agreement is signed. Starting a stage in the last weeks of a term is discouraged.

## 4. Organisation

| Item | Rule |
|------|------|
| School roles | A pilot sponsor (`head_teacher`), the liaison (deputy or chief academic), `school_admin` (a named person who is not the developer) |
| Accounts | Created by the school admin. Temporary passwords, first-sign-in change ([auth.md](../05-ux/screens/auth.md)). Two-factor for `school_admin`. Leadership roles follow FR-AUT-006 (R2), so in R1 the product owner asks them to enrol voluntarily. OQ-024 is a known gap for leaders without a smartphone |
| Support | Hours, channel and response targets in [training-and-onboarding.md](training-and-onboarding.md). Weekly 30 minute review with the liaison |
| Daily check in the first two weeks | The developer checks the queue for stuck items and reads the error monitor |
| Feedback | One list, kept by the liaison, triaged weekly. Changes go through the backlog ([development-process.md](development-process.md) section 7) |
| Data import | Roll (and guardians, entered by `school_admin` from the consent forms) and timetable imported from school files with a preview (FR-STU-003, FR-ORG-004), then checked by the class teachers for their own stream. Real names are loaded only after Gate 1 item 10 |
| Switch-over day | A scheduled day, with the developer on site or on call, paper register kept |
| Stop rule | The sponsor or the product owner may stop the pilot at any time. On a privacy incident the pilot pauses until the incident is closed |

## 5. Measures

Baselines are measured in stage 0 (paper process). The targets below are **proposals**, to be confirmed with the school. Measures come from the system and from a short weekly form, not from memory.

| Measure | How measured | Stage A target | Stage B to C target | Source |
|---------|--------------|----------------|---------------------|--------|
| Attendance submitted by the cut-off | Share of stream-days with a submitted record by 09:30 (school setting, OQ-032) | 90 percent | 95 percent | G-01 |
| Attendance reviewed within the SLA | Share reviewed within 3 hours (level 1 window, ADR-0003) | 85 percent | 90 percent | G-04 |
| Items older than the SLA with no eligible reviewer | Count | 0 | 0 | G-04 |
| Lesson periods with a record within one school day | Share of timetabled periods | Not in scope | 95 percent | G-02 |
| Missed lessons with a follow-up case | Share | Not in scope | 100 percent | G-03 |
| Class teacher attendance time | Timed sample of 5 teachers (median) | 2 minutes or less | 2 minutes or less | NFR-USE-003 |
| Lesson record time | Timed sample (median) | Not in scope | 1 minute or less | NFR-USE-003 |
| Weekly active users per role | Sign-ins of users who hold the role | 80 percent of class teachers | 80 percent of all role holders | AS-16 |
| Support requests per week | Count and type (feeds the [runbook](../08-operations/runbook.md) top 10) | Falling over the stage | Falling | NFR-OPS-003 |
| Cross-school data exposure | Count | 0 | 0 | NFR-SEC-002 |
| Privacy or security incidents | Count, severity | 0 high | 0 high | [monitoring-and-incidents.md](../08-operations/monitoring-and-incidents.md) |
| At-risk list usefulness | Weekly form of the class teachers: flags that led to a contact with the family, and flags judged wrong. The list is a prompt, not a fact about a child | Baseline only, thresholds are defaults | At most 1 of 3 flags judged wrong, or thresholds changed (FR-STU-013) | FR-STU-011 |
| Roll accuracy | Share of the imported roll corrected by class teachers in the first two weeks | 5 percent or less | 2 percent or less | FR-STU-003 |
| Page load on the real phones | Measured on 3 pilot phones | Meets the profile set after OQ-010 | Same | NFR-PER-001 |
| User satisfaction | Five-question form in Kiswahili or English, weekly for the liaison group | Median 4 of 5 or better | Same | |
| Paper agreement | Weekly spot check: 5 streams, app total against the paper register | At most 1 discrepancy per week explained | Same | FR-ATT-002 |

## 6. Exit criteria (Gate 2: end of pilot)

The pilot succeeds when **all** apply at the end of the term.

1. Stage C ran for at least 4 school weeks.
2. All measures in section 5 met their stage B to C targets for the last 4 weeks, or each miss has a written cause and a fix that the sponsor accepts.
3. Zero cross-school leaks, zero high-severity privacy or security incidents, no unreviewed fallback abuse (fallback and override use is reported and explained).
4. The sponsor and the liaison state in writing that they want to continue, or the product owner records why the product should change direction.
5. Open questions OQ-006, OQ-009, OQ-010, OQ-016, OQ-024 and OQ-033 are answered from pilot evidence and recorded as decisions.
6. Cost of support per week is known, and the cost model ([cost-model.md](../08-operations/cost-model.md)) is updated with actuals.
7. Estimates are re-issued with measured velocity ([estimates.md](estimates.md) section 9).
8. Data return or continuation agreed: the school either exports its data and the pilot data is deleted, or the agreement is extended into a normal contract.

If criteria 1 to 3 fail, the pilot is **extended once** for one term with a fix list. If they fail again, the product owner decides whether to stop.

## 7. Risks specific to the pilot

| Risk | Mitigation |
|------|------------|
| Teachers do not use phones for data entry (AS-16, AS-05) | `lesson_entry_mode = academic_office` (OQ-009), shared school device at the staff room for attendance, paper kept in stage A |
| Weak network in classroom blocks | Measure in stage 0. Offline is R2, so a pilot school with no connectivity in the building waits for R2 or enters from the staff room |
| The approver is absent for long | Delegation and fallback (ADR-0003). Measure vacancy alerts |
| The school expects paid features or extra reports | Agreement states scope. Requests go to the backlog |
| Guardians object to their phone number or the child's record in the system | Paper notice and consent reference at admission (FR-STU-006), access by role only, no export of numbers, deletion on request ([data-subject-requests.md](../08-operations/data-subject-requests.md)) |
| The at-risk list is taken as a judgment on a child | The screen says it is a prompt, a flag can be dismissed with a reason, and thresholds belong to the school (FR-STU-012, FR-STU-013). Risk R-25 in the register |
| The pilot runs out of time because the register made R1 larger | The estimate effect is in [estimates.md](estimates.md) section 3.3. Stage A can start without the derived measures, at about week 45 |
| The pilot school keeps paper as the only official record and the app becomes double work | Stage plan keeps the paper register in A and B, and the aim is to earn retirement in C |
| Developer is the only support | Hours are limited and published, and a second person is named for cover before R2 |

Full list with owners and scores: [risk-register.md](../07-quality/risk-register.md).
