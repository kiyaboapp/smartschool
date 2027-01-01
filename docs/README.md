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
| [01-vision-and-scope/open-questions.md](01-vision-and-scope/open-questions.md) | Done | OQ-001 to OQ-022 with recommended defaults. |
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
| `03-architecture/README.md` | Planned | Overview and reading order for this section. |
| `03-architecture/system-context.md` | Planned | Context and container diagrams, actors, external systems. |
| `03-architecture/tech-stack.md` | Planned | Chosen stack with alternatives and exit costs. |
| `03-architecture/components.md` | Planned | Web app, Android shell, API and database functions, storage, jobs. |
| `03-architecture/auth-and-tenancy.md` | Planned | Identity, sessions, two-factor, tenant isolation and row level security design. |
| `03-architecture/offline-sync.md` | Planned | Draft storage, idempotent submit, conflict rules. |
| `03-architecture/notifications.md` | Planned | In-app, push and optional SMS, with cost caps. |
| `03-architecture/reporting-and-pdf.md` | Planned | Report generation, evening report job, PDF and merge. |
| `03-architecture/security-and-threat-model.md` | Planned | Assets, threats, controls, SECURITY DEFINER rules. |
| `03-architecture/deployment.md` | Planned | Environments, scripted setup, rollback, hosting location options. |

## 04 Data

| File | Status | Purpose |
|------|--------|---------|
| `04-data/README.md` | Planned | Data section overview, conventions. |
| `04-data/data-model.md` | Planned | Entity relationship diagrams by domain. |
| `04-data/schema.draft.sql` | Planned | One ordered draft schema, validated on a real PostgreSQL. |
| `04-data/rls-tests.sql` | Planned | Tenant isolation and role smoke tests for the draft schema. |
| `04-data/data-dictionary.md` | Planned | Every table and column: meaning, type, privacy class. |
| `04-data/retention-and-privacy.md` | Planned | Retention schedule, archive, deletion, audit content. |
| `04-data/migrations.md` | Planned | Migration rules, idempotence, rollback, seed data. |

## 05 UX

| File | Status | Purpose |
|------|--------|---------|
| `05-ux/README.md` | Planned | UX principles and index. |
| `05-ux/information-architecture.md` | Planned | Navigation and screen map per role. |
| `05-ux/user-flows.md` | Planned | Flow diagrams for the main journeys. |
| `05-ux/wireframes-auth-and-admin.md` | Planned | Sign-in, reset, school setup, staff, roles, structure, timetable. |
| `05-ux/wireframes-attendance.md` | Planned | Class teacher form, review queue, discipline views. |
| `05-ux/wireframes-lessons.md` | Planned | Today's lessons, lesson form, documents, review. |
| `05-ux/wireframes-followup.md` | Planned | Missed-lesson cases, promise, compensation, Head comment. |
| `05-ux/wireframes-dashboards-and-reports.md` | Planned | Role dashboards, evening report, report picker. |
| `05-ux/copy-en-sw.md` | Planned | Labels and messages, English and Swahili. |
| `05-ux/accessibility-and-low-bandwidth.md` | Planned | Touch, contrast, data use, low-end devices. |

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
| [decisions/0000-template.md](decisions/0000-template.md) | Done | ADR template. |
| [decisions/0001-docs-only-first.md](decisions/0001-docs-only-first.md) | Done | Documentation first, no code yet. |
| [decisions/0002-canonical-role-model.md](decisions/0002-canonical-role-model.md) | Done | Roles are duties, not titles. |
| [decisions/0003-fallback-approver-design.md](decisions/0003-fallback-approver-design.md) | Done | Fallback without deadlock. |
| [decisions/0004-not-entered-semantics.md](decisions/0004-not-entered-semantics.md) | Done | Not entered is not Not taught. |
| `decisions/0005-tech-stack.md` | Planned | Planned. Front end, backend platform, Android shell. |
| `decisions/0006-hosting-and-data-residency.md` | Planned | Planned. Location and cross-border transfer. |
| `decisions/0007-tenant-isolation.md` | Planned | Planned. Row level security design and test rule. |
| `decisions/0008-identity-and-two-factor.md` | Planned | Planned. Identifiers, reset, two-factor. |
| `decisions/0009-offline-sync.md` | Planned | Planned. Drafts and conflict rules, release R2. |
| `decisions/0010-student-and-enrolment-model.md` | Planned | Planned. Roll and enrolment history. |
| `decisions/0011-retention-and-archive.md` | Planned | Planned. Depends on OQ-006. |
| `decisions/0012-reports-and-pdf.md` | Planned | Planned. Where reports and PDFs are generated. |
| `decisions/0013-notification-channels.md` | Planned | Planned. In-app, push, optional SMS. |

## Counts

20 of 76 files are done. Update this table when a planned file is created.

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
