# ER: Communications

Announcements, the duty report, notifications and the delivery queue.

Requirements and decisions: FR-ANN-001, FR-ANN-002, FR-NTF-001 to FR-NTF-003, NFR-COS-002, ADR-0013.

Tables of this domain carry their columns. Tables shown without columns belong to another domain (see [er-overview.md](er-overview.md)). Every school-owned table also has `school_id` with a foreign key to `schools`, and columns such as `entered_by_membership_id` reference `memberships`. Those two relations are left out of the drawing to keep it readable, they are listed in the [data dictionary](data-dictionary.md).

```mermaid
erDiagram
    announcements {
        uuid id PK
        uuid school_id
        uuid author_membership_id FK
        text title
        text body
        announcement_audience audience
        app_role audience_role
        uuid audience_level_id FK
        boolean pinned
        timestamptz expires_at
        timestamptz created_at
    }
    device_tokens {
        uuid id PK
        uuid profile_id FK
        text platform
        text token
        timestamptz created_at
        timestamptz last_seen_at
    }
    duty_reports {
        uuid id PK
        uuid school_id
        date duty_date
        uuid author_membership_id FK
        text_array categories
        text body
        timestamptz created_at
    }
    notification_outbox {
        uuid id PK
        uuid school_id
        uuid notification_id FK
        notification_channel channel
        outbox_status status
        smallint attempts
        timestamptz send_after
        timestamptz sent_at
        timestamptz created_at
    }
    notifications {
        uuid id PK
        uuid school_id
        uuid recipient_membership_id FK
        text kind
        text entity_type
        uuid entity_id
        timestamptz created_at
        timestamptz read_at
    }
    memberships ||--o{ announcements : "author_membership_id"
    levels |o--o{ announcements : "audience_level_id"
    profiles ||--o{ device_tokens : "profile_id"
    memberships ||--o{ duty_reports : "author_membership_id"
    notifications ||--o{ notification_outbox : "notification_id"
    memberships ||--o{ notifications : "recipient_membership_id"
```

## Tables

| Table | Purpose |
|-------|---------|
| [`announcements`](data-dictionary.md#announcements) | Announcements to all staff, a role, or the class teachers of a level (FR-ANN-001). |
| [`device_tokens`](data-dictionary.md#device_tokens) | Push tokens of a person device. Person-scoped, removed on sign-out or after 60 days idle. |
| [`duty_reports`](data-dictionary.md#duty_reports) | Daily conduct report of the teacher on duty: categories plus short text, no medical detail (FR-ANN-002). |
| [`notification_outbox`](data-dictionary.md#notification_outbox) | Queue of push and SMS deliveries for the notification worker. No user access. |
| [`notifications`](data-dictionary.md#notifications) | In-app notification: a code, an entity type and an id. Never carries names or free text. |

## Design notes

- Announcements are written by `school_admin`, `head_teacher`, `deputy_head` and the teacher on duty (policy uses the roster). Audience is all staff, one role, or the class teachers of a level (check constraint keeps the columns consistent).
- `duty_reports` allows one report per duty day and author and only on the duty day. Categories are a fixed list and there is no medical field (FR-ANN-002).
- `notifications` carries a code, an entity type and an id. The client builds the text, so no name or free text travels through push or SMS (NFR-PRI-006).
- `notification_outbox` has no policy and no grant. The worker uses the service role. Quiet hours are applied by the worker from `school_settings`.
- `device_tokens` is person-scoped (no `school_id`).

Back to the [data section](README.md).
