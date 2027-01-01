# Pilot plan

The pilot is release R1 used for real at **one** school for **one full term** (AS-02). The school named in the source is Nundu Secondary School. Nothing here is agreed with that school yet. The pilot agreement is a required item (section 2).

Related: [estimates.md](estimates.md) for dates, [training-and-onboarding.md](training-and-onboarding.md), [legal-checklist.md](legal-checklist.md) for Gate 1, [risk-register.md](../07-quality/risk-register.md), goals G-01 to G-10 in [goals-and-non-goals.md](../01-vision-and-scope/goals-and-non-goals.md).

## 1. Aims of the pilot

| Aim | Question answered |
|-----|-------------------|
| Fit | Do the roles, review chain and fallback match how the school really works (AT-024 to AT-029)? |
| Adoption | Do teachers and reviewers do the work in the app instead of on paper (AS-07, AS-16)? |
| Speed | Can a class teacher submit a stream in two minutes and record a lesson in one (NFR-USE-003)? |
| Devices and network | What phones and connections exist, and do the performance targets hold (OQ-010, NFR-PER-001 to 005)? |
| Data quality | Are the roll, timetable and syllabus importable with acceptable effort (OQ-007, FR-STU-003, FR-ORG-004)? |
| Safety | Did any cross-school leak, wrong approval or privacy incident occur (must be zero)? |
| Cost | What is the real effort per week of support and what does the school want to pay (OQ-014)? |

## 2. Preconditions (Gate 1: real data allowed)

All of these are required before any real student name is entered. They are owned by the product owner, with the lawyer.

| # | Precondition | Evidence | Note |
|---|--------------|----------|------|
| 1 | Written pilot agreement with the school: purpose, duration, data, roles, who may stop the pilot, data return and deletion at the end, free of charge during the pilot | Signed document | AS-02 |
| 2 | Processing agreement: school is controller, operator is processor (AS-11, NFR-PRI-004) | Signed document | Lawyer drafts |
| 3 | Lawyer's written view on the operator's registration status and any pilot exception (OQ-001) | Note on file | If the answer is "register first", the pilot waits for registration |
| 4 | Hosting region and transfer route decided (OQ-002, [ADR-0006](../decisions/0006-hosting-and-data-residency.md) status changes from Proposed to Accepted) | ADR | |
| 5 | Privacy notice text reviewed by the lawyer in both languages (NFR-PRI-008, FR-PRV-001) | Reviewed text | |
| 6 | Breach response contacts and notification route agreed ([monitoring-and-incidents.md](../08-operations/monitoring-and-incidents.md)) | Contact list | |
| 7 | Retention defaults accepted for the pilot, or provisional periods written into the agreement (OQ-006) | Agreement clause | |
| 8 | Break-glass key custody procedure written ([environments-and-ci.md](environments-and-ci.md) section 4) | Procedure | |
| 9 | First restore drill done on staging ([backup-and-restore.md](../08-operations/backup-and-restore.md)) | Drill report | |
| 10 | Production project on a paid plan, not the free plan (NFR-AVA-005) | Plan screenshot | |

Until Gate 1 passes, the school can see the product **with synthetic data only** (a demo school). That is allowed and useful for training.

## 3. Stages

The build slices are in [estimates.md](estimates.md) section 6. The pilot follows them.

| Stage | Scope | Starts when | Paper registers | Length |
|-------|-------|-------------|-----------------|--------|
| 0 Demo | Demo school with synthetic data. Walk-through by role. Device and network survey (OQ-010) | S1 done | Unchanged | 2 to 3 weeks, in parallel with build |
| A Attendance | Year, terms, streams, roll, attendance with review, staff attendance, unsubmitted list, attendance reports | S1 to S3 done and Gate 1 passed | **Kept in parallel.** Class teachers enter in the app and the register stays the official record | At least 4 school weeks |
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
| Data import | Roll and timetable imported from school files with a preview (FR-STU-003, FR-ORG-004), then checked by the class teachers for their own stream |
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
| The pilot school keeps paper as the only official record and the app becomes double work | Stage plan keeps the paper register in A and B, and the aim is to earn retirement in C |
| Developer is the only support | Hours are limited and published, and a second person is named for cover before R2 |

Full list with owners and scores: [risk-register.md](../07-quality/risk-register.md).
