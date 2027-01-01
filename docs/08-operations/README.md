# Operations

How the product is run once schools use it: what it costs, how it is backed up and restored, how problems are found and handled, how schools join, continue and leave, and how privacy requests are answered.

| File | Contents |
|------|----------|
| [cost-model.md](cost-model.md) | Monthly cost per school and at scale, TZS and USD, with verified and estimated inputs, SMS gateways, break-even |
| [backup-and-restore.md](backup-and-restore.md) | What is backed up, retention, restore drill each term, files, exit copy |
| [monitoring-and-incidents.md](monitoring-and-incidents.md) | What is watched, alerts, severity, incident steps, breach response and notification (deadline to verify) |
| [breach-notification-policy.md](breach-notification-policy.md) | Internal 72 hour breach policy, roles, procedure, templates, evidence log (legal deadline not verified) |
| [runbook.md](runbook.md) | The ten most likely support problems with steps, plus routine tasks |
| [data-subject-requests.md](data-subject-requests.md) | Procedure for access, correction, deletion, restriction |
| [school-lifecycle.md](school-lifecycle.md) | Onboarding a school, term and year rollover, leavers, offboarding and export |

Related: [environments and CI](../06-delivery/environments-and-ci.md), [training and onboarding](../06-delivery/training-and-onboarding.md), [legal checklist](../06-delivery/legal-checklist.md), [risk register](../07-quality/risk-register.md).

## Operating model

| Item | R1 (pilot) | R2 and later |
|------|-----------|--------------|
| Operator staff | Lead developer, product owner | Named support person and cover for the developer (risk R-12) |
| Support hours | School days 07:00 to 16:00 East Africa Time | Same, published in the service agreement |
| Production changes | Outside school hours, announced | Same (NFR-AVA-004) |
| Environments | Local, staging, production ([environments-and-ci.md](../06-delivery/environments-and-ci.md)) | Same |
| Data location | Decided before real data (ADR-0006) | Same |
| Availability target | Best effort in the pilot | 99.5 percent on school days 06:00 to 18:00 (NFR-AVA-001) |
| Recovery | RPO 24 hours, RTO 1 school day (NFR-AVA-002) | Same |
| Paper fallback | The paper register stays in the pilot (OQ-016) | Attendance summary on paper if the system is down more than half a school day ([runbook.md](runbook.md)) |

## Responsibilities

| Task | Owner |
|------|-------|
| First-line support (resets, roles, wrong class) | School's `school_admin`, using the runbook |
| Second-line support, defects | Lead developer |
| Incident command | Lead developer, with the product owner informed at once for any security or privacy incident |
| Breach notification decision | Product owner with the lawyer ([breach-notification-policy.md](breach-notification-policy.md)) |
| Backup and restore drill | Lead developer, verified by the product owner |
| Cost review | Product owner, each term |
| Term rollover support | School's `school_admin`, operator on call |
| Data subject requests | School (controller) receives, operator executes ([data-subject-requests.md](data-subject-requests.md)) |
