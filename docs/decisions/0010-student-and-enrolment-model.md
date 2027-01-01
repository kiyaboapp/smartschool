# ADR-0010: Student and enrolment model, derived attendance totals

- **Status:** Amended by [ADR-0018](0018-student-as-central-entity.md)
- **Date:** 2027-01-01
- **Deciders:** Product owner, planning agent
- **Related:** FR-STU-001 to FR-STU-005, FR-ORG-001, FR-ORG-002, FR-ATT-001, FR-ATT-002, FR-ATT-013, BR-006, BR-009, BR-010, BR-016, BR-017, OQ-005, OQ-007, AT-003, [ADR-0007](0007-tenant-isolation.md), [ADR-0011](0011-retention-and-archive.md)

> **Amended on 2027-01-01 by [ADR-0018](0018-student-as-central-entity.md).** The student is now the central entity with guardians, recorded status events and derived measures. Points 1 to 9 below still hold. Where ADR-0018 adds (guardian contact, transfers and promotions as events, derived measures, roll import as core), ADR-0018 wins.

## Context

The source has no student, class, year or term entity. Absentees are free-text names in a child table, and the enrolment count of a stream is copied into the stream row when an attendance record is inserted. Consequences: names cannot be matched over time, a student who moves stream or leaves has no history, an enrolment figure changes when a later record is inserted, and typed counts have to be checked against typed names (the source rule "enrolled equals present plus truant plus permitted plus sick, and the name count must equal the count").

Tanzanian schools have Form I to VI, streams within a form, promotion each year, transfers, repeaters and withdrawals. Reports need the right denominator for any date.

## Decision

1. **A student table per school, and an enrolment table with history.**
   - `students`: one row per student per school, admission number unique within the school, name, sex (M or F, BR-016), optional date of birth, status (active, transferred, withdrawn, graduated, deceased).
   - `enrolments`: `student_id`, `stream_id`, `academic_year_id`, `valid_from`, `valid_to`, reason for change. **An exclusion constraint** forbids overlapping enrolments for the same student, so at most one is active on any date (BR-017). History is never overwritten (FR-STU-002).
2. **The roll of a stream on a date** is the set of enrolments covering that date. Enrolled counts are always derived from it. No stored count.
3. **Attendance stores per-student marks, not typed counts.** A session (one per stream per day, BR-010) has one mark per student on the roll at the time of submission, with status present, truant, permitted or sick. Defaults to present in the form. Totals per sex and status come from a **view** that counts marks. Mismatch between names and counts is impossible (BR-006, AT-003). The absentee list is a view of non-present marks.
4. **Completeness.** A trigger or the submit function checks that the marks cover exactly the students enrolled on that day. A submit that leaves out a student, or names a student not on the roll, is rejected.
5. **Roll change after submit.** A student added or removed from the roll after a session was submitted does not change the submitted marks. The change applies to later days. A correction for the day is a revision ([ADR-0015](0015-soft-delete-and-audit.md)).
6. **Revisions of attendance** keep the last approved set effective until the new set is approved (BR-009). Marks carry the revision number.
7. **No cross-school student identity.** A student who moves to another school becomes a new row there. The system does not link people across schools (minimisation and tenant isolation). Transfers are recorded at the source school with status `transferred`.
8. **Roll import.** The school supplies a CSV, or the operator keys it once (OQ-007), with preview and duplicate detection on admission number (FR-STU-003).
9. **Sex.** M or F only (OQ-005), as an enumerated type. Changing it later is a migration of the type, and reports carry the split as a column pair, not a hard-coded pair of names.

## Consequences

- The attendance form works from the roll list, which also makes offline use natural ([ADR-0009](0009-offline-sync.md)).
- Storage is higher than absentees-only: about 375,000 mark rows per school per year ([scalability-and-cost.md](../03-architecture/scalability-and-cost.md)). Acceptable at the planned scale.
- Teachers must have the roll loaded before the first attendance. The pilot depends on OQ-007.
- A late roll change needs care: a student who joins at 10:00 after attendance was submitted at 08:00 is absent from that day's record unless a revision is made.
- Reports for "enrolled on day D" use enrolments, so the figure is stable and reproducible.
- Promotion at year end creates new enrolments and ends the old ones (FR-STU-004).
- Attendance marks reference students, so deleting a student requires the archive job or pseudonymisation ([ADR-0011](0011-retention-and-archive.md)).

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| **Counts only plus free-text names (source)** | Mismatch checks needed, no student history, no per-student reports, and names typed twice |
| **Store only absent marks**, derive present | Fewer rows (about 90 percent less). Completeness is not stored, so a missing mark cannot be told from a present student, and late roll changes silently rewrite history. Kept as a scale option |
| **Copy enrolled counts into the stream at record time (source `set_enrolment`)** | Hides roll changes and gives the wrong denominator for other dates |
| **Student row per year** (a new row each year) | Loses continuity and multiplies duplicates |
| **One global student identity across schools** | Enables transfers but makes a cross-tenant table, with a legal and privacy cost, for no R1 requirement |
| **Enrolment as a single stream id on the student row** | No history, promotions overwrite |
| **Storing attendance per period** | Out of scope (OQ-018: once per day) |
