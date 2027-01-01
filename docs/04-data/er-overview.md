# ER overview

All 50 tables of [schema.draft.sql](schema.draft.sql) and their foreign keys, without columns. Column detail is in the domain diagrams and in the [data dictionary](data-dictionary.md).

Left out of this drawing to keep it readable: the relation of every school-owned table to `schools` through `school_id`, and the actor columns that reference `memberships` (`entered_by_membership_id`, `reviewer_membership_id` and similar). Every foreign key that includes `school_id` is composite, for example `(school_id, stream_id)` to `streams (school_id, id)`, so a child row can never belong to a school other than its parent ([authorization-and-tenancy.md](../03-architecture/authorization-and-tenancy.md) section 2).

```mermaid
erDiagram
    students ||--o{ absentee_followups : "student_id"
    attendance_sessions ||--o{ absentee_followups : "session_id"
    memberships ||--o{ announcements : "author_membership_id"
    levels |o--o{ announcements : "audience_level_id"
    attendance_sessions ||--o{ attendance_marks : "session_id"
    students ||--o{ attendance_marks : "student_id"
    streams ||--o{ attendance_sessions : "stream_id"
    attendance_sessions ||--o{ attendance_summaries : "session_id"
    streams ||--o{ attendance_summaries : "stream_id"
    levels ||--o{ class_subjects : "level_id"
    subjects ||--o{ class_subjects : "subject_id"
    memberships ||--o{ delegations : "delegator_membership_id"
    memberships |o--o{ delegations : "delegate_membership_id"
    profiles ||--o{ device_tokens : "profile_id"
    documents ||--o{ document_versions : "document_id"
    subjects ||--o{ documents : "subject_id"
    streams |o--o{ documents : "stream_id"
    terms ||--o{ documents : "term_id"
    memberships ||--o{ documents : "owner_membership_id"
    memberships ||--o{ duty_reports : "author_membership_id"
    memberships ||--o{ duty_roster : "membership_id"
    students ||--o{ enrolments : "student_id"
    guardians ||--o{ student_guardians : "guardian_id"
    students ||--o{ student_flag_dismissals : "student_id"
    students ||--o{ student_guardians : "student_id"
    students ||--o{ student_status_events : "student_id"
    streams ||--o{ enrolments : "stream_id, academic_year_id"
    lesson_records ||--o| exercises : "lesson_record_id"
    lesson_followups ||--o{ followup_events : "followup_id"
    lesson_records |o--o{ lesson_followups : "makeup_lesson_record_id"
    lesson_records ||--o| lesson_followups : "lesson_record_id"
    timetable_slots ||--o{ lesson_records : "slot_id"
    topics |o--o{ lesson_records : "topic_id"
    subtopics |o--o{ lesson_records : "subtopic_id"
    documents |o--o{ lesson_records : "document_id"
    memberships ||--o{ lesson_records : "teacher_membership_id"
    profiles ||--o{ memberships : "profile_id"
    notifications ||--o{ notification_outbox : "notification_id"
    memberships ||--o{ notifications : "recipient_membership_id"
    profiles ||--o| platform_admins : "profile_id"
    profiles ||--o| profile_contacts : "profile_id"
    profiles ||--o{ recovery_codes : "profile_id"
    memberships ||--o{ role_assignments : "membership_id"
    streams |o--o{ role_assignments : "stream_id"
    subjects |o--o{ role_assignments : "subject_id"
    memberships ||--o{ staff_attendance : "membership_id"
    levels ||--o{ streams : "level_id"
    academic_years ||--o{ streams : "academic_year_id"
    topics ||--o{ subtopics : "topic_id"
    profiles ||--o{ support_grants : "grantee_profile_id"
    academic_years ||--o{ terms : "academic_year_id"
    terms ||--o{ timetable_slots : "term_id"
    streams ||--o{ timetable_slots : "stream_id"
    subjects ||--o{ timetable_slots : "subject_id"
    memberships ||--o{ timetable_slots : "teacher_membership_id"
    periods ||--o{ timetable_slots : "period_id"
    class_subjects ||--o{ topics : "class_subject_id"
    audit_log
    client_requests
    evening_reports
    holidays
    review_chains
    review_events
    school_settings
    schools
    student_measure_settings
```

## Domains

| Domain | Diagram | Tables |
|--------|---------|--------|
| Tenancy and identity | [er-tenancy-identity.md](er-tenancy-identity.md) | `delegations`, `memberships`, `platform_admins`, `profile_contacts`, `profiles`, `recovery_codes`, `role_assignments`, `school_settings`, `schools`, `support_grants` |
| Academic structure | [er-academic-structure.md](er-academic-structure.md) | `academic_years`, `class_subjects`, `duty_roster`, `holidays`, `levels`, `periods`, `streams`, `subjects`, `subtopics`, `terms`, `timetable_slots`, `topics` |
| Students and enrolment | [er-students-enrolment.md](er-students-enrolment.md) | `enrolments`, `guardians`, `student_flag_dismissals`, `student_guardians`, `student_measure_settings`, `student_status_events`, `students` |
| Attendance | [er-attendance.md](er-attendance.md) | `absentee_followups`, `attendance_marks`, `attendance_sessions`, `attendance_summaries`, `staff_attendance` |
| Lesson records and exercises | [er-teaching.md](er-teaching.md) | `exercises`, `lesson_records` |
| Missed-lesson follow-up and compensation | [er-followup-compensation.md](er-followup-compensation.md) | `followup_events`, `lesson_followups` |
| Documents | [er-documents.md](er-documents.md) | `document_versions`, `documents` |
| Communications | [er-communications.md](er-communications.md) | `announcements`, `device_tokens`, `duty_reports`, `notification_outbox`, `notifications` |
| Audit, review control and idempotency | [er-audit.md](er-audit.md) | `audit_log`, `client_requests`, `evening_reports`, `review_chains`, `review_events` |

## Reading the keys

- `||--o{` one parent, many children. `|o--o{` the child reference is optional. `||--o|` one to one.
- The label names the child column (without `school_id`).
- The two largest hubs are `streams` (roll, timetable, attendance, role scope) and `memberships` (every actor).
