# ADR-0003: Fallback approver design

- **Status:** Accepted
- **Date:** 2027-01-01
- **Deciders:** Product owner, planning agent
- **Related:** [state-machines.md section 5](../02-requirements/state-machines.md#5-fallback-approver-design), [roles-and-permissions.md section 6](../02-requirements/roles-and-permissions.md#6-approval-chains-and-the-fallback-approver-design), FR-ATT-004, FR-USR-006, FR-STF-005, BR-027 to BR-031, AT-026 to AT-029

## Context

The source says the next approver may act "when the responsible person is absent", and derives absence from that day's **teacher attendance**. Teacher attendance is entered by the discipline masters. If the Senior Discipline Master is the person who is absent, the record that proves the absence is the one they should have entered, so the fallback never opens. The same applies to the Chief Academic Master. The source also auto-approves the Chief's entries, and it does not say what happens when two fallback people act on the same item.

## Decision

Eligibility of a higher level never depends on a record that the replaced reviewer owes. A level above 1 may review an item when any one of these holds:

1. **Delegation.** The reviewer declared unavailability in advance, or `deputy_head` or `head_teacher` declared them unavailable for a date.
2. **Timeout.** The item has waited longer than the level's SLA, counted in **school time** from submission: minutes between the opening and closing time of a school day (default 07:30 to 15:30, so a school day is 8 school hours), on the working days of the school, not on holidays. Defaults: attendance 3 school hours, 1 school day, 2 school days for levels 2, 3, 4. Lessons and documents 1 and 2 school days for levels 2 and 3. Staff attendance 1 school day for level 2. A Friday 14:00 submission does not reach the next level on Saturday (OQ-026, decided).
3. **Exclusion.** The reviewer is the author or the teacher concerned (no self-review).
4. **Vacancy.** Nobody holds the role. `school_admin` is alerted.

Chains are fixed per record type (attendance: `senior_discipline`, `assistant_discipline`, `deputy_head`, `head_teacher`; lessons and documents: `chief_academic`, `deputy_head`, `head_teacher`). Level 4 is an override by `head_teacher` with a mandatory comment and a flag. The head reads the item from the moment it is eligible for the head, so the override is informed (it is not a blind approval backed by a comment). Review is compare-and-set, so the first valid decision wins. Staff attendance is shown as context only.

## Consequences

- No deadlock, and no dependency on data entry order.
- There can be a delay equal to the SLA before a fallback reviewer can act. Delegation removes the delay when absence is known. SLAs are school settings.
- Reviews by fallback levels are more frequent than in the source and are therefore listed in the audit log and in a monthly "fallback use" line in head reports.
- The review function must implement the four eligibility paths in the database, with tests for each (AT-026 to AT-029).
- Schools must keep role holders up to date, otherwise the vacancy path leads to Head overrides. The admin dashboard shows unstaffed reviewer roles.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| Keep absence from staff attendance | Reproduces the deadlock. |
| Let any leader approve anything at any time | Removes the separation of duties and the meaning of "reviewed by the responsible person". |
| Manual reassignment only | Needs an admin every time. A tired admin is the bottleneck. |
| Auto-approve after timeout | Approves unreviewed data and destroys the purpose of review. |
