# ADR-0018: Student as the central entity, full tracking and derived data

- **Status:** Accepted (amends [ADR-0010](0010-student-and-enrolment-model.md))
- **Date:** 2027-01-01
- **Deciders:** Product owner (owner decision of 2027-01-01, see below), planning agent
- **Related:** OQ-001, OQ-002, OQ-003, OQ-007, OQ-015, OQ-040, [ADR-0007](0007-tenant-isolation.md), [ADR-0011](0011-retention-and-archive.md), [ADR-0019](0019-staged-hosting.md), [ADR-0021](0021-operator-and-processor-roles.md), BR-012

## Context

ADR-0010 made the student a table that supports attendance. It kept the student record thin: no guardian contact, no transfers or promotions as recorded events, no per-student measures. The register of students was a post-MVP item.

The owner decided on 2027-01-01 (words kept as written):

> "TANZANIA ONLY, STORE STUDWEMST NAME IE HAVE FULL STUDENST TRACKINGS AND SOME S=DERVED DATA FOR STDUESNST SHOUD FROMTHSI ENTITY, OPERTATED BY SMARTSCHOOL"

Read as: Tanzania only; store student names; keep full tracking of each student; derive some per-student data from that entity; SmartSchool operates the system.

## Decision

1. **The student is the central entity.** Everything about a child at a school hangs off `students`: enrolment history, status events, guardian links, attendance marks, follow-ups and derived measures.
2. **Full tracking means recorded events, not overwritten fields.** Enrolment per academic year, term, form and stream, and status events (admission, transfer in, transfer out, promotion, repeat, graduation, discontinuation) are kept as history with dates and reasons. The data model work for the student register must agree with this ADR.
3. **Student names are stored.** Names are personal data of children (class P2). This lifts the R1 to R2 restriction "no real names before the lawyer's note" only for the place and time allowed by [ADR-0019](0019-staged-hosting.md) and ADR-0006: real names only from Stage 1 (paid database plan) and after the gates in ADR-0006 point 3.
4. **Derived data is computed, not stored.** Attendance rate per term, consecutive absence, repeated absence, trend and at-risk flags are views or functions over marks and enrolments, with thresholds per school in settings. Each is defined once in a derived measures document in the data section. Nothing derived is copied into a column. Derived results are personal data and follow the same role rules as the marks they come from.
5. **Guardian contact** is held in separate tables with role restriction. This replaces the R1 and R2 rule "no guardian contact" of the privacy document. Parent SMS stays off by default (ADR-0013, OQ-015).
6. **Still forbidden:** illness detail (BR-012), photos, national ID numbers, and any link of one child across schools (ADR-0010 point 7 stays).
7. **Country.** Tanzania only. `schools.country` stays fixed to `TZ` (ADR-0007 point 8, OQ-003).
8. **Operator.** SmartSchool operates the system. Its legal role is in [ADR-0021](0021-operator-and-processor-roles.md).

## What changes in ADR-0010

| ADR-0010 point | Now |
|----------------|-----|
| 1 students and enrolments | Kept, extended with term, form, guardian links and status events |
| 2 roll derived from enrolments | Kept |
| 3 to 6 marks, completeness, revisions | Kept |
| 7 no cross-school identity | Kept |
| 8 roll import | Kept, now core (not post-MVP) |
| 9 sex M or F | Kept (OQ-005) |

ADR-0010 gets the status "Amended by 0018". It stays readable as the base of the model.

## Consequences

- More personal data of children is held. The data protection impact assessment, retention and data subject request procedures must cover guardians and derived measures.
- The release plan changes: the student register moves from post-MVP into core (roadmap and backlog are updated to match).
- Hosting must match the data: real student names need a paid database plan with backups ([ADR-0019](0019-staged-hosting.md)).
- Derived views must respect RLS (security invoker or checked definer functions), which is tested.
- Risk: derived flags such as "at risk" can label a child wrongly. They are shown as a prompt to staff, never as a record of fact, and a teacher can dismiss a flag with a reason.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| Keep ADR-0010 unchanged and add a separate register module | Two student models drift apart. The owner wants one entity |
| Store derived values in columns | Goes stale when a mark is corrected, and needs triggers. Views are cheap at this size |
| One global identity across schools | Same reasons as ADR-0010: cross-tenant table and legal cost |
| Multi-country now | Owner decided Tanzania only |
