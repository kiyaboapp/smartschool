# ER: Tenancy and identity

Who the tenants are, who the people are, and which roles they hold. This is the base of authorization: `role_assignments` is the only source of permissions, read from the table at request time (ADR-0008).

Requirements and decisions: FR-SCH-001 to FR-SCH-006, FR-USR-001 to FR-USR-009, FR-AUT-005, FR-AUT-006, BR-001 to BR-003, BR-008, BR-031, BR-037 to BR-039, ADR-0002, ADR-0007.

Tables of this domain carry their columns. Tables shown without columns belong to another domain (see [er-overview.md](er-overview.md)). Columns such as `granted_by_membership_id` reference `memberships` and are left out of the drawing, they are listed in the [data dictionary](data-dictionary.md).

```mermaid
erDiagram
    delegations {
        uuid id PK
        uuid school_id
        uuid delegator_membership_id FK
        uuid delegate_membership_id FK
        uuid declared_by_membership_id FK
        review_record_type_array record_types
        date valid_from
        date valid_to
        timestamptz created_at
    }
    memberships {
        uuid id PK
        uuid school_id
        uuid profile_id FK
        text job_title
        membership_status status
        timestamptz created_at
        timestamptz deactivated_at
    }
    platform_admins {
        uuid profile_id PK,FK
        timestamptz created_at
    }
    profile_contacts {
        uuid profile_id PK,FK
        text phone_e164
        text email
        timestamptz updated_at
    }
    profiles {
        uuid id PK,FK
        text full_name
        text locale
        boolean mfa_required
        boolean must_change_password
        timestamptz temp_expires_at
        timestamptz created_at
        timestamptz updated_at
    }
    recovery_codes {
        uuid id PK
        uuid profile_id FK
        text code_hash
        timestamptz created_at
        timestamptz used_at
    }
    role_assignments {
        uuid id PK
        uuid school_id
        uuid membership_id FK
        app_role role
        scope_kind scope_kind
        uuid stream_id FK
        uuid subject_id FK
        date valid_from
        date valid_to
        timestamptz created_at
    }
    school_settings {
        uuid school_id PK
        lesson_entry_mode lesson_entry_mode
        smallint backdate_days
        smallint reschedule_limit
        time quiet_hours_start
        time quiet_hours_end
        smallint live_window_years
        smallint audit_retention_years
        app_role_array mfa_roles
        smallint_array working_days
        time day_start
        time day_end
        jsonb sla_hours_override
        timestamptz updated_at
    }
    schools {
        uuid id PK
        text name
        text short_code
        character2 country
        text timezone
        text locale
        school_status status
        boolean legal_hold
        timestamptz created_at
        timestamptz updated_at
    }
    support_grants {
        uuid id PK
        uuid school_id
        uuid grantee_profile_id FK
        uuid granted_by_membership_id FK
        boolean read_only
        text_array scopes
        uuid confirmed_by_membership_id FK
        timestamptz confirmed_at
        timestamptz starts_at
        timestamptz expires_at
        timestamptz revoked_at
    }
    schools ||--o{ absentee_followups : "school_id"
    schools ||--o{ academic_years : "school_id"
    schools ||--o{ announcements : "school_id"
    memberships ||--o{ announcements : "author_membership_id"
    schools ||--o{ attendance_sessions : "school_id"
    schools ||--o{ audit_log : "school_id"
    schools ||--o{ class_subjects : "school_id"
    schools ||--o{ client_requests : "school_id"
    schools ||--o{ delegations : "school_id"
    memberships ||--o{ delegations : "delegator_membership_id"
    memberships |o--o{ delegations : "delegate_membership_id"
    profiles ||--o{ device_tokens : "profile_id"
    schools ||--o{ document_versions : "school_id"
    schools ||--o{ documents : "school_id"
    memberships ||--o{ documents : "owner_membership_id"
    schools ||--o{ duty_reports : "school_id"
    memberships ||--o{ duty_reports : "author_membership_id"
    schools ||--o{ duty_roster : "school_id"
    memberships ||--o{ duty_roster : "membership_id"
    schools ||--o{ enrolments : "school_id"
    schools ||--o{ evening_reports : "school_id"
    schools ||--o{ exercises : "school_id"
    schools ||--o{ followup_events : "school_id"
    schools ||--o{ holidays : "school_id"
    schools ||--o{ lesson_followups : "school_id"
    schools ||--o{ lesson_records : "school_id"
    memberships ||--o{ lesson_records : "teacher_membership_id"
    schools ||--o{ levels : "school_id"
    schools ||--o{ memberships : "school_id"
    profiles ||--o{ memberships : "profile_id"
    schools ||--o{ notification_outbox : "school_id"
    schools ||--o{ notifications : "school_id"
    memberships ||--o{ notifications : "recipient_membership_id"
    schools ||--o{ periods : "school_id"
    profiles ||--o| platform_admins : "profile_id"
    profiles ||--o| profile_contacts : "profile_id"
    profiles ||--o{ recovery_codes : "profile_id"
    schools ||--o{ review_events : "school_id"
    schools ||--o{ role_assignments : "school_id"
    memberships ||--o{ role_assignments : "membership_id"
    streams |o--o{ role_assignments : "stream_id"
    subjects |o--o{ role_assignments : "subject_id"
    schools ||--o| school_settings : "school_id"
    schools ||--o{ staff_attendance : "school_id"
    memberships ||--o{ staff_attendance : "membership_id"
    schools ||--o{ streams : "school_id"
    schools ||--o{ students : "school_id"
    schools ||--o{ subjects : "school_id"
    schools ||--o{ subtopics : "school_id"
    schools ||--o{ support_grants : "school_id"
    profiles ||--o{ support_grants : "grantee_profile_id"
    schools ||--o{ terms : "school_id"
    schools ||--o{ timetable_slots : "school_id"
    memberships ||--o{ timetable_slots : "teacher_membership_id"
    schools ||--o{ topics : "school_id"
```

## Tables

| Table | Purpose |
|-------|---------|
| [`delegations`](data-dictionary.md#delegations) | A reviewer hands review powers for named record types to a delegate for up to 90 days, or is declared unavailable with no delegate (BR-031, ADR-0003). |
| [`memberships`](data-dictionary.md#memberships) | A person in one school. Deactivated, never deleted (BR-039). The job title is a label and grants nothing (BR-002). |
| [`platform_admins`](data-dictionary.md#platform_admins) | Persons who administer the platform. Not a school role, no school_id. They read school metadata only (FR-SCH-005). |
| [`profile_contacts`](data-dictionary.md#profile_contacts) | Phone and email of a person, split from profiles so that names can be shown to colleagues without contact data (BR-037). |
| [`profiles`](data-dictionary.md#profiles) | A person. One account, any number of schools (through memberships). Holds the name and the sign-in state flags. Contact data is in profile_contacts. |
| [`recovery_codes`](data-dictionary.md#recovery_codes) | Hashed single-use two-factor recovery codes (identity-and-auth.md section 6). No policy and no grant: only definer code reads it. |
| [`role_assignments`](data-dictionary.md#role_assignments) | The only source of permissions. A role with a scope (school, stream, subject in stream, date range) and validity dates (ADR-0002, BR-003). duty_teacher is never stored here, it comes from duty_roster. |
| [`school_settings`](data-dictionary.md#school_settings) | Behaviour switches of one school: lesson entry mode, back-date limit, reschedule limit, quiet hours, retention windows, roles that need two-factor, working days and opening hours, SLA overrides. |
| [`schools`](data-dictionary.md#schools) | One row per tenant. Country is fixed to TZ (ADR-0007), time zone and locale are stored so that "today" is judged per school (ADR-0014). |
| [`support_grants`](data-dictionary.md#support_grants) | Time-boxed, read-only access that a school gives to platform staff, at most 7 days, limited to named structure tables and approved counts, and void until head_teacher or deputy_head confirms it (FR-SCH-005). |

## Design notes

- A person is one row in `profiles` (same id as the identity service). A person works at a school through one row in `memberships`. Roles hang off the membership in `role_assignments`. A teacher at two schools has two memberships.
- `profile_contacts` is split from `profiles` so that the names of colleagues can be shown to every staff member without exposing phone and email. Only the person and the `school_admin` of a shared school read contacts.
- `platform_admins` is not a school role. It has no `school_id` and no policy that grants school content. Creating a school goes through the function `create_school`.
- `role_assignments` rejects `duty_teacher` (the roster is the only source), forces `class_teacher` to stream scope and `subject_teacher` to subject-in-stream scope, and has an exclusion constraint that rejects overlapping identical assignments (BR-003). Revoking means closing `valid_to`. Nobody deletes.
- Triggers keep three rules: the last active `school_admin` cannot be removed or suspended (BR-008), deactivating a membership closes all its assignments in the same transaction (FR-USR-009), and assigning a role in `school_settings.mfa_roles` sets `profiles.mfa_required`.
- Granting roles: the insert policy refuses a `school_admin` who grants a role to their own membership (another `school_admin` must do it, FR-USR-007). When anyone grants a reviewer role, a trigger writes the audit row and notifies `head_teacher`, `deputy_head` and the other `school_admin` holders, so the leadership hears about it.
- `profiles.id` equals the identity service user id (`auth.users.id`, one to one). That table belongs to the identity service and is not one of the tables of this schema, so the diagrams do not draw it.
- `delegations` can name no delegate. That records "declared unavailable", which opens the next review level (ADR-0003).
- `support_grants` are read-only by check constraint and last at most 7 days. Three locks apply: the grantee must be platform staff (trigger, and again at read time with a two-factor session), the grant names tables (`scopes`, only structure tables and `attendance_summaries`, never students, marks, staff or lesson tables), and it has no effect until `head_teacher` or `deputy_head` confirms it with `confirm_support_grant`. A valid grant is read by the SELECT tenant floor and by the per-table `support_read` policy. It never gives write access.
- Person-scoped tables without `school_id`: `profiles`, `profile_contacts`, `platform_admins`, `recovery_codes`. This extends the list in [authorization-and-tenancy.md](../03-architecture/authorization-and-tenancy.md) section 2.

Back to the [data section](README.md).
