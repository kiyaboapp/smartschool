# ADR-0015: Soft delete, record versions and the audit log

- **Status:** Accepted
- **Date:** 2027-01-01
- **Deciders:** Product owner, planning agent
- **Related:** [audit-and-logging.md](../03-architecture/audit-and-logging.md), FR-AUD-001, FR-AUD-002, FR-USR-009, FR-ATT-010, FR-LES-008, BR-009, BR-019, BR-039, NFR-PRI-006, [ADR-0011](0011-retention-and-archive.md)

## Context

The source has an audit trigger added in a patch and a `set_enrolment` trigger that hides changes. Approved records are sent back to "pending" when edited, which blanks them in reports. Staff "who leave are deactivated, never deleted" is a requirement here (BR-039), and the audit log must not become a second copy of personal data (NFR-PRI-006). Three needs overlap: keep history so reports are reproducible, allow removal when the law or retention requires it, and prove who did what.

## Decision

1. **Three mechanisms, each for one purpose.**
   | Mechanism | Purpose | Applies to |
   |-----------|---------|-----------|
   | **Soft delete** (`deleted_at` or `status`) | Hide a row that other rows still point to | Reference data (streams, subjects, topics, timetable slots), memberships (deactivated), students (status) |
   | **Versions (revisions)** | Keep earlier content of a record under review or corrected | Attendance sessions and marks, lesson records, documents |
   | **Audit log** | Evidence of actions | Security and workflow events |
2. **Approved records are immutable.** A correction starts a revision with a reason. The last approved version stays effective until the revision is approved (BR-009). The old version remains. The source behaviour of sending an approved record back to pending is removed.
3. **No hard delete by users.** A trigger blocks `delete` on protected tables. Hard deletion happens only through the retention and data subject functions, which write an audit entry.
4. **Audit log design.** Append-only table, partitioned by month, written only by one definer function in the same transaction as the action. Fixed event codes. The `detail` column is built from typed, allow-listed arguments and holds identifiers, status changes and counts, never names, free text, phone numbers or emails. Readable by `school_admin` and `head_teacher` of the school (FR-AUD-002).
5. **Business history (reasons, comments, explanations) lives in the workflow tables**, not in the audit log. It is visible to the roles that can see the record. Length limited, with an advisory warning against names and health details.
6. **Tamper evidence** by hash chain per school is an R2 option (could). Database owner access remains an operator trust matter ([security-and-threat-model.md](../03-architecture/security-and-threat-model.md)).
7. **Audit retention** is 5 years by default (BR-019), partition drop.
8. **Reads are not audited**, except exports, support access, merges and (if a lawyer requires) the absentee name views.

## Consequences

- Queries on reference data must filter `deleted_at is null`. Views for the app hide deleted rows, and the sync layer sends tombstones ([ADR-0009](0009-offline-sync.md)).
- Version tables grow. The archive job removes old versions with the detail ([ADR-0011](0011-retention-and-archive.md)).
- The audit writer is a high-value definer function, in the register and reviewed.
- The approach makes "undo" explicit. A wrong approval is corrected by a revision, and both actions appear in history.
- Developers cannot add ad hoc audit text. A new event needs a code and a reviewer.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| **Hard delete with a separate history table filled by trigger** | Copies personal data into the history table, doubling the privacy surface |
| **Generic row-level audit of every table change, with old and new values** | Easy to build and covers everything, but copies names and notes into the log and grows very fast. Breaks NFR-PRI-006 |
| **Event sourcing for the whole system** | Large change in style and tooling for a domain that has clear state machines. Not needed |
| **Audit in an external logging service** | Another processor holding data, and another access path. Retention on the paid plan is 7 days only (pricing page), so the database is the durable place |
| **Send approved records back to pending on edit (source)** | Blanks reports during the wait and hides what was approved |
| **Audit every read** | Large volume, low value, and a second record of who looked at which child |
