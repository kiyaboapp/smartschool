# ER: Missed-lesson follow-up and compensation

The case that starts when a not-taught record is approved, and its history.

Requirements and decisions: FR-FUP-001 to FR-FUP-010, BR-020 to BR-026, ADR-0004.

Tables of this domain carry their columns. Tables shown without columns belong to another domain (see [er-overview.md](er-overview.md)). Every school-owned table also has `school_id` with a foreign key to `schools`, and columns such as `entered_by_membership_id` reference `memberships`. Those two relations are left out of the drawing to keep it readable, they are listed in the [data dictionary](data-dictionary.md).

```mermaid
erDiagram
    followup_events {
        uuid id PK
        uuid school_id
        uuid followup_id FK
        text kind
        followup_state from_state
        followup_state to_state
        uuid actor_membership_id FK
        timestamptz promised_at
        text note
        timestamptz at
    }
    lesson_followups {
        uuid id PK
        uuid school_id
        uuid lesson_record_id FK
        followup_state state
        text explanation_kind
        timestamptz promised_at
        smallint reschedule_count
        uuid makeup_lesson_record_id FK
        timestamptz makeup_reported_at
        uuid confirmed_by_membership_id FK
        boolean confirmed_without_teacher_report
        text waiver_reason
        uuid waiver_requested_by_membership_id FK
        app_role waiver_requested_role
        text head_comment
        timestamptz closed_at
        timestamptz created_at
        timestamptz updated_at
    }
    lesson_followups ||--o{ followup_events : "followup_id"
    lesson_records |o--o{ lesson_followups : "makeup_lesson_record_id"
    lesson_records ||--o| lesson_followups : "lesson_record_id"
```

## Tables

| Table | Purpose |
|-------|---------|
| [`followup_events`](data-dictionary.md#followup_events) | Append-only history of the case: explanation, every promise and reschedule, make-up report, confirmation, waiver, close (BR-024). |
| [`lesson_followups`](data-dictionary.md#lesson_followups) | The missed-lesson case opened when a not_taught record is approved (FR-FUP-001). Overdue is derived in the view lesson_followup_status. |

## Design notes

- `lesson_followups` has `unique (school_id, lesson_record_id)`: one case per missed period. The system creates it in `review_lesson_record` when a `not_taught` record is approved.
- The stored state never says Overdue. The view `lesson_followup_status` adds `is_overdue` as `state = promised and promised_at < now()` (BR-021).
- `followup_events` keeps every promise and reschedule with its time (BR-024). The limit of reschedules is `school_settings.reschedule_limit`, above it only `deputy_head` can reschedule.
- A make-up is itself a lesson record (`makeup_lesson_record_id`), so taught hours and the timetable stay consistent (BR-022). The original record is never changed (BR-023).
- Confirmation needs a second party. The keyer of the make-up record and the teacher concerned cannot confirm. `confirm_without_report` is only for `chief_academic` or `deputy_head` when the teacher has no working account, with a reason, and sets `confirmed_without_teacher_report` (BR-020).
- `deputy_head` confirms only when no `chief_academic` is available: no holder other than the teacher concerned, or every holder has declared unavailability for lessons (error `chief_available`). `assistant_academic` confirms only a teacher report.
- A waiver needs two people: `chief_academic` requests with a reason and `deputy_head` completes, or the reverse (BR-025). Neither may be the teacher concerned. It is allowed from `recorded`, `explanation_received`, `promised` (which includes overdue) and `makeup_reported`, so a case for a teacher who has left can end as `waived` and `compensated` stays reserved for a real make-up lesson. Closing needs `head_teacher` and a comment of 10 characters or more (BR-026).

Back to the [data section](README.md).
