# Documentation index

This index lists every file of the planned documentation tree. **Done** files are linked. **Planned** files are shown as plain paths because they do not exist yet. Each planned file is created in a later pass, and its row switches to a link when it exists.

Start with the [source review](00-source-review.md), then the [requirements](02-requirements/README.md). The [root README](../README.md) has the reading order.

Path names are relative to `docs/`.

## 00 Source review

| File | Status | Purpose |
|------|--------|---------|
| [00-source-review.md](00-source-review.md) | Done | Critique of the source SRS v7.0: 57 findings, decisions, traceability from every source ID and SQL object. |

## 01 Vision and scope

| File | Status | Purpose |
|------|--------|---------|
| [01-vision-and-scope/vision.md](01-vision-and-scope/vision.md) | Done | Problem, product, principles, growth path. |
| [01-vision-and-scope/goals-and-non-goals.md](01-vision-and-scope/goals-and-non-goals.md) | Done | Goals G-01 to G-10 and explicit non-goals. |
| [01-vision-and-scope/personas.md](01-vision-and-scope/personas.md) | Done | Who uses it, by role. |
| [01-vision-and-scope/tanzania-context.md](01-vision-and-scope/tanzania-context.md) | Done | Education structure, devices, SMS and mobile money, PDPA 2022, hosting. Sources and confidence levels. |
| [01-vision-and-scope/assumptions.md](01-vision-and-scope/assumptions.md) | Done | AS-01 to AS-16. |
| [01-vision-and-scope/open-questions.md](01-vision-and-scope/open-questions.md) | Done | OQ-001 to OQ-033 with recommended defaults. |
| [01-vision-and-scope/glossary.md](01-vision-and-scope/glossary.md) | Done | English, Swahili, definition. |

## 02 Requirements

| File | Status | Purpose |
|------|--------|---------|
| [02-requirements/README.md](02-requirements/README.md) | Done | How requirements are organised, ID rules. |
| [02-requirements/functional.md](02-requirements/functional.md) | Done | FR-* with priority, release and source trace. |
| [02-requirements/non-functional.md](02-requirements/non-functional.md) | Done | NFR-* with measures. |
| [02-requirements/roles-and-permissions.md](02-requirements/roles-and-permissions.md) | Done | The 12 canonical roles and the permission matrix. |
| [02-requirements/state-machines.md](02-requirements/state-machines.md) | Done | Attendance, lesson, document and missed-lesson state diagrams. Fallback approvers. Display semantics. |
| [02-requirements/business-rules.md](02-requirements/business-rules.md) | Done | BR-001 to BR-039. |
| [02-requirements/acceptance-criteria.md](02-requirements/acceptance-criteria.md) | Done | AT-001 to AT-059 in Given/When/Then. |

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

The first plan named `system-context.md`, `tech-stack.md`, `components.md`, `auth-and-tenancy.md`, `offline-sync.md`, `reporting-and-pdf.md` and `deployment.md`. Their content is now in the files above, in [ADR-0005](decisions/0005-tech-stack.md) (stack) and in the delivery section (environments, later pass).

## 04 Data

| File | Status | Purpose |
|------|--------|---------|
| [04-data/README.md](04-data/README.md) | Done | Data section overview, conventions, what was validated and how, decisions that differ from earlier pages, known gaps. |
| [04-data/er-overview.md](04-data/er-overview.md) | Done | All 44 tables and their foreign keys, domain index. |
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
| [04-data/retention-and-archive.md](04-data/retention-and-archive.md) | Done | Retention per table, archive job, deletion, exit, what is not built yet. |
| [04-data/migration-strategy.md](04-data/migration-strategy.md) | Done | Tooling, versioning, expand and contract, rollback, seeding, import from the source schema. |
| [04-data/schema.draft.sql](04-data/schema.draft.sql) | Done | One ordered draft schema. Ran on PostgreSQL 19.0 with a Supabase stub. |
| [04-data/rls-tests.sql](04-data/rls-tests.sql) | Done | 373 checks: tenant isolation, roles, state machines, fallback approvers, storage, audit. All passed. |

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
| [05-ux/screen-role-matrix.md](05-ux/screen-role-matrix.md) | Done | 97 screens against the 12 roles, generated from the wireframes. |
| [05-ux/screens/README.md](05-ux/screens/README.md) | Done | How to read a screen, Kiswahili variants, index of 97 screens. |
| [05-ux/screens/auth.md](05-ux/screens/auth.md) | Done | Sign in (EN, SW), reset, first sign-in, two-factor, school switch. |
| [05-ux/screens/dashboards.md](05-ux/screens/dashboards.md) | Done | Twelve role dashboards. |
| [05-ux/screens/admin.md](05-ux/screens/admin.md) | Done | Staff, roles, delegation, year and terms, streams, subjects, topics, timetable, cover, duty, holidays, student roll, student import, rollover. |
| [05-ux/screens/platform.md](05-ux/screens/platform.md) | Done | Platform schools list, create school, school status. |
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
| `06-delivery/README.md` | Planned | Delivery overview. |
| `06-delivery/development-process.md` | Planned | Branches, reviews, definition of done. |
| `06-delivery/environments-and-ci.md` | Planned | Environments, pipeline, secrets handling. |
| `06-delivery/estimates.md` | Planned | Per release estimate with assumptions and rework. |
| `06-delivery/pilot-plan.md` | Planned | Pilot school agreement, gates, measures, exit criteria. |
| `06-delivery/training-and-onboarding.md` | Planned | Training for each role, guides, support hours. |
| `06-delivery/legal-checklist.md` | Planned | PDPC registration, contracts, notices. Items to verify with a lawyer. |

## 07 Quality

| File | Status | Purpose |
|------|--------|---------|
| `07-quality/README.md` | Planned | Quality overview. |
| `07-quality/test-strategy.md` | Planned | Levels, tools, tenant and role tests, data. |
| `07-quality/performance-test-plan.md` | Planned | Devices, throttling profile, budgets. |
| `07-quality/security-review-checklist.md` | Planned | Pre-release security review and penetration test scope. |
| `07-quality/risk-register.md` | Planned | Risks with likelihood, impact, mitigation, owner. |

## 08 Operations

| File | Status | Purpose |
|------|--------|---------|
| `08-operations/README.md` | Planned | Operations overview. |
| `08-operations/runbook.md` | Planned | Top support problems and fixes. |
| `08-operations/backup-and-restore.md` | Planned | Backups, restore test each term. |
| `08-operations/monitoring-and-incidents.md` | Planned | Monitoring, alerts, incident and breach response. |
| `08-operations/data-subject-requests.md` | Planned | Procedure for access, correction, deletion. |
| `08-operations/cost-model.md` | Planned | Monthly cost per school, SMS cap, pricing inputs. |
| `08-operations/school-lifecycle.md` | Planned | Onboarding, term and year rollover, offboarding and export. |

## 09 Roadmap

| File | Status | Purpose |
|------|--------|---------|
| `09-roadmap/README.md` | Planned | Releases R1 to R3, gates, later ideas, sunset. |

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
| [decisions/0010-student-and-enrolment-model.md](decisions/0010-student-and-enrolment-model.md) | Done | Students, enrolment history, derived attendance totals. |
| [decisions/0011-retention-and-archive.md](decisions/0011-retention-and-archive.md) | Done | Live, archive and deleted tiers. Periods provisional (OQ-006). |
| [decisions/0012-reports-and-pdf.md](decisions/0012-reports-and-pdf.md) | Done | Figures in the database, print, client PDF, server merge. |
| [decisions/0013-notification-channels.md](decisions/0013-notification-channels.md) | Done | In-app, push, optional SMS, quiet hours, evening report. |
| [decisions/0014-time-zone-handling.md](decisions/0014-time-zone-handling.md) | Done | Africa/Dar_es_Salaam, UTC+3, no DST, server decides today. |
| [decisions/0015-soft-delete-and-audit.md](decisions/0015-soft-delete-and-audit.md) | Done | Versions, soft delete, append-only audit log. |

## Counts

81 of 101 files are done. Update this table when a planned file is created.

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
