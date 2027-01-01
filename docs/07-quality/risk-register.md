# Risk register

Risks to delivery, quality, legal position and operation. Scoring is **likelihood (1 to 5) times impact (1 to 5)**, with High at 15 or more, Medium 8 to 14, Low under 8. **All scores are judgments of the planning team** without data. Re-score at the end of each slice and at each gate. The register is also an input to [pilot-plan.md](../06-delivery/pilot-plan.md), the [security review](security-review-checklist.md) and the [DPIA](data-protection-checklist-and-dpia.md).

Risks with impact 5 are reviewed at every gate whatever their score, because a low likelihood does not make a child data exposure acceptable.

Scale for likelihood: 1 rare, 2 unlikely, 3 possible, 4 likely, 5 expected. Scale for impact: 1 negligible, 2 minor, 3 moderate (a release slips or a school is annoyed), 4 major (pilot fails or a school is harmed), 5 severe (child data exposed, legal breach, loss of data, project stops).

## 1. Ranked list

| ID | Risk | Area | L | I | Score | Level | Mitigation | Owner | Early warning |
|----|------|------|---|---|-------|-------|------------|-------|---------------|
| R-01 | Schedule: one developer cannot deliver R1 in the time expected. The source's 20 weeks is about one fifth of the bottom-up expectation: 101 expected weeks and 140 cautious for R1 after the student register moved in (84 and 116 before) | Delivery | 5 | 4 | 20 | High | Re-estimate after slice S1 (66 expected days, week 22). Attendance-first pilot: stage A at expected week 48, or week 45 if the derived measures wait. Second developer decision (R1 60 weeks at factor 1.7). Cut by slice, never by tests or security ([estimates.md](../06-delivery/estimates.md) sections 3.3 and 6). Score unchanged at 5 x 4: the likelihood was already 5 and the impact is the same, but the gap to the source plan grew | Product owner | Velocity factor above 1.3 after S1 |
| R-02 | Legal gate delay: PDPC registration, cross-border permit or lawyer answer takes longer than the build, so real data cannot be used | Legal | 4 | 5 | 20 | High | Start the legal track in week 1 ([legal-checklist.md](../06-delivery/legal-checklist.md)). Synthetic data and demo school meanwhile. Track lead times as soon as they are known | Product owner | No lawyer engaged by week 4 |
| R-06 | Low adoption: teachers keep paper, reviewers do not act, data is incomplete | Adoption | 4 | 4 | 16 | High | Attendance-first pilot with paper kept. Reviewer training first. `academic_office` lesson mode. Weekly liaison review. Measures in [pilot-plan.md](../06-delivery/pilot-plan.md) | Product owner | Attendance submitted by cut-off below 70 percent after 2 weeks |
| R-12 | Key person: all support and knowledge sit with one developer | Organisation | 4 | 4 | 16 | High | Runbook, documented ADRs, second person named for cover before R2, support hours published, school admin handles first line | Product owner | Developer unavailable for more than 3 school days |
| R-15 | Offline sync (R2) is harder than estimated and causes data conflicts | Technical | 4 | 4 | 16 | High | Limit to drafts of attendance and lessons ([ADR-0009](../decisions/0009-offline-sync.md)), idempotency keys, explicit conflict screens, fault tests, a pilot in R1 that shows whether offline is needed | Lead developer | Offline package exceeds 55 days (its High estimate) |
| R-23 | Real student names and guardian phones are loaded while the database is still on the free plan (no backup, pauses after a week idle) or before the legal gate, and are lost or exposed | Privacy, operations | 3 | 5 | 15 | High | Stage gate: real data only on the paid plan with daily backups and after the ADR-0006 gate ([ADR-0019](../decisions/0019-staged-hosting.md), NFR-PRI-009, NFR-AVA-006). The roll import step in [school-lifecycle.md](../08-operations/school-lifecycle.md) repeats the rule. Daily encrypted dump to R2 from day one | Product owner | A roll import planned before the gate checklist is signed |
| R-04 | Hosting region: no provider region in Africa. The permit route is refused or impractical, forcing a move to in-country hosting | Legal, architecture | 3 | 4 | 12 | Medium | ADR-0006 gate. Region chosen once before production. Exit plan and portability rule ([ADR-0005](../decisions/0005-tech-stack.md)). Price self-hosting in [cost-model.md](../08-operations/cost-model.md) | Product owner | Lawyer says permit needed and unlikely |
| R-05 | No independent reviewer. Policy and definer mistakes go unreviewed in a one-person team | Quality | 3 | 4 | 12 | Medium | Reviewer about 2 days per release ([development-process.md](../06-delivery/development-process.md)). Self-review checklist. Mutation checks. External penetration test | Product owner | A release ships without a second review |
| R-09 | Requirements churn from pilot feedback | Scope | 4 | 3 | 12 | Medium | Weekly triage, backlog, change through the product owner, 20 to 30 percent rework allowance | Product owner | Rework share above 30 percent |
| R-13 | Privacy incident: health detail in free text (including the reason of a status event or a flag dismissal), student lists shared on messaging apps | Privacy | 3 | 4 | 12 | Medium | No diagnosis field, advisory warning, watermark, training rule, marker tests, DPIA ([data-protection-checklist-and-dpia.md](data-protection-checklist-and-dpia.md)) | Product owner | Any report of a shared list |
| R-19 | Cost and price: infrastructure and support cost more per school than a school will pay, and no pricing is agreed | Commercial | 3 | 4 | 12 | Medium | [cost-model.md](../08-operations/cost-model.md) with break-even, free pilot term, measure support effort, decide pricing by the end of the pilot | Product owner | Break-even above the price schools accept |
| R-26 | The legal position is wrong: SmartSchool is not only a processor, the basis for children's data and guardian contact is different, or the breach deadline is shorter than the internal 72 hours. Agreements, notices and the runbook need rework | Legal | 3 | 4 | 12 | Medium | Roles are a working assumption ([ADR-0021](../decisions/0021-operator-and-processor-roles.md)), the 72 hours is labelled internal ([ADR-0020](../decisions/0020-breach-notification-policy.md)), the lawyer answers questions 1, 5 and 6 of [legal-checklist.md](../06-delivery/legal-checklist.md) before Stage 1. The data model does not depend on the answer | Product owner | Lawyer note arrives later than the first planned real import |
| R-25 | A derived flag (at risk, truancy pattern) labels a child wrongly, and staff treat it as a verdict | Privacy, quality | 3 | 4 | 12 | Medium | Screens say "a prompt, not a finding". Approved marks only, active students only, dismissal with a reason, thresholds set per school and untuned defaults stated ([derived-student-measures.md](../04-data/derived-student-measures.md)), no flag sent out, pilot review of the thresholds | Deputy head | Teachers report flags that are plainly wrong, or many flags dismissed |
| R-27 | Scope and estimate: the student register, guardians, events and derived measures moved into the core release, so the first release is larger than the earlier plan: **plus 52 expected days (255 to 307, plus 20 percent), plus 17 expected weeks (84 to 101), plus 24 cautious weeks (116 to 140)** | Scope, delivery | 4 | 3 | 12 | Medium | Six new work packages (WP-30 to WP-35) and six grown ones, recomputed in [estimates.md](../06-delivery/estimates.md) section 3.3 and in the [roadmap](../09-roadmap/README.md). Score stays 4 x 3: the effect is now in the plan, what remains is that the 52 days are themselves an estimate with no velocity measured. Derived measures are Should (FR-STU-010 to FR-STU-013, WP-33, 10 days) and can be cut by slice without touching the roll, guardians or events, which brings R1 to 98 weeks, so the cut helps little. The database part already exists in the draft schema and 583 checks | Product owner | Slice S1 (66 expected days) takes more than 1.3 times the estimate |
| R-03 | Cross-school data exposure through a policy, view or definer function mistake | Security | 2 | 5 | 10 | Medium | Database enforced isolation, restrictive floor, composite keys, invoker views, tenant suite on every pull request, mutation checks, independent review and penetration test | Lead developer | Any failing isolation test. Any S1 defect |
| R-24 | Guardian contact is misused or copied by someone with legitimate access (a teacher, a discipline master), or the whole roll is taken by one stolen leader account | Privacy, security | 2 | 5 | 10 | Medium | Role list per field ([roles-and-permissions.md](../02-requirements/roles-and-permissions.md) section 7), class teacher loses access when the student leaves the roll, only `school_admin` writes, two-factor for leaders, no guardian phone in exports, training rule. Reads are not logged (decision open, [security-and-threat-model.md](../03-architecture/security-and-threat-model.md) section 6) | Head teacher | A guardian reports a call from someone unknown |
| R-11 | Data loss or failed restore. Provider backup on Pro keeps 7 days and does not include stored files | Operations | 2 | 5 | 10 | Medium | Daily provider backup, daily logical dump to R2 and daily file copy under operator control, on-demand dump when the provider backup is missing for 36 hours, restore drill each term ([backup-and-restore.md](../08-operations/backup-and-restore.md)) | Lead developer | Drill fails or is skipped |
| R-07 | Devices and connectivity are worse than assumed (AS-05, AS-13, OQ-010) | Technical | 3 | 3 | 9 | Medium | Survey in stage 0. Budgets recalculated. Offline in R2. Shared staff-room device. Data saver mode | Lead developer | Survey shows median phone below 2 GB RAM or speed under 200 kbit/s |
| R-08 | Approvers absent, or fallback used to dodge review | Process | 3 | 3 | 9 | Medium | Delegation, timeout, exclusion, vacancy alert, override with comment and audit ([ADR-0003](../decisions/0003-fallback-approver-design.md)). Report fallback use to leadership | Deputy head | More than 20 percent of items approved at level 2 or above |
| R-17 | The draft schema and suite were validated on a stub, not on real Supabase. Differences show late | Technical | 3 | 3 | 9 | Medium | First CI job on real Supabase in WP-02, expected two edits documented ([04-data README](../04-data/README.md)) | Lead developer | Suite fails on the real stack |
| R-18 | Two-factor lockout, or leaders without a smartphone (OQ-024) | Security, adoption | 3 | 3 | 9 | Medium | Recovery codes, admin-assisted reset, platform admin recovery path, survey, school-supplied phone or SMS factor in R2 | Head teacher | A leader cannot sign in for more than a day |
| R-21 | Scope creep into R3 ideas (fees, mobile money, parent SMS) before R1 is stable | Scope | 3 | 3 | 9 | Medium | Roadmap gates, non-goals, new DPIA and lawyer review for any new purpose | Product owner | A request for fees or parent SMS before Gate 2 |
| R-10 | Provider dependence: Supabase pricing, plan limits or terms change, or the provider is unavailable | Vendor | 2 | 4 | 8 | Medium | Portable Postgres migrations, exit plan, prices re-read each term ([cost-model.md](../08-operations/cost-model.md)), restore drill to a fresh project | Lead developer | Price or limit change notice |
| R-28 | A free plan is used against its terms: Vercel Hobby is non-commercial and lets Hobby content be used for AI training, and other free plans may bar commercial use. The provider closes the project or the content is used | Vendor, legal | 2 | 4 | 8 | Medium | Cloudflare Pages is the primary host. Vercel Hobby only as a non-commercial fallback with synthetic data ([ADR-0019](../decisions/0019-staged-hosting.md)). Terms re-read each term and before the first paying school ([hosting-and-costs.md](../03-architecture/hosting-and-costs.md)) | Product owner | A school is charged before the host plan is checked |
| R-22 | Restoring or moving a region is impossible after creation, so a wrong early choice is costly | Architecture | 2 | 4 | 8 | Medium | Do not create the production project before ADR-0006 is settled. Staging in the same region as production | Product owner | Production project created early |
| R-14 | SMS cost abuse or regulatory problem (sender ID, consent) | Cost, legal | 2 | 3 | 6 | Low | SMS off by default, per-school cap, rate limits, TCRA rules read before enabling (OQ-013, L-20) | Product owner | Monthly SMS spend above cap |
| R-16 | Kiswahili copy is stiff or wrong and lowers trust | Adoption | 3 | 2 | 6 | Low | Owner and two teacher reviewers (OQ-031), glossary, review per slice | Product owner | Users ask for English |
| R-20 | Google Play account type and testing requirements delay the first Android release | Delivery | 3 | 2 | 6 | Low | Decide account type early, read the current Play Console requirements, plan the closed test in R2 | Lead developer | Store review delay |

## 2. Summary by level

| Level | Count | IDs |
|-------|-------|-----|
| High | 6 | R-01, R-02, R-06, R-12, R-15, R-23 |
| Medium | 19 | R-04, R-05, R-09, R-13, R-19, R-26, R-25, R-27, R-03, R-24, R-11, R-07, R-08, R-17, R-18, R-21, R-10, R-28, R-22 |
| Low | 3 | R-14, R-16, R-20 |

## 3. Source-review risks carried over

These come from the review of the source SRS ([00-source-review.md](../00-source-review.md)).

| Source issue | Register entry |
|--------------|----------------|
| SR-053: 20-week plan, one developer | R-01 |
| Hosting and law conflict with the multi-country claim | R-02, R-04 |
| Offline-first without conflict rules | R-15 |
| Free tiers implied for production | R-10, R-11, R-23, R-28 (paid plan required for real data, NFR-AVA-005, NFR-PRI-009) |
| Approver deadlock on absence | R-08 |
| Security through client-side checks | R-03 |

## 4. Review routine

| When | What |
|------|------|
| Weekly in the pilot | Owner of each High risk reports status. Early warnings are checked |
| End of each slice | Re-score, add risks found, close risks that are gone |
| Each gate | Gate decision lists accepted risks with owner and date |
| After each incident | Add or update the linked risk ([monitoring-and-incidents.md](../08-operations/monitoring-and-incidents.md)) |

## 5. Accepted risks

None yet. A risk is accepted only by the product owner in writing, with a date and a review date.
