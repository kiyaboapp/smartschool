# ER: Audit, review control and idempotency

Evidence and control: who reviewed what at which level and why, the append-only audit log, receipts for safe retries and the evening report.

Requirements and decisions: FR-AUD-001, FR-AUD-002, FR-RPT-001, NFR-PRI-006, BR-019, BR-029, BR-030, ADR-0003, ADR-0009, ADR-0015.

Tables of this domain carry their columns. Tables shown without columns belong to another domain (see [er-overview.md](er-overview.md)). Every school-owned table also has `school_id` with a foreign key to `schools`, and columns such as `entered_by_membership_id` reference `memberships`. Those two relations are left out of the drawing to keep it readable, they are listed in the [data dictionary](data-dictionary.md).

```mermaid
erDiagram
    audit_log {
        bigint id PK
        uuid school_id
        timestamptz at PK
        uuid actor_profile_id
        text actor_kind
        text event
        text entity_type
        uuid entity_id
        jsonb detail
        uuid request_id
    }
    client_requests {
        uuid school_id PK
        uuid request_id PK
        uuid profile_id
        text fn
        text request_hash
        jsonb response
        timestamptz created_at
    }
    evening_reports {
        uuid id PK
        uuid school_id
        date report_date
        timestamptz generated_at
        jsonb payload
    }
    review_chains {
        review_record_type record_type PK
        smallint level PK
        app_role role
        boolean is_override
        integer default_sla_hours
    }
    review_events {
        uuid id PK
        uuid school_id
        review_record_type record_type
        uuid record_id
        integer submission_no
        boolean is_revision
        review_decision decision
        uuid reviewer_membership_id FK
        uuid subject_membership_id FK
        smallint level
        review_basis basis
        text reason
        timestamptz at
    }
```

## Tables

| Table | Purpose |
|-------|---------|
| [`audit_log`](data-dictionary.md#audit_log) | Append-only, monthly partitions, identifiers only (ADR-0015). Written by one definer function in the same transaction as the action. |
| [`client_requests`](data-dictionary.md#client_requests) | Idempotency receipts, primary key (school_id, request_id), with a hash of the request and the stored response. Kept 30 days (ADR-0009). |
| [`evening_reports`](data-dictionary.md#evening_reports) | One generated evening report per school and date. Payload holds ids and counts only (FR-RPT-001). |
| [`review_chains`](data-dictionary.md#review_chains) | Reference data: the reviewer chain per record type, SLA hours per level and which level is the head override. |
| [`review_events`](data-dictionary.md#review_events) | Every approve or return with the level used and the basis (normal, delegation, timeout, exclusion, vacant, override). Reasons live here as business history, not in audit_log. |

## Design notes

- `review_chains` is reference data: the levels, roles, SLA in school hours and the override flag per record type. It has no `school_id`. School specific SLAs go in `school_settings.sla_hours_override`. School hours are counted by `private.school_deadline` on school days between `day_start` and `day_end`, so a Friday submission does not reach the next level on Saturday.
- `review_events` is polymorphic (`record_type`, `record_id`) and therefore has no foreign key to the record. `school_id` still carries the tenant, and every review function writes the row in the same transaction as the status change.
- `audit_log` is append-only and partitioned by month. `detail` is a jsonb object whose keys must be in an allow-list (`private.audit_detail_ok`), `event` must be in a fixed list (`private.audit_event_ok`). Triggers reject update and delete for every role including the owner. Users have no privilege on the table or its partitions except SELECT on the parent through policy.
- `client_requests` stores the receipt of a workflow call: same request id and same hash returns the stored response, same id with other content fails (ADR-0009). Users have no access.
- `evening_reports` holds ids and counts only. Names are added when the report is shown.
- Retention: partitions older than `audit_retention_years` are dropped by the retention job. Receipts older than 30 days are deleted.

Back to the [data section](README.md).
