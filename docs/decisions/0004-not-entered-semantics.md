# ADR-0004: "Not entered" is not "Not taught"

- **Status:** Accepted
- **Date:** 2027-01-01
- **Deciders:** Product owner, planning agent
- **Related:** [state-machines.md section 6](../02-requirements/state-machines.md#6-what-the-user-sees-for-a-timetable-period-display-semantics), FR-LES-006, FR-FUP-010, FR-ATT-013, BR-013, BR-014, BR-023, AT-006, AT-041, AT-051

## Context

The source requires that periods "not entered or not approved must display differently from not taught", and later shows a compensated lesson as "not taught on its day" with a label "Compensated". It does not define the states, and a single stored status field would force one label per period. The evening report in the source lists missing periods as "not entered". Leadership would misread a gap as a fact if the two were merged. A teacher who made up a lesson would look as bad as one who did not if compensation is hidden.

## Decision

The display status of a period is **derived** from three inputs: the calendar, the lesson record (if any) and the missed-lesson follow-up. The defined statuses are Upcoming, Not entered, Draft, Pending review, Returned, Taught, Not taught, Not taught overdue, Not taught compensated, and Holiday. Each has a Swahili label and its own colour and icon (colour is never the only signal).

- **Not entered** means a gap: the period ended and no record exists. It is a compliance problem, and it appears in the evening report.
- **Not taught** means a recorded and approved fact, with a reason category.
- **Pending** means submitted but not yet reviewed. It is not counted as taught.
- **Compensated** never rewrites the original day. The period stays "Not taught" with a "compensated on DATE" badge. Two measures are reported: "taught on schedule" and "delivered including make-up".

The same rule applies to attendance: a stream with no record is "Not entered", never zero absent.

## Consequences

- Reports need four separate counts, not one. Report definitions are fixed in BR-014, BR-032, BR-033.
- No single stored status column exists for the period. The status is computed in a view, so it stays correct when the clock moves, and so it is testable.
- Users learn more labels. Mock-ups must show them consistently with legends.
- Teacher evaluation can be fairer: a made-up lesson is visible as delivered, and a gap is visible as a gap.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| One stored status with all values | Goes stale as time passes (Overdue, Not entered), and hides history. |
| Show compensated periods as Taught | Rewrites history and hides the original miss. |
| Treat missing as Not taught | Confuses a reporting gap with a fact. |
| Hide Pending from reports | Gives a false sense of completeness. |
