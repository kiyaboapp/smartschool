# Architecture

This section describes how SmartSchool is built so that the requirements in [02-requirements](../02-requirements/README.md) hold: one database per environment shared by many schools, tenant isolation enforced in the database, review workflows that cannot be bypassed, and forms that still work on a weak mobile connection.

Decisions and their alternatives are in [decisions](../decisions/README.md). This section states the resulting design. When they differ, the ADR wins and this section must be fixed.

## Reading order

| # | File | Answers |
|---|------|---------|
| 1 | [context-and-containers.md](context-and-containers.md) | What are the parts, who talks to whom, where does personal data go? |
| 2 | [authorization-and-tenancy.md](authorization-and-tenancy.md) | How is school A kept away from school B, and how are roles checked in the database? |
| 3 | [identity-and-auth.md](identity-and-auth.md) | How do staff sign in, reset passwords and use two-factor in Tanzanian conditions? |
| 4 | [offline-first-and-sync.md](offline-first-and-sync.md) | What happens to an attendance form filled in without network? |
| 5 | [notifications.md](notifications.md) | In-app, push and SMS, quiet hours, the evening report schedule. |
| 6 | [reports-and-pdf.md](reports-and-pdf.md) | Where reports are computed and PDFs are made. |
| 7 | [file-storage.md](file-storage.md) | Lesson plans and schemes of work as private files. |
| 8 | [audit-and-logging.md](audit-and-logging.md) | What is recorded about actions, and what must never be logged. |
| 9 | [security-and-threat-model.md](security-and-threat-model.md) | STRIDE table, trust boundaries, definer function register. |
| 10 | [privacy-and-data-protection.md](privacy-and-data-protection.md) | Data inventory, children's data, retention, processors. |
| 11 | [scalability-and-cost.md](scalability-and-cost.md) | Volumes, limits, monthly cost drivers with verified prices. |
| 12 | [hosting-and-costs.md](hosting-and-costs.md) | Staged hosting (free pilot, Pro before real data, own server), free-tier limits with sources, risks, exit steps. |

## Architecture in one page

- **Clients:** one React and TypeScript single-page app. Release R1 runs in the browser (phone or PC). Release R2 adds an Android shell (Capacitor) around the same code for push notifications and a durable local store ([ADR-0005](../decisions/0005-tech-stack.md)).
- **Back end:** a managed PostgreSQL platform (Supabase) gives Postgres, authentication, private file storage and server functions. The business rules live in Postgres as tables, constraints, row level security (RLS) policies and a small set of reviewed functions ([ADR-0007](../decisions/0007-tenant-isolation.md)). There is no custom application server in R1 to R2.
- **Tenancy:** one shared database, `school_id` on every school-owned row, RLS on every table, composite foreign keys that include `school_id`.
- **Identity:** a person has one account. Memberships link the person to schools. Roles are assignments on a membership ([ADR-0002](../decisions/0002-canonical-role-model.md)). Roles are read from the database at request time, never copied into long-lived tokens ([ADR-0008](../decisions/0008-identity-and-two-factor.md)).
- **Workflows:** attendance, lessons, documents and missed-lesson cases follow the state machines in [state-machines.md](../02-requirements/state-machines.md). Transitions happen only inside database functions that check role, scope, no-self-review and fallback eligibility.
- **Offline (R2):** drafts stored on the device, sent with a client-generated idempotency key, with explicit conflict rules per entity ([ADR-0009](../decisions/0009-offline-sync.md)). Reviews are never offline.
- **Time:** instants are `timestamptz` (UTC). School days are `date` values computed in the school time zone, default `Africa/Dar_es_Salaam` ([ADR-0014](../decisions/0014-time-zone-handling.md)).
- **Location:** production hosting region and the cross-border transfer question are a gate before real student data is loaded ([ADR-0006](../decisions/0006-hosting-and-data-residency.md), OQ-002). Hosting is staged: free pilot with synthetic data, Supabase Pro before real data, own server later; the static front end is on Cloudflare Pages ([ADR-0019](../decisions/0019-staged-hosting.md), [hosting-and-costs.md](hosting-and-costs.md)).
- **Student:** the student is the central entity with guardians, status events and derived measures ([ADR-0018](../decisions/0018-student-as-central-entity.md)). SmartSchool is operator and processor, the school is controller, to be confirmed ([ADR-0021](../decisions/0021-operator-and-processor-roles.md)).

## Working table names

Table and function names used in this section were working names when it was written. The authoritative names and columns are now in the data section ([04-data](../04-data/README.md)) and the validated SQL draft. The differences are listed in [04-data/README.md](../04-data/README.md) section 5. The concepts below are fixed by the requirements and the ADRs.

| Domain | Tables (working names) |
|--------|------------------------|
| Tenancy and identity | `schools`, `profiles`, `memberships`, `role_assignments`, `delegations` |
| Academic structure | `academic_years`, `terms`, `levels`, `streams`, `subjects`, `class_subjects`, `topics`, `subtopics`, `periods`, `timetable_slots`, `holidays`, `duty_roster` |
| Students | `students`, `enrolments` |
| Attendance | `attendance_sessions`, `attendance_marks`, views `attendance_counts` and `attendance_absentees`, `staff_attendance` |
| Teaching | `lesson_records`, `exercises`, `documents` |
| Follow-up | `lesson_followups`, `followup_events` |
| Communications | `announcements`, `duty_reports`, `notifications`, `device_tokens`, `notification_outbox` |
| Control | `review_events`, `audit_log`, `client_requests` (idempotency), `evening_reports` |

## Requirements covered

| Area | Main requirements | Where handled |
|------|-------------------|---------------|
| Tenancy and roles | FR-SCH-003, FR-USR-003, NFR-SEC-002, NFR-SEC-003, BR-001, BR-002, BR-004 | [authorization-and-tenancy.md](authorization-and-tenancy.md) |
| Sign-in | FR-AUT-001 to FR-AUT-008, NFR-SEC-005, NFR-SEC-006, NFR-SEC-010, BR-037, BR-038 | [identity-and-auth.md](identity-and-auth.md) |
| Offline | FR-SYN-001 to FR-SYN-004, NFR-OFF-001 to NFR-OFF-003 | [offline-first-and-sync.md](offline-first-and-sync.md) |
| Notifications | FR-NTF-001 to FR-NTF-003, FR-RPT-001, NFR-COS-002 | [notifications.md](notifications.md) |
| Reports | FR-RPT-002 to FR-RPT-008, BR-032 to BR-035 | [reports-and-pdf.md](reports-and-pdf.md) |
| Files | FR-DOC-001, FR-DOC-004, FR-DOC-007, NFR-SEC-007, OQ-020 | [file-storage.md](file-storage.md) |
| Audit | FR-AUD-001, FR-AUD-002, NFR-PRI-006, BR-019 | [audit-and-logging.md](audit-and-logging.md) |
| Privacy | NFR-PRI-001 to NFR-PRI-008, FR-PRV-001 to FR-PRV-004, BR-012, BR-018 | [privacy-and-data-protection.md](privacy-and-data-protection.md) |
| Scale and cost | NFR-SCL-001, NFR-SCL-002, NFR-COS-001, NFR-AVA-005 | [scalability-and-cost.md](scalability-and-cost.md), [hosting-and-costs.md](hosting-and-costs.md) |
