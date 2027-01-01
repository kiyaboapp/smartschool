# Business rules

ID scheme: `BR-NNN`. A business rule is a constraint or policy the system enforces. Rules are referenced by [functional requirements](functional.md), [state machines](state-machines.md) and [acceptance criteria](acceptance-criteria.md). "Defaults" are school settings unless noted.

## Identity, tenancy and roles

| ID | Rule | Enforcement |
|----|------|-------------|
| BR-001 | Every record except platform metadata belongs to exactly one school. Reads and writes are limited to the user's school. | Database policy (NFR-SEC-002) |
| BR-002 | Permissions come only from role assignments. Job titles never grant anything. Roles are those in [roles-and-permissions.md](roles-and-permissions.md). | Database and UI |
| BR-003 | A membership may hold several roles at once. Each assignment has a scope and valid dates. Overlapping assignments of the same role and scope are merged. | Constraint |
| BR-004 | **No self-review.** The author (`entered_by`) and the teacher concerned can never approve or return the same record. If the chain lands on them the item moves to the next level. | Check in the review function |
| BR-005 | A reviewer can only approve or return. Returning needs a written reason of at least 10 characters. A reviewer cannot change figures, topics, or names. | Review function has no edit path |
| BR-006 | Attendance totals are derived from per-student marks, so totals and names cannot disagree. Enrolled equals present plus truant plus permitted plus sick, counted separately for each sex. | Derived values |
| BR-007 | A class teacher can record only for the stream they hold a valid assignment for. The subject teacher can record only for periods where they are the timetabled teacher, or the cover teacher (FR-LES-011). | Policy |
| BR-008 | The last `school_admin` of a school cannot be removed or suspended. | Constraint |

## Attendance and lessons

| ID | Rule | Enforcement |
|----|------|-------------|
| BR-009 | An approved record is immutable. A correction is a revision. The last approved version is effective until the revision is approved. Every version is kept. | Versioned table |
| BR-010 | Attendance has exactly one record per stream per school day. Lesson records have exactly one live record per timetable period occurrence. | Unique constraint on a business key that includes the school |
| BR-011 | Only school days are open for entry. A school day is inside the current term, not a holiday, and a working day of the school (default Monday to Friday, a school setting). | Check |
| BR-012 | Reason for absence or missed lesson is a category plus optional short note. No diagnosis or medical detail is stored or accepted. The UI warns when a note looks like a diagnosis (simple keyword list, advisory). | Schema and UI |
| BR-013 | Each timetable period needs an outcome record. A period without one after its end time is "Not entered" (Haijajazwa). | Derived status |
| BR-014 | "Not entered", "Not taught", "Pending" and "Compensated" are different states and must never be merged in reports or charts. | Report definitions |
| BR-015 | Every taught period should have an exercise and every period should link to a plan. These are compliance indicators shown in reports, not blockers for submission. | Indicators |
| BR-016 | Sex is recorded as M or F because official Tanzanian school returns and examination registration use that classification. This is a known limitation (OQ-005). No other value is accepted in R1 to R3 until the official returns change. | Enumerated type |
| BR-017 | A student has at most one active enrolment at a time. Enrolment history is never overwritten. | Exclusion constraint |

## Data lifecycle

| ID | Rule | Enforcement |
|----|------|-------------|
| BR-018 | Retention default: operational detail (attendance marks, lesson records, follow-ups) for the current and previous two academic years. Then archived read-only with names removed from attendance detail. Aggregates stay. The period is provisional until a lawyer confirms the requirement (OQ-006). | Scheduled job |
| BR-019 | Audit log entries are kept for 5 years by default and hold identifiers only (NFR-PRI-006). | Schema |

## Missed lessons

| ID | Rule | Enforcement |
|----|------|-------------|
| BR-020 | A compensation is confirmed by someone other than the teacher. `assistant_academic` may confirm only after the teacher's own report exists. `chief_academic` or `deputy_head` may confirm without it if the teacher has no working account, with a recorded reason, and the case is flagged "confirmed without teacher report". | Check |
| BR-021 | A promised make-up time must be in the future when recorded. After the time passes without a report the case is Overdue. Overdue is derived, never set by hand. | Derived status |
| BR-022 | A make-up lesson is itself a lesson record in a free slot, so that the teacher's hours and the class timetable stay consistent. | Check |
| BR-023 | The original missed period is never changed to "taught". It keeps "not taught" with a "compensated" badge. | Report definitions |
| BR-024 | Rescheduling keeps all earlier promises. More than 2 reschedules needs `deputy_head`. | Check |
| BR-025 | A case can be waived only with a reason and with `deputy_head` acknowledgement. Waived cases show separately and are included in head reports. | Check |
| BR-026 | The Head comment closes a case. A closed case is read-only. | State machine |

## Approvals and fallback

| ID | Rule | Enforcement |
|----|------|-------------|
| BR-027 | The approval chain per record type is in [roles-and-permissions.md section 6](roles-and-permissions.md#6-approval-chains-and-the-fallback-approver-design). Fallback depends only on delegation, timeout, exclusion or vacancy. | Review function |
| BR-028 | Staff attendance never decides who may approve. | Design rule |
| BR-029 | Review is compare-and-set. The first valid review wins. A later reviewer gets "already reviewed". | Transaction |
| BR-030 | A level 4 override by `head_teacher` needs a written comment and is flagged in reports and the audit log. | Check |
| BR-031 | Delegations are time-limited and end automatically. A delegate gets the reviewer's powers only for record types named in the delegation. | Constraint |

## Reports

| ID | Rule | Enforcement |
|----|------|-------------|
| BR-032 | Reports use approved data. Pending and returned records are counted separately and never included in totals. | Report definitions |
| BR-033 | Multi-day attendance reports count student-days and state the number of school days used. Average attendance rate equals present student-days divided by enrolled student-days, with a per-sex split. | Report definitions |
| BR-034 | Topic coverage percent equals the number of syllabus subtopics with at least one approved taught record divided by the number of subtopics, for the subject, stream and range. | Report definition |
| BR-035 | A report states its range, generated time, filters and data cut-off. | Report template |

## Textbooks

| ID | Rule | Enforcement |
|----|------|-------------|
| BR-036 | Required books = ceil(enrolled students / target students per book). Shortfall = max(0, required minus usable). Usable = the quantity in good condition (FR-BOK-001). Damaged or lost copies are kept in a separate count and are never part of usable, so nothing is subtracted twice. Calculated per subject and form. Target default is 1 student per book. A configured "1:4" means 4 students per book. | Formula |

## Accounts

| ID | Rule | Enforcement |
|----|------|-------------|
| BR-037 | Phone numbers are stored in E.164 format (+255...). A phone or email identifies at most one account. | Constraint |
| BR-038 | Temporary passwords expire after 48 hours and can be used once. | Identity provider |
| BR-039 | Staff who leave are deactivated, never deleted, so history stays consistent. | Soft delete |
