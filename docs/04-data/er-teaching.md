# ER: Lesson records and exercises

What happened in each timetable period, with a review state and revisions that never blank the approved record.

Requirements and decisions: FR-LES-001 to FR-LES-012, BR-004, BR-005, BR-009, BR-010, BR-013 to BR-015, ADR-0004.

Tables of this domain carry their columns. Tables shown without columns belong to another domain (see [er-overview.md](er-overview.md)). Every school-owned table also has `school_id` with a foreign key to `schools`, and columns such as `entered_by_membership_id` reference `memberships`. Those two relations are left out of the drawing to keep it readable, they are listed in the [data dictionary](data-dictionary.md).

```mermaid
erDiagram
    exercises {
        uuid id PK
        uuid school_id
        uuid lesson_record_id FK
        boolean given
        smallint exercise_count
        boolean marked
        boolean feedback_given
        timestamptz updated_at
    }
    lesson_records {
        uuid id PK
        uuid school_id
        uuid slot_id FK
        date occurrence_date
        review_status status
        lesson_outcome outcome
        uuid topic_id FK
        uuid subtopic_id FK
        missed_reason missed_reason
        text note
        uuid document_id FK
        uuid teacher_membership_id FK
        uuid entered_by_membership_id FK
        jsonb pending_revision
        text revision_reason
        integer submission_no
        timestamptz submitted_at
        timestamptz approved_at
        timestamptz created_at
        timestamptz updated_at
    }
    lesson_records ||--o| exercises : "lesson_record_id"
    lesson_records |o--o{ lesson_followups : "makeup_lesson_record_id"
    lesson_records ||--o| lesson_followups : "lesson_record_id"
    timetable_slots ||--o{ lesson_records : "slot_id"
    topics |o--o{ lesson_records : "topic_id"
    subtopics |o--o{ lesson_records : "subtopic_id"
    documents |o--o{ lesson_records : "document_id"
    memberships ||--o{ lesson_records : "teacher_membership_id"
```

## Tables

| Table | Purpose |
|-------|---------|
| [`exercises`](data-dictionary.md#exercises) | Exercise compliance of a lesson record: given, how many, marked, feedback (FR-LES-003). Warnings only, never blockers. |
| [`lesson_records`](data-dictionary.md#lesson_records) | Outcome of one timetable period on one date: taught or not taught, with topic or reason. entered_by and teacher are separate (FR-LES-007). A revision waits in pending_revision while the approved content stays effective (BR-009). |

## Design notes

- A lesson record is keyed by `(school_id, slot_id, occurrence_date)` (BR-010). `teacher_membership_id` (who taught) and `entered_by_membership_id` (who keyed it) are separate (FR-LES-007). Insert policy `lesson_records_insert` applies `school_settings.lesson_entry_mode` through `private.mode_allows_entry`.
- There is no "not entered" row. Not entered is derived: a period that has ended on a school day with no record (ADR-0004, state-machines.md section 6). Reports must never merge it with `not_taught`.
- The content of an approved record is immutable for users. A correction stores the proposed content in `pending_revision`, sets the status to `revising`, and keeps the approved columns effective. On approval the content is applied and the pending value is cleared.
- The constraint `(status = revising) = (pending_revision is not null)` keeps both in step. A revision that would turn a missed lesson into a taught one is blocked while a follow-up case exists.
- The head reads a record when `status = approved`, or when it is under review (`submitted` or `revising`) and the head is an eligible reviewer now (`private.can_review_now`). The policy does not test `approved_at`: that column survives a `revising` state and would expose `pending_revision` and `revision_reason` to the head. The trade-off is that a lesson with a pending revision disappears from the head's list until it reaches the head's level.
- `exercises` is 1:1 with a lesson record and only holds compliance flags. A check rejects an impossible combination (no exercise given but marked).

Back to the [data section](README.md).
