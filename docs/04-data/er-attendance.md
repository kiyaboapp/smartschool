# ER: Attendance

Student attendance per stream and day with derived totals, and daily staff attendance.

Requirements and decisions: FR-ATT-001 to FR-ATT-013, FR-STF-001 to FR-STF-005, BR-004 to BR-006, BR-009, BR-010, BR-029, ADR-0003, ADR-0010.

Tables of this domain carry their columns. Tables shown without columns belong to another domain (see [er-overview.md](er-overview.md)). Every school-owned table also has `school_id` with a foreign key to `schools`, and columns such as `entered_by_membership_id` reference `memberships`. Those two relations are left out of the drawing to keep it readable, they are listed in the [data dictionary](data-dictionary.md).

```mermaid
erDiagram
    absentee_followups {
        uuid id PK
        uuid school_id
        uuid session_id FK
        uuid student_id FK
        text contact_kind
        date contacted_on
        text outcome
        date next_action_on
        text note
        uuid entered_by_membership_id FK
        timestamptz created_at
        timestamptz updated_at
    }
    attendance_marks {
        uuid school_id PK
        uuid session_id PK,FK
        integer revision_no PK
        uuid student_id PK,FK
        attendance_status status
        timestamptz marked_at
    }
    attendance_sessions {
        uuid id PK
        uuid school_id
        uuid stream_id FK
        date day
        review_status status
        integer revision_no
        integer approved_revision_no
        integer submission_no
        text revision_reason
        uuid entered_by_membership_id FK
        uuid submitted_by_membership_id FK
        timestamptz submitted_at
        timestamptz approved_at
        timestamptz created_at
        timestamptz updated_at
    }
    attendance_summaries {
        uuid school_id PK
        uuid session_id PK,FK
        sex_code sex PK
        uuid stream_id FK
        date day
        integer revision_no
        integer enrolled
        integer present
        integer truant
        integer permitted
        integer sick
        timestamptz approved_at
    }
    staff_attendance {
        uuid id PK
        uuid school_id
        uuid membership_id FK
        date day
        staff_presence presence
        staff_absence_reason absence_reason
        review_status status
        integer submission_no
        uuid entered_by_membership_id FK
        timestamptz submitted_at
        timestamptz approved_at
        timestamptz created_at
    }
    students ||--o{ absentee_followups : "student_id"
    attendance_sessions ||--o{ absentee_followups : "session_id"
    attendance_sessions ||--o{ attendance_marks : "session_id"
    students ||--o{ attendance_marks : "student_id"
    streams ||--o{ attendance_sessions : "stream_id"
    attendance_sessions ||--o{ attendance_summaries : "session_id"
    streams ||--o{ attendance_summaries : "stream_id"
    memberships ||--o{ staff_attendance : "membership_id"
```

## Tables

| Table | Purpose |
|-------|---------|
| [`absentee_followups`](data-dictionary.md#absentee_followups) | Discipline follow-up of an absent student: contact made, outcome, next action date (FR-ATT-007). Only for a student marked absent in the approved marks of the session. No medical detail (BR-012). |
| [`attendance_marks`](data-dictionary.md#attendance_marks) | One mark per student on the roll, per revision. Totals are counted from these rows (BR-006). Frozen once the session is submitted. |
| [`attendance_sessions`](data-dictionary.md#attendance_sessions) | One attendance record per stream and school day (BR-010). Holds workflow state and revision pointers, never counts. |
| [`attendance_summaries`](data-dictionary.md#attendance_summaries) | Approved figures per session and sex, written by the review function from the marks. The count-only view for roles without names and the archive tier (ADR-0011). A check keeps enrolled equal to the sum of the four statuses. |
| [`staff_attendance`](data-dictionary.md#staff_attendance) | Daily attendance of staff, entered by the discipline masters (their own by the other master or by deputy_head) and reviewed by deputy_head, then head_teacher (FR-STF-001 to FR-STF-005). Nobody enters their own. |

## Design notes

- `attendance_sessions` has the business key `(school_id, stream_id, day)` (BR-010). It stores the workflow state and two revision pointers: `revision_no` (newest marks set) and `approved_revision_no` (the set that reports use). No column holds a count.
- `attendance_marks` has one row per student per revision, with the primary key `(school_id, session_id, revision_no, student_id)`. A trigger rejects a mark for a student who is not on the roll that day. The function `submit_attendance` rejects a set that does not equal the roll. So "count and name mismatch" cannot exist (BR-006, AT-003).
- The views `attendance_counts` and `attendance_absentees` count from marks and run with the caller rights (`security_invoker`). Roles that may not see names read `attendance_summaries`, which holds approved figures only and is written by the review function. A check keeps `enrolled = present + truant + permitted + sick` per sex.
- A correction of an approved day is a new marks set (`request_attendance_revision`). Reports keep using `approved_revision_no` until the revision is approved. A rejected or withdrawn revision leaves the approved set in force, and every set is kept until retention (BR-009).
- `submission_no` is the compare-and-set token. The reviewer passes the number they saw, a later submission or an earlier review makes the call fail with `already_reviewed` (BR-029).
- `staff_attendance` forbids `entered_by = membership_id` (FR-STF-002) and requires a reason category exactly when the person is absent. It is never an input to review eligibility (BR-028).
- Head teacher rights: the policy on `attendance_marks` gives `head_teacher` the marks set that equals `approved_revision_no` (FR-ATT-009, AT-004), and the set under review only from the moment the head is an eligible reviewer (`private.can_review_now`), so the last-resort override is informed. Pending sessions are otherwise visible as rows without figures, so leadership can count them by status.
- `staff_attendance` is readable as rows by `deputy_head`, the academic office and the discipline masters. `school_admin` has no row access (absence reasons are P4) and reads approved counts through `staff_attendance_counts`. A discipline master's own row is entered by the other master or by `deputy_head` (policy with `private.is_discipline_master`).
- `absentee_followups` (FR-ATT-007) records contact, outcome and next action date for a student who is absent in the approved marks. A trigger refuses a session that is not approved and a student who was not absent, so the head, who reads the table, still sees approved data only.

Back to the [data section](README.md).
