# ER: Academic structure

Years, terms, forms, streams, subjects, the syllabus, the period grid, the timetable, holidays and the duty roster.

Requirements and decisions: FR-ORG-001 to FR-ORG-007, BR-011, ADR-0014.

Tables of this domain carry their columns. Tables shown without columns belong to another domain (see [er-overview.md](er-overview.md)). Every school-owned table also has `school_id` with a foreign key to `schools`, and columns such as `entered_by_membership_id` reference `memberships`. Those two relations are left out of the drawing to keep it readable, they are listed in the [data dictionary](data-dictionary.md).

```mermaid
erDiagram
    academic_years {
        uuid id PK
        uuid school_id
        text name
        date starts_on
        date ends_on
        timestamptz created_at
    }
    class_subjects {
        uuid id PK
        uuid school_id
        uuid level_id FK
        uuid subject_id FK
    }
    duty_roster {
        uuid id PK
        uuid school_id
        uuid membership_id FK
        date starts_on
        date ends_on
    }
    holidays {
        uuid id PK
        uuid school_id
        date on_date
        text name
        holiday_kind kind
    }
    levels {
        uuid id PK
        uuid school_id
        text code
        text name
        smallint ordinal
        level_stage stage
    }
    periods {
        uuid id PK
        uuid school_id
        smallint period_no
        text label
        time starts_at
        time ends_at
    }
    streams {
        uuid id PK
        uuid school_id
        uuid level_id FK
        uuid academic_year_id FK
        text name
        boolean is_active
        timestamptz deleted_at
        timestamptz created_at
    }
    subjects {
        uuid id PK
        uuid school_id
        text name
        text code
        timestamptz deleted_at
    }
    subtopics {
        uuid id PK
        uuid school_id
        uuid topic_id FK
        text title
        integer position
        timestamptz deleted_at
    }
    terms {
        uuid id PK
        uuid school_id
        uuid academic_year_id FK
        smallint term_no
        date starts_on
        date ends_on
    }
    timetable_slots {
        uuid id PK
        uuid school_id
        uuid term_id FK
        uuid stream_id FK
        uuid subject_id FK
        uuid teacher_membership_id FK
        uuid period_id FK
        smallint weekday
        text room
        date valid_from
        date valid_to
        timestamptz created_at
    }
    topics {
        uuid id PK
        uuid school_id
        uuid class_subject_id FK
        text title
        integer position
        timestamptz deleted_at
    }
    levels |o--o{ announcements : "audience_level_id"
    streams ||--o{ attendance_sessions : "stream_id"
    streams ||--o{ attendance_summaries : "stream_id"
    levels ||--o{ class_subjects : "level_id"
    subjects ||--o{ class_subjects : "subject_id"
    subjects ||--o{ documents : "subject_id"
    streams |o--o{ documents : "stream_id"
    terms ||--o{ documents : "term_id"
    memberships ||--o{ duty_roster : "membership_id"
    streams ||--o{ enrolments : "stream_id, academic_year_id"
    timetable_slots ||--o{ lesson_records : "slot_id"
    topics |o--o{ lesson_records : "topic_id"
    subtopics |o--o{ lesson_records : "subtopic_id"
    streams |o--o{ role_assignments : "stream_id"
    subjects |o--o{ role_assignments : "subject_id"
    levels ||--o{ streams : "level_id"
    academic_years ||--o{ streams : "academic_year_id"
    topics ||--o{ subtopics : "topic_id"
    academic_years ||--o{ terms : "academic_year_id"
    terms ||--o{ timetable_slots : "term_id"
    streams ||--o{ timetable_slots : "stream_id"
    subjects ||--o{ timetable_slots : "subject_id"
    memberships ||--o{ timetable_slots : "teacher_membership_id"
    periods ||--o{ timetable_slots : "period_id"
    class_subjects ||--o{ topics : "class_subject_id"
```

## Tables

| Table | Purpose |
|-------|---------|
| [`academic_years`](data-dictionary.md#academic_years) | An academic year with start and end dates. Years of one school cannot overlap. |
| [`class_subjects`](data-dictionary.md#class_subjects) | Which subject is taught at which level. Topics hang off this pair (FR-ORG-004). |
| [`duty_roster`](data-dictionary.md#duty_roster) | Who is the teacher on duty in a date range (FR-ORG-006). The only source of the duty_teacher role. |
| [`holidays`](data-dictionary.md#holidays) | Public, school and exam days when no entry is expected (FR-ORG-007). |
| [`levels`](data-dictionary.md#levels) | Form I to Form VI, with stage O (ordinary) or A (advanced) derived from the ordinal (FR-ORG-002). |
| [`periods`](data-dictionary.md#periods) | The period grid of the school day (start and end time). |
| [`streams`](data-dictionary.md#streams) | A stream of a level in an academic year (for example Form II A). Soft deleted by deleted_at. |
| [`subjects`](data-dictionary.md#subjects) | Subjects of the school (FR-ORG-003). |
| [`subtopics`](data-dictionary.md#subtopics) | Syllabus subtopics. Topic coverage is counted against these (BR-034). |
| [`terms`](data-dictionary.md#terms) | Two or three terms per year (FR-ORG-001). The current term is derived from the date, there is no "current" flag. |
| [`timetable_slots`](data-dictionary.md#timetable_slots) | A weekly slot: stream, subject, teacher, period, weekday, effective dates. Exclusion constraints reject clashes of teacher, stream and room (FR-ORG-005). |
| [`topics`](data-dictionary.md#topics) | Syllabus topics of a subject at a level, ordered. |

## Design notes

- A `level` is a class such as Form II. A `stream` is a level in an academic year (Form II A in 2027). `streams` carries `unique (school_id, id, academic_year_id)` so that an enrolment can prove that stream and year agree with a composite foreign key.
- "Current term" is not stored. A day is a school day when it lies inside a term, is not in `holidays` and its ISO weekday is in `school_settings.working_days` (default Monday to Friday, `private.is_school_day`). Opening hours (`day_start`, `day_end`) define a school hour for review deadlines. BR-011 is enforced by triggers on sessions and lesson records.
- `timetable_slots` has three exclusion constraints: one teacher, one stream and one room cannot be in two places in the same period, weekday and date range.
- Topics hang off `class_subjects` (a subject at a level). A lesson record must use a topic that belongs to the subject and level of its slot (trigger `lessons_validate`).
- `duty_roster` is the only source of the `duty_teacher` role. `private.is_on_duty` reads it with the school date.
- Soft delete: `streams`, `subjects`, `topics`, `subtopics` carry `deleted_at`. Queries for the app filter on null and the sync layer sends tombstones (ADR-0015).

Back to the [data section](README.md).
