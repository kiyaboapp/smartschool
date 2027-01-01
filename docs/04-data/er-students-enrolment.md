# ER: Students and enrolment

The student, the roll and its history, guardians and the settings behind the derived measures. Attendance totals and student measures are derived from the roll and the marks, never typed (ADR-0010, ADR-0018).

Requirements and decisions: FR-STU-001 to FR-STU-005, BR-006, BR-016, BR-017, ADR-0010, ADR-0011, ADR-0018.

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
    guardians {
        uuid id PK
        uuid school_id
        text full_name
        text phone_e164
        timestamptz created_at
        timestamptz updated_at
    }
    student_flag_dismissals {
        uuid id PK
        uuid school_id
        uuid student_id FK
        date dismissed_on
        text reason
        uuid dismissed_by_membership_id FK
        timestamptz created_at
    }
    student_guardians {
        uuid school_id PK
        uuid student_id PK
        uuid guardian_id PK
        guardian_relationship relationship
        boolean is_primary
        text consent_ref
        date consent_on
        date ended_on
        timestamptz created_at
    }
    student_measure_settings {
        uuid school_id PK
        smallint consecutive_absence_days
        smallint repeated_absence_window_days
        smallint repeated_absence_count
        smallint pattern_window_days
        smallint pattern_min_absences
        smallint pattern_share_pct
        smallint trend_window_days
        smallint trend_drop_points
        smallint rate_floor_pct
        smallint min_days_for_rate
        boolean rate_excludes_excused
        timestamptz updated_at
    }
    student_status_events {
        uuid id PK
        uuid school_id
        uuid student_id FK
        student_event_kind kind
        date effective_on
        student_status from_status
        student_status to_status
        text other_school_name
        text reason
        uuid recorded_by_membership_id FK
        timestamptz created_at
    }
    students {
        uuid id PK
        uuid school_id
        text admission_no
        text first_name
        text middle_name
        text last_name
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
    guardians ||--o{ student_guardians : "guardian_id"
    students ||--o{ student_flag_dismissals : "student_id"
    students ||--o{ student_guardians : "student_id"
    students ||--o{ student_status_events : "student_id"
    streams ||--o{ enrolments : "stream_id, academic_year_id"
```

## Tables

| Table | Purpose |
|-------|---------|
| [`enrolments`](data-dictionary.md#enrolments) | History of which stream a student belongs to. An exclusion constraint allows at most one enrolment on any date (BR-017). The roll of a stream on a day is derived from this table (ADR-0010). |
| [`guardians`](data-dictionary.md#guardians) | A parent or guardian: name and one phone number. Role restricted (ADR-0018 point 5). |
| [`student_flag_dismissals`](data-dictionary.md#student_flag_dismissals) | A written reason for not acting on an at-risk prompt. The flag returns when a later absence is approved. |
| [`student_guardians`](data-dictionary.md#student_guardians) | Student to guardian link with relationship, primary contact and the paper consent reference. |
| [`student_measure_settings`](data-dictionary.md#student_measure_settings) | Thresholds of the derived measures, one row per school. |
| [`student_status_events`](data-dictionary.md#student_status_events) | Append-only history: admission, transfer in or out, promotion, repeat, graduation, discontinuation, readmission, death. A trigger validates the transition and moves `students.status`. |
| [`students`](data-dictionary.md#students) | The central entity (ADR-0018): name parts, sex (M or F, BR-016), optional date of birth, current status. No photo, no national id (NFR-PRI-002), no illness detail (BR-012). Pseudonymised by the retention job (ADR-0011). |

## Design notes

- **Name.** Structured parts (`first_name`, optional `middle_name`, `last_name`) are the source. `full_name` is a stored generated column, so the display name and the parts cannot differ and a user cannot write it. Other name fields (nickname, maiden name) are not kept, minimisation.
- **Status.** `students.status` is the current state. Users have no privilege to write it. An insert into `student_status_events` runs a trigger that checks the transition ([state-diagrams-reference.md](state-diagrams-reference.md) section 7), refuses a future date or a date before the previous event, fills `from_status` and `to_status`, updates the student and, for a leaving event, ends the open enrolment on the event date. A new student must get a first event (admission or transfer in) in the same transaction, a deferred constraint trigger checks it.
- **Enrolment keeps history.** An exclusion constraint on `(school_id, student_id, daterange(valid_from, valid_to))` allows at most one enrolment on any date (BR-017). Moving a student closes one row and opens another, see the test T15.2. `valid_to` is exclusive. The roll of a stream on a day is `private.roll_on(school, stream, day)`.
- **Term and form are not stored on `enrolments`.** The stream names the form (`streams.level_id`) and the dates name the term, so the view `student_enrolment_terms` derives them. A stored copy could disagree with the stream. Promotion to the next form is a new enrolment row in a stream of the next academic year with reason `promotion`, plus a `promoted` event. Readmission does not reopen the roll by itself: the school admin adds an enrolment with reason `readmission` (T21.36b).
- A composite foreign key `(school_id, stream_id, academic_year_id)` to `streams` makes it impossible to enrol a student in a stream of another year under the wrong year label.
- **Guardians** are separate from the student so that contact data can be restricted by role and removed alone. One guardian row can serve several siblings of the same school. A guardian never links two schools (composite key). Parent SMS stays off by default (ADR-0013, OQ-015), `consent_ref` and `consent_on` record what the school holds on paper.
- **Derived measures** are views over approved marks and enrolments (`student_attendance_days`, `student_term_attendance`, `student_attendance_signals`, `student_at_risk`), with thresholds in `student_measure_settings`. Nothing derived is stored. See [derived-student-measures.md](derived-student-measures.md).
- **Pseudonymisation** (`private.pseudonymise_student`) replaces the name parts by `Student` and a code, the admission number by a hash, removes the date of birth, the guardian links and any guardian left without a student, the dismissals, and the reason and other school name of the events (ADR-0011 item 3, T21.85, T21.86).

Back to the [data section](README.md).
