# ADR-0013: Notification channels and scheduling

- **Status:** Accepted. Push and SMS are R2. Details on SMS depend on OQ-013.
- **Date:** 2027-01-01
- **Deciders:** Product owner, planning agent
- **Related:** [notifications.md](../03-architecture/notifications.md), FR-NTF-001 to FR-NTF-003, FR-RPT-001, FR-FUP-007, NFR-COS-002, OQ-008, OQ-013, [ADR-0005](0005-tech-stack.md), [ADR-0014](0014-time-zone-handling.md)

## Context

The source asks for push notifications for items pending, items returned and the evening report, through Firebase Cloud Messaging. It leaves the evening report time open. Teachers' phones may be low-end and data may be off. SMS is the only channel that reaches a phone with no data, but it costs money per message, needs a provider and sender rules for Tanzania (not verified), and puts a phone number and text in a third party's hands. Notifications about children's attendance must not leak names to a lock screen or to a provider.

## Decision

1. **The in-app list is the record and the first channel (R1).** Push and SMS only point to it.
2. **Push via FCM in R2** to the Android shell, and web push where supported. Payloads contain generic text and a notification id. No names, figures or reasons.
3. **SMS is optional and off by default (R2).** Only "critical" events (returned item, overdue promise) and only to a person with no active push token. Capped per school and month, paid by the school. The provider and sender ID come from OQ-013 after TCRA rules are read.
4. **The database creates notifications in the same transaction as the state change**, through an outbox. A scheduled sender function delivers, with merging of repeated events within 10 minutes, retries with back-off and token cleanup.
5. **Quiet hours** default 19:00 to 06:00 school time, and non-school days. Only account and security events are sent outside school days. Urgent announcements from head or deputy bypass quiet hours and are audited.
6. **Evening report** at 16:30 school time by default (OQ-008 default), configurable. A scheduler tick every 5 minutes checks each school against its own time zone and a unique key (school, date), so the report runs once and catches up after downtime. The report is stored as a snapshot with its cut-off time.
7. **No email for workflow events** in R1 to R2. Email is for account and reset messages only.
8. **Cost control**: per-school SMS cap, counter checked in the same transaction as outbox creation, warning at 80 percent.

## Consequences

- Teachers who never allow push still see everything in the app.
- The scheduler extension or an external trigger is a dependency for the evening report. It must be confirmed on the chosen platform plan (R1 spike) and monitored, because a silent failure of the report is a visible failure to leadership. The tick is idempotent, so any working scheduler is enough.
- Generic messages are less informative. A teacher must open the app to see which item. This is a privacy choice.
- Several providers (Google, an SMS gateway) become sub-processors, with transfer questions ([privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md)).
- The outbox and preferences tables add code and tests.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| **Push only, no SMS** | Leaves people on basic phones unreachable. Kept as the default behaviour until SMS is enabled |
| **SMS for everything** | Cost, noise, and personal data to a gateway |
| **WhatsApp messages** | The business API needs approval and per-conversation fees, and puts child-related messages in a chat app. The identity provider supports WhatsApp only through certain SMS providers. Out of scope |
| **Email for workflow** | Many teachers do not read email. Lists of pending items are better in the app |
| **Realtime subscriptions as the notification channel** | Works only while the app is open. Has connection and message quotas on the platform plans (pricing page, retrieved 2027-01-01) |
| **Send from the browser or app on event** | Unreliable and lets a client trigger messages to others. The database decides |
| **Fixed 16:30 hard-coded** | Schools differ. The source left it open |
| **Queue broker (RabbitMQ, SQS)** | Another service. A table and a scheduled function are enough for this volume |
