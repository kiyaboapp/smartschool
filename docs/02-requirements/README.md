# Requirements

This folder is the single place where roles, states, rules and requirement IDs are defined. Other folders reuse these names exactly.

| File | Contents |
|------|----------|
| [functional.md](functional.md) | Functional requirements `FR-<AREA>-NNN` with priority, release and source ID. Includes the source ID coverage table. |
| [non-functional.md](non-functional.md) | Non-functional requirements `NFR-<AREA>-NNN` with measurable targets. |
| [roles-and-permissions.md](roles-and-permissions.md) | The 12 canonical roles, permission matrix, approval chains and fallback order, student data by role and field. |
| [state-machines.md](state-machines.md) | Attendance, lesson record, document, missed-lesson and student status state diagrams, fallback flow, display semantics. |
| [business-rules.md](business-rules.md) | `BR-NNN` rules. |
| [acceptance-criteria.md](acceptance-criteria.md) | `AT-NNN` tests in Given, When, Then form with a coverage table. |

## ID schemes

| Prefix | Meaning | Example |
|--------|---------|---------|
| `FR-<AREA>-NNN` | Functional requirement | FR-ATT-003 |
| `NFR-<AREA>-NNN` | Non-functional requirement | NFR-SEC-002 |
| `BR-NNN` | Business rule | BR-004 |
| `AT-NNN` | Acceptance test | AT-026 |
| `ADR-NNNN` | Architecture decision record, in [decisions](../decisions/0000-template.md) | ADR-0003 |
| `OQ-NNN` | Open question, in [open-questions.md](../01-vision-and-scope/open-questions.md) | OQ-006 |

Source IDs (A1 to F5) from the original SRS appear only in the **Source** column of [functional.md](functional.md) and in the source review.

## Priority and release

- **M** must, **S** should, **C** could.
- **R1** pilot at one school, web, online. **R2** Android, offline, notifications, PDF, hardening. **R3** extensions such as textbooks.

## Reading order

1. [roles-and-permissions.md](roles-and-permissions.md) for who can do what.
2. [state-machines.md](state-machines.md) for how records move and what the user sees.
3. [functional.md](functional.md) and [business-rules.md](business-rules.md) for what is built.
4. [acceptance-criteria.md](acceptance-criteria.md) for how it is checked.

## Key differences from the source SRS

| Topic | Source | Here |
|-------|--------|------|
| Head approves | "Approves nothing" and also the last step of each flow | Head is outside the normal chain, last-resort override only, closes missed-lesson cases |
| Chief and Assistant Academic | Contradicting descriptions, Chief's entries auto-approved | Assistant prepares, Chief reviews, no self-review |
| Fallback approver | Absence read from a record the replaced approver enters | Delegation, timeout, exclusion or vacancy |
| "Not entered" vs "Not taught" | Mentioned, not defined | Separate derived states, never merged |
| Compensated lessons | Shown as not taught | Not taught with a compensated badge and two measures |
| Lesson entry | Academic office keys everything | School setting `lesson_entry_mode`, default `both` |
| Roles | Tied to job titles, teacher role needed for staff attendance | Roles are school-scoped assignments, baseline staff capabilities |
| Students | Free-text names in absentee rows | Student as the central entity: roll, guardians, status events, enrolment history, derived measures (ADR-0018) |
| Attendance totals | Counts plus names that must match | Totals derived from per-student marks |
