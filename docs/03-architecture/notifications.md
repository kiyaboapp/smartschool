# Notifications

Decision record: [ADR-0013](../decisions/0013-notification-channels.md). Requirements: FR-NTF-001 to FR-NTF-003, FR-RPT-001, FR-FUP-007, NFR-COS-002, OQ-008, OQ-013.

## 1. Principles

1. **The in-app list is the record.** Push and SMS are nudges that point to it. A user who never gets a push can still find everything in the app (FR-NTF-001).
2. **No personal data in the nudge.** Push and SMS text never contains student names, reasons or figures. Example: "Attendance for Form II A was returned. Open SmartSchool." Children's data should not sit in a lock screen or in a third party's logs (see [privacy-and-data-protection.md](privacy-and-data-protection.md)).
3. **Fewer, smarter messages.** Phones of busy teachers are silenced by noise. Events to the same person within a short window are combined into one.
4. **Cost is capped.** SMS is paid per message by the school and off by default (FR-NTF-003, NFR-COS-002).
5. **Quiet hours.** No push or SMS at night or on non-school days, except one daily summary if the user chose it.

## 2. Channels

| Channel | Release | Delivery | Cost | Notes |
|---------|---------|----------|------|-------|
| In-app list and badge | R1 | Read on app open and on pull to refresh | None | Source of truth |
| Email | R1 (account and reset only) | Email sender | Provider cost | Not used for workflow events in R1 |
| Push on Android | R2 | Firebase Cloud Messaging (FCM) to the Android shell. Web push to the installed web app where the browser supports it | Free at the volume expected. The provider's terms and limits must be checked at build time (not verified in this session, confidence Medium from general knowledge) | Device tokens are personal data (see section 8) |
| SMS | R2, optional | SMS gateway (OQ-013) | Per message, school pays, monthly cap | Only for critical events. Off by default |

Why push is in R2 and not R1: an installed Android shell gives push that survives the browser being closed, and it matches the release plan ([ADR-0005](../decisions/0005-tech-stack.md)). R1 is a web app and the list plus a visible badge is enough for a pilot at one school with the office nearby.

## 3. Events

| Event | Recipients | In-app | Push | SMS | Source requirement |
|-------|-----------|--------|------|-----|--------------------|
| Item submitted, waiting for your review | Reviewer at the eligible level | Yes | Yes | No | FR-NTF-001 |
| Item became eligible for you after timeout or delegation | Next-level reviewer | Yes | Yes | No | ADR-0003 |
| Item returned with reason | Author (and teacher concerned if different) | Yes | Yes | Optional (critical) | FR-NTF-001 |
| Item approved | Author | Yes | No (badge only) | No | Noise control |
| Revision submitted or decided | Reviewer, author | Yes | Yes | No | FR-ATT-010 |
| Evening report is ready | `deputy_head`, `chief_academic`, `assistant_academic`, the teachers concerned (own items only) | Yes | Yes | No | FR-RPT-001 |
| Promised make-up date overdue | `assistant_academic`, `chief_academic`, `deputy_head`, the teacher | Yes, red | Yes | Optional (critical) | FR-FUP-007 |
| Stream has not submitted by the cut-off | `senior_discipline`, `assistant_discipline` | Yes | Yes | No | FR-ATT-008 |
| Announcement | Audience chosen by the sender | Yes | Optional flag "urgent" | No | FR-ANN-001 |
| Account, password and second-factor events | The person | Yes | Yes | Optional | NFR-SEC |
| No reviewer exists for a level (vacancy alert) | `school_admin` | Yes | Yes | No | Roles section 6 |

"Critical" means returned items and overdue promises only, and only when the recipient has no active push token and the school enabled SMS.

## 4. Data model (working names)

| Table | Purpose |
|-------|---------|
| `notifications` | One row per person and event: `school_id`, `recipient_membership_id`, `kind`, `entity_type`, `entity_id`, `created_at`, `read_at`, `dedupe_key`. No names or figures in columns. The app loads the entity to show details, which applies RLS again |
| `notification_outbox` | One row per outgoing push or SMS attempt: `channel`, `notification_id`, `scheduled_for`, `status` (queued, sent, failed, suppressed), `attempts`, `provider_message_id`, `cost_units` |
| `device_tokens` | FCM token per signed-in device: `membership_id`, `token`, `platform`, `last_seen_at`. Deleted at sign-out and after 60 days idle |
| `notification_prefs` | Per person: quiet hours override within limits, channels on or off, daily summary on or off |
| `sms_usage` | Per school and month: count and cost units, used for the cap |

Creating the notification is part of the **same transaction** as the state change (for example `review_attendance`), so no event is lost and none is sent for a rolled-back change. The outbox rows are created by a database trigger on `notifications`, subject to preferences and quiet hours.

## 5. Delivery pipeline

```mermaid
flowchart LR
    EV["State change in a workflow function"] --> N["Insert notification (same transaction)"]
    N --> D{"Dedupe key exists in the last 10 minutes?"}
    D -->|"yes"| M["Merge: increase counter, keep one row"]
    D -->|"no"| O["Create outbox rows per channel allowed by preferences"]
    M --> O
    O --> Q{"Inside quiet hours or non-school day?"}
    Q -->|"yes"| H["Hold until quiet hours end"]
    Q -->|"no"| S["Scheduled sender picks queued rows"]
    H --> S
    S --> P["Edge function: push to FCM"]
    S --> SM["Edge function: SMS if enabled and under the cap"]
    P --> R{"Provider result"}
    SM --> R
    R -->|"ok"| OK["Mark sent"]
    R -->|"invalid token"| T["Delete device token"]
    R -->|"temporary error"| RT["Retry with back-off, max 5"]
```

- The sender function runs every minute during school hours and every 10 minutes otherwise. It locks rows with `for update skip locked` so two runs do not send twice.
- The provider message id is stored so that a repeated run can skip rows already sent.
- A failed push does not fall back to SMS automatically. SMS is only for "critical" events without an active token, and only under the cap.

## 6. Quiet hours and calendar

| Setting | Default | Who changes | Notes |
|---------|---------|-------------|-------|
| School quiet hours | 19:00 to 06:00 local (school time zone) | `school_admin` | Applies to push and SMS |
| School days | From the school calendar (terms minus holidays, weekdays unless Saturday classes are enabled, OQ-018) | `school_admin` | Non-school days: only account and security events are sent |
| Per-user override | Can make hours **quieter**, cannot disable security events | User | |
| Urgent announcement | Bypasses quiet hours only for `head_teacher` and `deputy_head` senders, and is flagged in audit | Senders | Guards against misuse |

All hours use the school time zone ([ADR-0014](../decisions/0014-time-zone-handling.md)).

## 7. Evening report scheduling

The evening report (FR-RPT-001) lists, per teacher, periods that are Not entered, Draft, Returned, long-Pending, Not taught (open) and Overdue, as defined in [state-machines.md section 6](../02-requirements/state-machines.md#6-what-the-user-sees-for-a-timetable-period-display-semantics).

**Time:** default 16:30 school time, configurable per school (OQ-008). **Schools have different time zones only in theory** (Tanzania has one zone), but the mechanism reads the school's zone anyway.

**Mechanism:**

```mermaid
sequenceDiagram
    autonumber
    participant CR as Scheduler (every 5 minutes)
    participant DB as PostgreSQL job function
    participant SCH as School rows
    participant OUT as Notifications
    CR->>DB: run evening_report_tick
    DB->>SCH: Select schools where local time is at or past report time, school day, no report for today
    loop each selected school
        DB->>DB: Compute report for school today, store snapshot in evening_reports with cut-off time
        DB->>OUT: Insert notifications for recipients
    end
    Note over DB: Unique key (school, date) makes a repeated tick do nothing
```

Design points:
- **Idempotent:** `evening_reports` has a unique key `(school_id, report_date)`. The tick inserts with `on conflict do nothing` and only notifies when the insert happened. A crash and restart does not send twice.
- **Catch-up:** if the scheduler was down at 16:30, the next tick sends it (report time "at or past" and not yet sent). A second cut-off at 23:59 stops late catch-up for the day, and the report is then marked "late" and kept.
- **Snapshot:** the report is stored as data with its cut-off time, so what the deputy head read at 16:31 can be shown again later even if records change at 17:00 (FR-RPT-008).
- **Skip rules:** holidays and non-school days are skipped. A school whose term has not started or has ended is skipped.
- **Empty report:** if nothing is outstanding, recipients still see "All periods recorded" in the app (no push), so silence never means failure.
- **Per-teacher lists:** each teacher receives only their own items in their notification. Leadership sees the whole school.
- **Not a promise of time:** if the scheduler runs late, the report time printed on the report is the cut-off time, not the send time.

The scheduler is the database's own job scheduler (`pg_cron` extension on the chosen platform, availability to be confirmed in the R1 spike). The fallback is a timed function call from the platform's scheduler or an external cron hitting a protected function. Because the tick is idempotent, either works.

## 8. Privacy and third parties

| Item | Rule |
|------|------|
| Push payload | Generic text and an internal notification id only. No names, no figures, no reasons |
| Device token | Personal data (identifies a device of a staff member). Stored in `device_tokens`, deleted at sign-out and after 60 days idle, and when a token is reported invalid |
| FCM as a processor | Google sees the token, the generic text and delivery time. This is a sub-processor and possibly a cross-border transfer. Listed in the processor register in [privacy-and-data-protection.md](privacy-and-data-protection.md). Lawyer to confirm (OQ-002) |
| SMS gateway | Sees phone numbers and generic text. Same treatment |
| Unsubscribe | Security events cannot be turned off. Other events can be set by the user |
| Logging | Outbox rows hold ids and provider ids, never the message body |

## 9. Cost controls (NFR-COS-002)

- A per-school monthly SMS cap (count), default 0 (off). At 80 percent, `school_admin` is notified. At 100 percent SMS stops and in-app continues.
- The cap check happens in the same transaction that creates the outbox row, so concurrent events cannot overshoot by more than the batch size.
- Unit prices are not stored in the documents. They are configuration read from the SMS provider's price list when the model is built (OQ-013, OQ-014).

## 10. Test plan (summary)

| Test | Expectation |
|------|-------------|
| Rolled-back approval | No notification |
| Ten returns in a minute for one teacher | One merged push |
| Return at 21:00 | Held until 06:00 (or next school day for push) |
| Evening tick run twice | One report, one set of notifications |
| Scheduler down 30 minutes | Next tick sends once |
| SMS cap reached | No SMS, in-app still created |
| Invalid token | Token removed |
| Push text inspected | No names or figures |
