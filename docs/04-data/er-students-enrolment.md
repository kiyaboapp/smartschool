# ER: Students and enrolment

The roll and its history. Attendance totals are derived from the roll and the marks, never typed (ADR-0010).

Requirements and decisions: FR-STU-001 to FR-STU-005, BR-006, BR-016, BR-017, ADR-0010, ADR-0011.

Tables of this domain carry their columns. Tables shown without columns belong to another domain (see [er-overview.md](er-overview.md)). Every school-owned table also has `school_id` with a foreign key to `schools`, and columns such as `entered_by_membership_id` reference `memberships`. Those two relations are left out of the drawing to keep it readable, they are listed in the [data dictionary](data-dictionary.md).

```mermaid
erDiagram
    enrolments {
        uuid id PK
        uuid school_id
        uuid student_id FK
        uuid stream_id FK
        uuid academic_year_id FK
        date valid_from
        date valid_to
        enrol_reason reason
        timestamptz created_at
    }
    students {
        uuid id PK
        uuid school_id
        text admission_no
        text full_name
        sex_code sex
        date date_of_birth
        student_status status
        timestamptz pseudonymised_at
        timestamptz created_at
        timestamptz updated_at
    }
    students ||--o{ absentee_followups : "student_id"
    students ||--o{ attendance_marks : "student_id"
    students ||--o{ enrolments : "student_id"
    streams ||--o{ enrolments : "stream_id, academic_year_id"
```

## Tables

| Table | Purpose |
|-------|---------|
| [`enrolments`](data-dictionary.md#enrolments) | History of which stream a student belongs to. An exclusion constraint allows at most one enrolment on any date (BR-017). The roll of a stream on a day is derived from this table (ADR-0010). |
| [`students`](data-dictionary.md#students) | A student of one school. Sex is M or F (BR-016). No photo, no guardian data, no national id (NFR-PRI-002). Pseudonymised by the retention job (ADR-0011). |

## Design notes

- `students` holds identity only: admission number, name, sex (M or F), optional date of birth, status. No guardian data, no photo, no national id (NFR-PRI-002). Guardian contact stays an open question for R3 (OQ-015), so the draft has no guardians table.
- `enrolments` keeps history. An exclusion constraint on `(school_id, student_id, daterange(valid_from, valid_to))` allows at most one enrolment on any date (BR-017). Moving a student closes one row and opens another, see the test T15.2.
- `valid_to` is exclusive. The roll of a stream on a day is `private.roll_on(school, stream, day)`.
- A composite foreign key `(school_id, stream_id, academic_year_id)` to `streams` makes it impossible to enrol a student in a stream of another year under the wrong year label.
- Pseudonymisation (`private.pseudonymise_student`) replaces the name by a code and the admission number by a hash when the last enrolment leaves the live window (ADR-0011 item 3).

Back to the [data section](README.md).
