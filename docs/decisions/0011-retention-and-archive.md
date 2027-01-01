# ADR-0011: Retention and archive

- **Status:** Accepted as a provisional default. Periods become final when the lawyer answers OQ-006.
- **Date:** 2027-01-01
- **Deciders:** Product owner, planning agent, lawyer (pending)
- **Related:** OQ-006, FR-RPT-006, FR-SCH-004, FR-PRV-003, NFR-PRI-005, BR-018, BR-019, [privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md) section 5, [audit-and-logging.md](../03-architecture/audit-and-logging.md), [ADR-0010](0010-student-and-enrolment-model.md), [ADR-0015](0015-soft-delete-and-audit.md)

## Context

The source keeps records "to the end of the academic year, then archives". It does not say what archive means, whether names stay, whether reports for past years still work, or how long. Storing children's attendance forever is a privacy cost and a growing table, while deleting too early may break school duties (for example records asked for by the district office or an inspector, OQ-016). The Tanzanian requirements are not read from the Act in this project (lawyer needed).

## Decision

1. **Three tiers.**
   | Tier | Content | Who can read | Default age |
   |------|---------|--------------|-------------|
   | Live | Full detail: marks with names, lesson records, follow-up detail, documents | Roles per matrix | Current and previous two academic years |
   | Archive | Summaries only: daily attendance counts per stream, day, sex and status. Lesson counts per teacher, subject and status. Missed-lesson case counts and outcomes. No student names, no per-student marks, notes cleared | Leadership roles and report functions | Until the school's contract ends or a later limit chosen with the lawyer |
   | Deleted | Nothing | Nobody | Audit: 5 years. Receipts 30 days. Tokens 60 days. Files after the live window |
2. **Archive job.** A nightly job at the start of each academic year moves data that has left the live window. Steps per school: (a) write the summaries if they are not already present (they are also updated on approval, so this is a check), (b) verify the summaries reproduce the counts of the detail rows, (c) delete the per-student marks and clear notes, (d) write an audit entry with counts only. If (b) fails the job stops for that school and alerts the operator.
3. **Students.** A student row whose last enrolment is outside the live window is pseudonymised: name replaced by a code, admission number replaced by a hash. The school may choose to keep a register of former students with names, as a school setting that needs its own legal basis (OQ-006). The default is pseudonymise.
4. **Staff.** Deactivated staff keep the name as a label in history, since records point to them. Phone and email are cleared after the retention period after deactivation.
5. **Audit log.** Five years by default (BR-019), partitioned by month, removed by partition drop.
6. **Documents.** The file is removed after the live window. The metadata row (title, subject, stream, term, status) stays as a summary.
7. **Exit.** On termination, the school receives a complete export (CSV and PDF) before deletion (FR-SCH-004). Backups age out in 35 days at most.
8. **Legal hold.** A setting on the school, set by the platform administrator on written request, suspends the archive job for that school. Logged.
9. **Testing.** The job has a dry-run mode that prints counts. A test with synthetic old data checks that names disappear, summaries match, reports for archived years still run, and audit entries contain no names (NFR-PRI-005).
10. **Configuration, not code.** The window (two previous years) and the audit period are school and platform settings with defaults, so the lawyer's answer changes configuration.

## Consequences

- Reports for years older than the live window show counts only. Users must be told. A report for an archived year cannot list absentee names.
- The job must be correct and idempotent. Bugs here delete data irreversibly, so restore drills and dry-run output review are required before the first archive run.
- Summaries must be stored from the start (in R1) or the archive step would lose totals. The summary table is updated on approval and on revision.
- A student returning after a long absence can be re-enrolled as a new student if pseudonymised. This is accepted.
- Data subject requests (deletion) use the same pseudonymisation function.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| Keep everything forever | Maximises stored child data and risk, and a table that only grows. No known requirement to keep names in attendance for decades |
| Delete everything at year end (source reading) | Breaks term-over-term comparison and reports for the previous year. Too short for disputes |
| Move detail to cold storage with names | Still personal data held, with another access path to control. Only if a lawyer requires the detail |
| Anonymise by removing student id from marks, keep marks | Rows without a student are summaries with extra steps. Use the summary table |
| Per-school retention chosen freely | Inconsistent reports and compliance. Configurable inside limits only |
| Archive at the end of the term | Too short for year-on-year analysis of a student's attendance by the discipline masters |

## Notes

- Retention defaults are not legal advice.
- Re-open when OQ-006 is answered.
