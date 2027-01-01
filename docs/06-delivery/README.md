# Delivery

How the plan becomes a working product at a pilot school: how the work is organised, how long it takes, how code moves to production, how the pilot runs, how staff are trained and which legal steps gate real data.

| File | Contents |
|------|----------|
| [development-process.md](development-process.md) | Roles in the team, branches, reviews, migration rules, definition of done, how documentation is kept true |
| [environments-and-ci.md](environments-and-ci.md) | Local, development, staging, production. CI and deployment pipeline. Secrets. Rollback |
| [estimates.md](estimates.md) | Bottom-up estimate, the test of the source's 20-week claim, slices, work breakdown, backlog of epics and stories |
| [pilot-plan.md](pilot-plan.md) | Pilot agreement, stage gates, success measures, exit criteria |
| [training-and-onboarding.md](training-and-onboarding.md) | Training per role, guides, support hours, measures |
| [legal-checklist.md](legal-checklist.md) | PDPC registration, cross-border permit, processing agreement, notices. Each item with status and the lawyer question |

Related sections: [quality](../07-quality/README.md) (tests, risks, security review) and [operations](../08-operations/README.md) (cost, backup, incidents, school lifecycle). The release contents (R1 to R3) are defined in the roadmap, a later pass of this documentation (`docs/09-roadmap`).

## The delivery plan in one picture

```mermaid
flowchart LR
    L["Legal track: lawyer, PDPC registration, hosting decision"] --> G1{"Gate 1: real data allowed"}
    B1["Build S1 to S3: foundation, structure, attendance"] --> PA["Pilot stage A: attendance"]
    G1 --> PA
    PA --> B2["Build S4 and S5: lessons, follow-up, reports"]
    B2 --> PB["Pilot stage B and C: full R1 for one term"]
    PB --> G2{"Gate 2: pilot exit criteria met"}
    G2 --> R2["R2: Android, offline, PDF, hardening, penetration test"]
    R2 --> G3{"Gate 3: first paying school"}
```

## Key points

- One developer cannot deliver the source scope in 20 weeks. The bottom-up estimate is about 2.9 times the source working days on the same scope ([estimates.md](estimates.md) section 4).
- The pilot starts with **attendance only** and adds lessons later, because attendance needs the least structure and gives the school value first.
- No real student data enters any system before **Gate 1** (legal-checklist.md). Before that, all environments use synthetic data.
- The release contents R1 to R3 are those in [functional.md](../02-requirements/functional.md). The priority is M, S, C as defined in the requirements README.
- Every cost and legal figure is either sourced and dated or marked as an estimate or "verify with a lawyer".

## Decisions needed from the product owner

| Decision | Where | Default if no answer |
|----------|-------|----------------------|
| One or two developers | [estimates.md](estimates.md) section 6 | One, with stage A pilot at about week 34 to 38 |
| Lesson entry mode at the pilot | OQ-009 | `both`, with `academic_office` fallback |
| Who is the legal operator and whether it can register with the PDPC | [legal-checklist.md](legal-checklist.md) | Unknown, blocks Gate 1 |
