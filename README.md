# SmartSchool (Tanzania)

SmartSchool is a planned web and Android application for Tanzanian secondary schools. It records daily student attendance and which timetabled lessons were taught, routes those records to the right reviewer, follows missed lessons through to a confirmed make-up, and produces the reports school leaders need.

**Status: planning. This repository holds documentation only. There is no application code yet.** See [ADR-0001](docs/decisions/0001-docs-only-first.md) for why.

## Why this repository exists

The starting point was a Swahili requirements document ("Smart School: Mfumo wa Usimamizi wa Shule, SRS v7.0") for a pilot at Nundu Secondary School. That document is useful but contradicts itself in many places (roles, approvals, database keys, law, plan). The instruction for this work was to understand the project, not trust the source logic, and design a good way to build and run it for the whole life of the product.

The result is a complete plan: requirements, data model, architecture, screens, delivery, quality, operations and roadmap. [The source review](docs/00-source-review.md) lists the problems found (57 findings) and what replaces each one.

## Tanzania context in short

- Secondary education runs Form I to Form IV (O-level) and Form V to Form VI (A-level). Schools have streams within a form, a timetable of periods, and a school year with terms. Details and sources: [tanzania-context.md](docs/01-vision-and-scope/tanzania-context.md).
- Many staff use shared or low-end Android phones on uneven mobile data. The design targets that (see [non-functional requirements](docs/02-requirements/non-functional.md)).
- Student records are children's personal data. The Personal Data Protection Act, 2022 and the Personal Data Protection Commission (PDPC) apply. Every legal point in these docs carries a source link and a confidence level, or is marked "verify with a lawyer". Nothing here is legal advice.
- Only Tanzania is in scope for releases R1 to R3 ([OQ-003](docs/01-vision-and-scope/open-questions.md)).

## Who it is for

Twelve roles, defined once in [roles-and-permissions.md](docs/02-requirements/roles-and-permissions.md). One person may hold several roles. Job titles never grant permissions.

| Role code | English | Kiswahili |
|-----------|---------|-----------|
| `platform_admin` | Platform Administrator | Msimamizi wa Mfumo |
| `school_admin` | School Administrator | Msimamizi wa Shule |
| `head_teacher` | Head Teacher | Mkuu wa Shule |
| `deputy_head` | Deputy Head Teacher | Makamu Mkuu wa Shule |
| `chief_academic` | Chief Academic Master | Mtaaluma Mkuu |
| `assistant_academic` | Assistant Academic Master | Mtaaluma Msaidizi |
| `senior_discipline` | Senior Discipline Master | Mwalimu Mkuu wa Nidhamu |
| `assistant_discipline` | Assistant Discipline Master | Mwalimu Msaidizi wa Nidhamu |
| `duty_teacher` | Teacher on Duty | Mwalimu wa Zamu |
| `class_teacher` | Class Teacher | Mwalimu wa Darasa |
| `subject_teacher` | Subject Teacher | Mwalimu wa Somo |
| `storekeeper` | Storekeeper | Mtunza Stoo |

Personas and their daily use: [personas.md](docs/01-vision-and-scope/personas.md).

## Language assumption

Documentation is written in **English**. User-facing terms, role names, screen labels and messages are given in **Kiswahili beside the English**, and the product itself must offer both languages (NFR-USE-001). Swahili wording in these docs is a first draft by the planning team and must be reviewed by a native speaker and a teacher before it reaches a screen ([AS-06](docs/01-vision-and-scope/assumptions.md)). The glossary has the agreed pairs: [glossary.md](docs/01-vision-and-scope/glossary.md).

## Key decisions that differ from the source

| Topic | Source SRS | This plan | Details |
|-------|------------|-----------|---------|
| Roles | Job titles mixed with permissions, one `academic` role with wide rights | 12 canonical roles, least privilege, job title is free text | [ADR-0002](docs/decisions/0002-canonical-role-model.md) |
| Entry versus review | Chief Academic both enters and approves, auto-approves own entries | The author never reviews their own record | [BR-004](docs/02-requirements/business-rules.md) |
| Fallback approver | Absence read from staff attendance entered by the absent approver (deadlock) | Delegation, timeout, exclusion, vacancy. Staff attendance is context only | [ADR-0003](docs/decisions/0003-fallback-approver-design.md) |
| Gaps in records | "Not entered", "not taught" and "pending" easily confused | Twelve derived display states for a period, so "Not entered", "Not taught" and "Pending" never merge. "Compensated" never rewrites history | [ADR-0004](docs/decisions/0004-not-entered-semantics.md) |
| Attendance counts | Typed counts plus names that must match | Per-student marks, totals derived, mismatch impossible | [BR-006](docs/02-requirements/business-rules.md) |
| Structure | No year, term, class or student entity | Year, term, class, stream, enrolment history | [FR-ORG-001](docs/02-requirements/functional.md), [FR-STU-002](docs/02-requirements/functional.md) |
| Students | Free-text names among absentees, a richer register only as a later idea | **The student is the central entity** in the first release: stored names, status events (transfer, promotion, graduation), guardians with role-restricted contact, and derived per-student measures (attendance rate, repeated absence, trend, at-risk list) computed from approved marks | [ADR-0018](docs/decisions/0018-student-as-central-entity.md), [FR-STU-001 to FR-STU-014](docs/02-requirements/functional.md), [derived-student-measures.md](docs/04-data/derived-student-measures.md) |
| Accounts | Username and password, no reset | Phone or email, reset by code, two-factor for leadership | [FR-AUT-001](docs/02-requirements/functional.md) to [FR-AUT-006](docs/02-requirements/functional.md) |
| Geography | Inside and outside Tanzania, Tanzanian law only | **Tanzania only**, decided by the owner. Hosting outside Tanzania and the cross-border permit stay open for a lawyer | [OQ-002](docs/01-vision-and-scope/open-questions.md), [OQ-003](docs/01-vision-and-scope/open-questions.md) |
| Operator and roles | Not stated | The operator is named SmartSchool (company details are placeholders). School is controller and SmartSchool processor, to be confirmed by a lawyer | [ADR-0021](docs/decisions/0021-operator-and-processor-roles.md) |
| Hosting | Free tiers implied for production | Staged: free pilot on Cloudflare Pages and Supabase Free with **synthetic data only**, a paid Supabase plan before any real student name, own server later. Daily encrypted dump to Cloudflare R2. Vercel Hobby is non-commercial and only a fallback | [ADR-0019](docs/decisions/0019-staged-hosting.md), [hosting-and-costs.md](docs/03-architecture/hosting-and-costs.md) |
| Breach notification | No rule | 24 hours to the school, 48 hours to decide, 72 hours to notify the Commission. **Internal policy**, because no legal deadline could be verified | [ADR-0020](docs/decisions/0020-breach-notification-policy.md), [breach-notification-policy.md](docs/08-operations/breach-notification-policy.md) |
| Offline | "Offline-first", no conflict rules | Online in R1. Offline with idempotent drafts and explicit conflict rules in R2 | [FR-SYN-001](docs/02-requirements/functional.md) to [FR-SYN-004](docs/02-requirements/functional.md) |
| Schema | Two SQL files and patches | One ordered, tested schema source, no patch files | [NFR-MNT-001](docs/02-requirements/non-functional.md), [NFR-MNT-002](docs/02-requirements/non-functional.md) |
| Plan | 20 weeks, one developer | Re-estimated per release with rework and legal gates. With the student register in R1: 307 expected build days, about 101 calendar weeks expected and 140 cautious for one developer (it was 84 and 116 before the register moved in) | [estimates.md](docs/06-delivery/estimates.md), [OQ-022](docs/01-vision-and-scope/open-questions.md) |

## Repository map

```text
README.md                      this file
docs/
  README.md                    index of every planned file, with status
  00-source-review.md          critique of the source SRS and traceability
  01-vision-and-scope/         vision, goals, personas, Tanzania context, assumptions, questions, glossary
  02-requirements/             FR, NFR, roles, state machines, business rules, acceptance tests
  03-architecture/             containers, tenancy, auth, offline, security, privacy, cost
  04-data/                     ER diagrams, data dictionary, draft SQL schema, RLS tests, retention, migrations
  05-ux/                       108 wireframes (ASCII, English and Swahili), flows, tokens, copy, role matrix
  06-delivery/                 process, environments and CI, estimates, pilot, training, legal checklist
  07-quality/                  test strategy, acceptance test catalogue, performance, security review, DPIA, risks
  08-operations/               runbook, backups, incidents, cost model, data subject requests, school lifecycle
  09-roadmap/                  releases R1 to R3, gates, textbooks, parent SMS, exams, fees, pricing and go-to-market
  decisions/                   architecture decision records (ADR-0001 onward)
```

The status of each file is in [docs/README.md](docs/README.md). Every file of the tree exists.

**Size today:** 21 ADRs, 44 open questions, 119 functional and 54 non-functional requirements, 49 business rules, 140 acceptance tests, 50 tables and 8 views in the draft schema with 581 passing database checks, 108 wireframed screens (11 of them for students).

## How to read it

1. [Source review](docs/00-source-review.md): what was wrong with the source and what changed.
2. [Vision](docs/01-vision-and-scope/vision.md), [goals and non-goals](docs/01-vision-and-scope/goals-and-non-goals.md), [Tanzania context](docs/01-vision-and-scope/tanzania-context.md).
3. [Roles and permissions](docs/02-requirements/roles-and-permissions.md), then [state machines](docs/02-requirements/state-machines.md) and [business rules](docs/02-requirements/business-rules.md).
4. [Functional](docs/02-requirements/functional.md) and [non-functional](docs/02-requirements/non-functional.md) requirements, with [acceptance criteria](docs/02-requirements/acceptance-criteria.md).
5. [Open questions](docs/01-vision-and-scope/open-questions.md) and [assumptions](docs/01-vision-and-scope/assumptions.md). These hold the decisions that need a person (lawyer, pilot school, product owner).
6. Architecture, data and UX, then [delivery](docs/06-delivery/README.md) (start with the [estimates](docs/06-delivery/estimates.md), which test the source's 20-week plan), [quality](docs/07-quality/README.md) and [operations](docs/08-operations/README.md). Finish with the [roadmap](docs/09-roadmap/README.md): gates, the R3 candidates and the [commercial model](docs/09-roadmap/commercial-model-and-go-to-market.md). The [index](docs/README.md) lists every file.

## Conventions

| Scheme | Meaning |
|--------|---------|
| `SR-NNN` | Source review finding |
| `FR-AREA-NNN`, `NFR-AREA-NNN` | Functional and non-functional requirement |
| `BR-NNN` | Business rule |
| `AT-NNN` | Acceptance test |
| `ADR-NNNN` | Architecture decision record |
| `OQ-NNN`, `AS-NN` | Open question, assumption |

Priorities use MoSCoW (M, S, C). Releases: R1 pilot at one school (web, online), R2 hardening (Android, offline, notifications, PDF), R3 extensions. Diagrams are Mermaid, wireframes are ASCII in fenced blocks, data design is PostgreSQL SQL.

## Limits of this documentation

- It is a plan, not a legal opinion, a security certificate or a price list. Items marked "verify with a lawyer" or with Low confidence need a qualified person before they drive a decision.
- The source SRS is not stored here. Traceability to it rests on the digest taken during planning.
- Dates use the sandbox date as the retrieval date for web facts. Confirm before relying on them.
