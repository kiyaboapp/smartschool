# Documentation index

This index lists every file of the documentation tree. All files are **Done** and linked. The section notes name files that the first plan proposed and that were merged into others.

Start with the [source review](00-source-review.md), then the [requirements](02-requirements/README.md). The [root README](../README.md) has the reading order.

Path names are relative to `docs/`.

## 00 Source review

| File | Status | Purpose |
|------|--------|---------|
| [00-source-review.md](00-source-review.md) | Done | Critique of the source SRS v7.0: 57 findings, decisions, resolution notes after the owner decisions of 2027-01-01 (section I), traceability from every source ID and SQL object. |

## 01 Vision and scope

| File | Status | Purpose |
|------|--------|---------|
| [01-vision-and-scope/vision.md](01-vision-and-scope/vision.md) | Done | Problem, product, principles, growth path. |
| [01-vision-and-scope/goals-and-non-goals.md](01-vision-and-scope/goals-and-non-goals.md) | Done | Goals G-01 to G-10 and explicit non-goals. |
| [01-vision-and-scope/personas.md](01-vision-and-scope/personas.md) | Done | Who uses it, by role. |
| [01-vision-and-scope/tanzania-context.md](01-vision-and-scope/tanzania-context.md) | Done | Education structure, devices, SMS and mobile money, PDPA 2022, hosting. Sources and confidence levels. |
| [01-vision-and-scope/assumptions.md](01-vision-and-scope/assumptions.md) | Done | AS-01 to AS-16. |
| [01-vision-and-scope/open-questions.md](01-vision-and-scope/open-questions.md) | Done | OQ-001 to OQ-043 with recommended defaults. |
| [01-vision-and-scope/glossary.md](01-vision-and-scope/glossary.md) | Done | English, Swahili, definition. |

## 02 Requirements

| File | Status | Purpose |
|------|--------|---------|
| [02-requirements/README.md](02-requirements/README.md) | Done | How requirements are organised, ID rules. |
| [02-requirements/functional.md](02-requirements/functional.md) | Done | FR-* with priority, release and source trace. |
| [02-requirements/non-functional.md](02-requirements/non-functional.md) | Done | NFR-* with measures. |
| [02-requirements/roles-and-permissions.md](02-requirements/roles-and-permissions.md) | Done | The 12 canonical roles and the permission matrix. |
| [02-requirements/state-machines.md](02-requirements/state-machines.md) | Done | Attendance, lesson, document and missed-lesson state diagrams. Fallback approvers. Display semantics. |
| [02-requirements/business-rules.md](02-requirements/business-rules.md) | Done | BR-001 to BR-049. |
| [02-requirements/acceptance-criteria.md](02-requirements/acceptance-criteria.md) | Done | AT-001 to AT-059 and AT-121 to AT-146 (student register) in Given/When/Then. The full catalogue of 140 tests is in 07-quality. |

## 03 Architecture

| File | Status | Purpose |
|------|--------|---------|
| [03-architecture/README.md](03-architecture/README.md) | Done | Overview, reading order, working table names. |
| [03-architecture/context-and-containers.md](03-architecture/context-and-containers.md) | Done | Context, container and database-internal diagrams, deployment view, example data flow. |
| [03-architecture/authorization-and-tenancy.md](03-architecture/authorization-and-tenancy.md) | Done | Tenant key, composite keys, RLS pattern, review function, SECURITY DEFINER rules, platform admin. |
| [03-architecture/identity-and-auth.md](03-architecture/identity-and-auth.md) | Done | Identifiers, sign-in, reset paths, two-factor, sessions. |
| [03-architecture/offline-first-and-sync.md](03-architecture/offline-first-and-sync.md) | Done | Local store, idempotency keys, conflict rules per entity, sync states, clock skew, sequences. |
| [03-architecture/notifications.md](03-architecture/notifications.md) | Done | In-app, push and SMS, quiet hours, evening report scheduling, cost caps. |
| [03-architecture/reports-and-pdf.md](03-architecture/reports-and-pdf.md) | Done | Report computation, PDF options, fonts, merge. |
| [03-architecture/file-storage.md](03-architecture/file-storage.md) | Done | Buckets, paths, policies, upload flow, validation. |
| [03-architecture/audit-and-logging.md](03-architecture/audit-and-logging.md) | Done | Audit log design, soft delete, what logs must never hold. |
| [03-architecture/security-and-threat-model.md](03-architecture/security-and-threat-model.md) | Done | Assets, trust boundaries, STRIDE table, gaps. |
| [03-architecture/privacy-and-data-protection.md](03-architecture/privacy-and-data-protection.md) | Done | Data inventory, children's data, retention, processors, breach flow. |
| [03-architecture/scalability-and-cost.md](03-architecture/scalability-and-cost.md) | Done | Volumes, indexing, scaling steps, verified price inputs. |
| [03-architecture/hosting-and-costs.md](03-architecture/hosting-and-costs.md) | Done | Staged hosting, free-tier limits with sources, risks, exit steps. |

The first plan named `system-context.md`, `tech-stack.md`, `components.md`, `auth-and-tenancy.md`, `offline-sync.md`, `reporting-and-pdf.md` and `deployment.md`. Their content is now in the files above, in [ADR-0005](decisions/0005-tech-stack.md) (stack) and in the delivery section (environments, later pass).

## 04 Data

| File | Status | Purpose |
|------|--------|---------|
| [04-data/README.md](04-data/README.md) | Done | Data section overview, conventions, what was validated and how, decisions that differ from earlier pages, known gaps. |
| [04-data/er-overview.md](04-data/er-overview.md) | Done | All 50 tables and their foreign keys, domain index. |
| [04-data/er-tenancy-identity.md](04-data/er-tenancy-identity.md) | Done | Schools, people, memberships, role assignments, delegations, support grants. |
| [04-data/er-academic-structure.md](04-data/er-academic-structure.md) | Done | Years, terms, levels, streams, syllabus, timetable, holidays, duty roster. |
| [04-data/er-students-enrolment.md](04-data/er-students-enrolment.md) | Done | Students and enrolment history. |
| [04-data/er-attendance.md](04-data/er-attendance.md) | Done | Attendance sessions, marks, approved summaries, staff attendance. |
| [04-data/er-teaching.md](04-data/er-teaching.md) | Done | Lesson records and exercises. |
| [04-data/er-followup-compensation.md](04-data/er-followup-compensation.md) | Done | Missed-lesson cases and their history. |
| [04-data/er-documents.md](04-data/er-documents.md) | Done | Lesson plans and schemes of work with versions. |
| [04-data/er-communications.md](04-data/er-communications.md) | Done | Announcements, duty reports, notifications, delivery queue. |
| [04-data/er-audit.md](04-data/er-audit.md) | Done | Review chains and events, audit log, idempotency receipts. |
| [04-data/data-dictionary.md](04-data/data-dictionary.md) | Done | Every table and column: meaning, type, null, key, privacy class. |
| [04-data/state-diagrams-reference.md](04-data/state-diagrams-reference.md) | Done | Where each state machine lives in the SQL, which function moves it, which test proves it. |
| [04-data/derived-student-measures.md](04-data/derived-student-measures.md) | Done | Definition of every per-student measure, thresholds and settings keys, who may read them, edge cases, punctuality not measured. |
| [04-data/retention-and-archive.md](04-data/retention-and-archive.md) | Done | Retention per table, archive job, deletion, exit, what is not built yet. |
| [04-data/migration-strategy.md](04-data/migration-strategy.md) | Done | Tooling, versioning, expand and contract, rollback, seeding, import from the source schema. |
| [04-data/schema.draft.sql](04-data/schema.draft.sql) | Done | One ordered draft schema. Ran on PostgreSQL 19.0 with a Supabase stub. |
| [04-data/rls-tests.sql](04-data/rls-tests.sql) | Done | 583 checks: tenant isolation, roles, state machines, fallback approvers, school-time deadlines, support grants, storage, audit, student entity and derived measures. All passed. |

The first plan named `data-model.md`, `retention-and-privacy.md` and `migrations.md`. Their content is in the ER files, `retention-and-archive.md` and `migration-strategy.md`.

## 05 UX

| File | Status | Purpose |
|------|--------|---------|
| [05-ux/README.md](05-ux/README.md) | Done | UX principles, file list, counts, decisions made in the mockups, gaps found. |
| [05-ux/information-architecture.md](05-ux/information-architecture.md) | Done | Five areas, navigation rules, navigation per role, coverage of the source screen list. |
| [05-ux/user-flows.md](05-ux/user-flows.md) | Done | Twelve flows as Mermaid diagrams: sign-in, attendance, lessons, follow-up, evening report, offline conflict, onboarding, import, rollover, reports, documents, delegation. |
| [05-ux/design-tokens-and-components.md](05-ux/design-tokens-and-components.md) | Done | Colour tokens with computed contrast ratios, status vocabulary, type scale, spacing, 48 dp targets, components. |
| [05-ux/accessibility-and-low-end-devices.md](05-ux/accessibility-and-low-end-devices.md) | Done | WCAG 2.2 AA mapping, 2 GB RAM and 400 kbit/s budgets, data saver, sunlight and print. |
| [05-ux/i18n-and-copy.md](05-ux/i18n-and-copy.md) | Done | Copy rules, formats, Kiswahili terms, role and reason labels, English and Kiswahili key table. |
| [05-ux/screen-role-matrix.md](05-ux/screen-role-matrix.md) | Done | 108 screens against the 12 roles, generated from the wireframes. |
| [05-ux/screens/README.md](05-ux/screens/README.md) | Done | How to read a screen, Kiswahili variants, index of 108 screens. |
| [05-ux/screens/auth.md](05-ux/screens/auth.md) | Done | Sign in (EN, SW), reset, first sign-in, two-factor, school switch. |
| [05-ux/screens/dashboards.md](05-ux/screens/dashboards.md) | Done | Twelve role dashboards. |
| [05-ux/screens/admin.md](05-ux/screens/admin.md) | Done | Staff, roles, delegation, year and terms, streams, subjects, topics, timetable, cover, duty, holidays, student roll, student import, rollover. |
| [05-ux/screens/platform.md](05-ux/screens/platform.md) | Done | Platform schools list, create school, school status. |
| [05-ux/screens/students.md](05-ux/screens/students.md) | Done | Student list, profile and timeline, add and edit with guardians, status events, roll import, tick absentees, attendance history, at-risk list, derived card, flag dismissal, alert thresholds (EN, SW). |
| [05-ux/screens/attendance.md](05-ux/screens/attendance.md) | Done | Class attendance form (EN, SW), status and correction, submission status, absent students, staff attendance, history. |
| [05-ux/screens/lessons.md](05-ux/screens/lessons.md) | Done | Today's lessons, lesson form, weekly status, documents, compliance, My information. |
| [05-ux/screens/review-and-followup.md](05-ux/screens/review-and-followup.md) | Done | Approval queue (EN, SW), review and return, missed-lesson list and case (EN, SW), make-up report, confirm or waive, Head comment. |
| [05-ux/screens/communications.md](05-ux/screens/communications.md) | Done | Announcements, conduct report (EN, SW), notification list. |
| [05-ux/screens/reports.md](05-ux/screens/reports.md) | Done | Report picker (EN, SW), preview, PDF, merge, and the 12 report layouts including topic coverage. |
| [05-ux/screens/textbooks.md](05-ux/screens/textbooks.md) | Done | Textbook stock, add stock, ratio and shortfall. |
| [05-ux/screens/system-states.md](05-ux/screens/system-states.md) | Done | Offline banner and queue, conflicts, empty, loading, error, permission denied, session, stale data. |
| [05-ux/screens/audit-and-settings.md](05-ux/screens/audit-and-settings.md) | Done | Audit log viewer, profile and language, security, notification preferences, school profile and settings, privacy, export, support access. |

The first plan named `wireframes-auth-and-admin.md`, `wireframes-attendance.md`, `wireframes-lessons.md`, `wireframes-followup.md`, `wireframes-dashboards-and-reports.md`, `copy-en-sw.md` and `accessibility-and-low-bandwidth.md`. Their content is in the `screens/` folder, [i18n-and-copy.md](05-ux/i18n-and-copy.md) and [accessibility-and-low-end-devices.md](05-ux/accessibility-and-low-end-devices.md).

## 06 Delivery

| File | Status | Purpose |
|------|--------|---------|
| [06-delivery/README.md](06-delivery/README.md) | Done | Delivery overview, plan in one picture, decisions needed. |
| [06-delivery/development-process.md](06-delivery/development-process.md) | Done | Team roles, branches, reviews, migration rules, definition of done (13 checks), keeping documents true. |
| [06-delivery/environments-and-ci.md](06-delivery/environments-and-ci.md) | Done | Local, development, staging and production by hosting stage (Cloudflare Pages, Supabase, R2 dump job), CI pipeline, secrets, rollback, Android build and Play fee. |
| [06-delivery/estimates.md](06-delivery/estimates.md) | Done | Bottom-up estimate of 35 work packages with ranges, before and after the student register moved into R1 (255 to 307 days), test of the source's 20-week claim, delivery slices, options, backlog of 21 epics. |
| [06-delivery/pilot-plan.md](06-delivery/pilot-plan.md) | Done | Pilot preconditions (Gate 1) with the Stage 0 to Stage 1 hosting gate, stages A to C, measures, exit criteria (Gate 2), risks. |
| [06-delivery/training-and-onboarding.md](06-delivery/training-and-onboarding.md) | Done | Training per role, materials, schedule, support model, measures. |
| [06-delivery/legal-checklist.md](06-delivery/legal-checklist.md) | Done | What was verified from PDPC pages, what could not be verified, 24 checklist items, questions for the lawyer. |

The first plan named `roadmap.md`, `work-breakdown.md`, `backlog.md`, `definition-of-done.md`, `team-and-roles.md`, `estimation-and-risk.md`, `environments-and-cicd.md`, `branching-and-releases.md`, `rollout-and-pilot.md` and `cost-model.md` in this folder. Their content is in [estimates.md](06-delivery/estimates.md) (estimate, work breakdown, backlog), [development-process.md](06-delivery/development-process.md) (team, branches, releases, definition of done), [environments-and-ci.md](06-delivery/environments-and-ci.md), [pilot-plan.md](06-delivery/pilot-plan.md) and [cost-model.md](08-operations/cost-model.md). The risk register is in [07-quality](07-quality/risk-register.md). The release roadmap itself is in the roadmap section.

## 07 Quality

| File | Status | Purpose |
|------|--------|---------|
| [07-quality/README.md](07-quality/README.md) | Done | Quality overview, what is proven and what is not, gates. |
| [07-quality/acceptance-test-catalogue.md](07-quality/acceptance-test-catalogue.md) | Done | 140 acceptance tests with level and evidence. AT-001 to AT-059 reused, AT-060 to AT-094, AT-101 to AT-120 and AT-121 to AT-146 (student register) added. Coverage of all 75 Must requirements. |
| [07-quality/test-strategy.md](07-quality/test-strategy.md) | Done | Levels, tenant and role tests, state machines, mutation checks, offline, accessibility, PDF, data, defect severity. |
| [07-quality/performance-test-plan.md](07-quality/performance-test-plan.md) | Done | Reference device and network, budgets with arithmetic, client and server scenarios, load test. |
| [07-quality/security-review-checklist.md](07-quality/security-review-checklist.md) | Done | Pre-release checklist by layer, definer register review, penetration test scope. |
| [07-quality/risk-register.md](07-quality/risk-register.md) | Done | 22 risks with likelihood, impact, score, mitigation, owner and early warning. |
| [07-quality/data-protection-checklist-and-dpia.md](07-quality/data-protection-checklist-and-dpia.md) | Done | Privacy duties checklist and DPIA outline with scored risks to individuals. Legal items to verify. |

The first plan named `acceptance-test-catalogue.md` and `data-protection-checklist-and-dpia.md` in this folder (both exist now and are added to the index) and `security-review-checklist.md`, `test-strategy.md` as listed.

## 08 Operations

| File | Status | Purpose |
|------|--------|---------|
| [08-operations/README.md](08-operations/README.md) | Done | Operations overview, operating model, responsibilities. |
| [08-operations/runbook.md](08-operations/runbook.md) | Done | Top 10 support problems, routine tasks. |
| [08-operations/backup-and-restore.md](08-operations/backup-and-restore.md) | Done | What is backed up, retention of copies, restore drill each term, real restore, report template. |
| [08-operations/monitoring-and-incidents.md](08-operations/monitoring-and-incidents.md) | Done | Signals, severity, incident steps, breach notification (deadline to verify), rehearsal. |
| [08-operations/breach-notification-policy.md](08-operations/breach-notification-policy.md) | Done | Internal 72 hour breach policy, roles, templates, evidence log. |
| [08-operations/data-subject-requests.md](08-operations/data-subject-requests.md) | Done | Procedure for access, correction, deletion, restriction. Deadlines to verify. |
| [08-operations/cost-model.md](08-operations/cost-model.md) | Done | Monthly cost per school in TZS and USD, verified and estimated inputs, SMS gateways, break-even. |
| [08-operations/school-lifecycle.md](08-operations/school-lifecycle.md) | Done | Status, onboarding, term start, year end and promotion, leavers, suspension, offboarding and export. |

The first plan named `monitoring-and-alerting.md`, `incident-response.md`, `support-model.md`, `onboarding-a-school.md`, `end-of-year-rollover.md` and `decommission-and-export.md`. Their content is in [monitoring-and-incidents.md](08-operations/monitoring-and-incidents.md) (alerts, incidents, breach), [training-and-onboarding.md](06-delivery/training-and-onboarding.md) (support hours and model) and [school-lifecycle.md](08-operations/school-lifecycle.md) (onboarding, rollover, offboarding).

## 09 Roadmap

| File | Status | Purpose |
|------|--------|---------|
| [09-roadmap/README.md](09-roadmap/README.md) | Done | Releases R1 to R3, gates, order of the R3 candidates, later ideas, sunset and exit. |
| [09-roadmap/textbooks.md](09-roadmap/textbooks.md) | Done | Unambiguous shortfall formula with inputs, rounding and worked examples, ER sketch, screens, estimate. |
| [09-roadmap/student-register-and-parent-sms.md](09-roadmap/student-register-and-parent-sms.md) | Done | Parent SMS and parent portal (R3) after the student register and guardian contact moved into R1: consent per purpose, messages, cost, legal gate. File name kept for link stability. |
| [09-roadmap/exams-and-necta-analysis.md](09-roadmap/exams-and-necta-analysis.md) | Done | Exam and marks model, grading scheme as data, analysis outputs, unverified NECTA rules. |
| [09-roadmap/fees-and-mobile-money.md](09-roadmap/fees-and-mobile-money.md) | Done | Fee ledger first, reconciliation, integrated collection outline, regulatory gates. |
| [09-roadmap/commercial-model-and-go-to-market.md](09-roadmap/commercial-model-and-go-to-market.md) | Done | Assumptions, pricing scenarios, free pilot term, sensitivity, go-to-market. |

## Decisions (ADRs)

| File | Status | Purpose |
|------|--------|---------|
| [decisions/README.md](decisions/README.md) | Done | ADR index, status meanings, open conditions. |
| [decisions/0000-template.md](decisions/0000-template.md) | Done | ADR template. |
| [decisions/0001-docs-only-first.md](decisions/0001-docs-only-first.md) | Done | Documentation first, no code yet. |
| [decisions/0002-canonical-role-model.md](decisions/0002-canonical-role-model.md) | Done | Roles are duties, not titles. |
| [decisions/0003-fallback-approver-design.md](decisions/0003-fallback-approver-design.md) | Done | Fallback without deadlock. |
| [decisions/0004-not-entered-semantics.md](decisions/0004-not-entered-semantics.md) | Done | Not entered is not Not taught. |
| [decisions/0005-tech-stack.md](decisions/0005-tech-stack.md) | Done | Stack choices with alternatives, Capacitor versus PWA, exit plan. |
| [decisions/0006-hosting-and-data-residency.md](decisions/0006-hosting-and-data-residency.md) | Done | Proposed. Regions, no African region, PDPC cross-border permit gate. |
| [decisions/0007-tenant-isolation.md](decisions/0007-tenant-isolation.md) | Done | Shared database, RLS, composite keys, test rule, Tanzania only. |
| [decisions/0008-identity-and-two-factor.md](decisions/0008-identity-and-two-factor.md) | Done | Identifiers, reset paths, TOTP two-factor, recovery. |
| [decisions/0009-offline-sync.md](decisions/0009-offline-sync.md) | Done | Drafts, idempotency, conflict rules, store choice. Release R2. |
| [decisions/0010-student-and-enrolment-model.md](decisions/0010-student-and-enrolment-model.md) | Done | Students, enrolment history, derived attendance totals. Amended by ADR-0018. |
| [decisions/0011-retention-and-archive.md](decisions/0011-retention-and-archive.md) | Done | Live, archive and deleted tiers. Periods provisional (OQ-006). |
| [decisions/0012-reports-and-pdf.md](decisions/0012-reports-and-pdf.md) | Done | Figures in the database, print, client PDF, server merge. |
| [decisions/0013-notification-channels.md](decisions/0013-notification-channels.md) | Done | In-app, push, optional SMS, quiet hours, evening report. |
| [decisions/0014-time-zone-handling.md](decisions/0014-time-zone-handling.md) | Done | Africa/Dar_es_Salaam, UTC+3, no DST, server decides today. |
| [decisions/0015-soft-delete-and-audit.md](decisions/0015-soft-delete-and-audit.md) | Done | Versions, soft delete, append-only audit log. |
| [decisions/0016-review-authority-and-matrix-rules.md](decisions/0016-review-authority-and-matrix-rules.md) | Done | Matrix follows the approval chains, exceptions listed, 7 day support grant. |
| [decisions/0017-smartschool-never-holds-money.md](decisions/0017-smartschool-never-holds-money.md) | Done | Fee ledger only, licensed partner for any collection. |
| [decisions/0018-student-as-central-entity.md](decisions/0018-student-as-central-entity.md) | Done | Student as central entity, derived data, amends ADR-0010. |
| [decisions/0019-staged-hosting.md](decisions/0019-staged-hosting.md) | Done | Cloudflare Pages, Supabase stages 0 to 2, Vercel Hobby limits. |
| [decisions/0020-breach-notification-policy.md](decisions/0020-breach-notification-policy.md) | Done | Internal 72 hour breach standard. |
| [decisions/0021-operator-and-processor-roles.md](decisions/0021-operator-and-processor-roles.md) | Done | SmartSchool operator, school controller (to confirm). |

## Counts

All 118 files of the tree are done and indexed above, plus this index (119 files under `docs/`: 118 indexed rows and `docs/README.md` itself). Add a row here whenever a file is added.

## ID schemes

| Scheme | Meaning | Defined in |
|--------|---------|------------|
| SR-NNN | Source review finding | [00-source-review.md](00-source-review.md) |
| FR-AREA-NNN | Functional requirement | [functional.md](02-requirements/functional.md) |
| NFR-AREA-NNN | Non-functional requirement | [non-functional.md](02-requirements/non-functional.md) |
| BR-NNN | Business rule | [business-rules.md](02-requirements/business-rules.md) |
| AT-NNN | Acceptance test | [acceptance-criteria.md](02-requirements/acceptance-criteria.md) |
| ADR-NNNN | Architecture decision | [decisions](decisions/0000-template.md) |
| OQ-NNN | Open question | [open-questions.md](01-vision-and-scope/open-questions.md) |
| AS-NN | Assumption | [assumptions.md](01-vision-and-scope/assumptions.md) |
