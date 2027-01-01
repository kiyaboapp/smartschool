# ADR-0014: Time zone and school-day handling

- **Status:** Accepted
- **Date:** 2027-01-01
- **Deciders:** Product owner, planning agent
- **Related:** FR-SCH-002, FR-ORG-001, FR-ORG-007, FR-ATT-011, FR-ATT-012, BR-011, BR-013, BR-021, OQ-008, OQ-011, OQ-018, [ADR-0009](0009-offline-sync.md), [state-machines.md section 6](../02-requirements/state-machines.md#6-what-the-user-sees-for-a-timetable-period-display-semantics)

## Context

The source uses a per-school time zone for "today". Many rules depend on a date or a time: school days, late entry, "period has ended", "promise overdue", evening report time, escalation timers and quiet hours. Phone clocks are sometimes wrong. The product is Tanzania only in R1 to R3 (ADR-0007).

Facts: Tanzania uses one zone, East Africa Time, UTC+03:00, with no daylight saving time. The IANA identifier is `Africa/Dar_es_Salaam` (an alias to `Africa/Nairobi` in the tz database). Source: [Wikipedia, Time in Tanzania](https://en.wikipedia.org/wiki/Time_in_Tanzania), retrieved 2027-01-01, confidence Medium (secondary source, consistent with general knowledge).

## Decision

1. **Instants** (`created_at`, `submitted_at`, `approved_at`, audit `at`) are stored as `timestamptz`, which PostgreSQL keeps in UTC. Never as a local time without zone.
2. **School days** are `date` values, interpreted in the **school's time zone**. `schools.timezone` holds an IANA name, default `Africa/Dar_es_Salaam`. A check constraint limits it to a known list (one value in R1 to R3).
3. **"Today" is computed on the server**: `school_today(school) = (now() at time zone schools.timezone)::date`. Every "today" in a policy, function or view uses this function, not the database session's time zone and never the client.
4. **Wall-clock times** such as period start and end, evening report time and quiet hours are `time` values in the school zone, combined with a date and the zone to produce instants when needed.
5. **"Period has ended"**, "overdue" and similar states are derived at query time from the current instant and the school zone, so they are always correct ([ADR-0004](0004-not-entered-semantics.md)).
6. **Client clock is advisory.** The app stores the server offset at each sync and shows a warning if the phone differs by more than 5 minutes. Forms use server-supplied lists of open days ([ADR-0009](0009-offline-sync.md)).
7. **Display.** Dates as day-month-year, 24-hour or AM/PM by user setting, week starts on Monday (NFR-USE-005). Formatting uses the browser's internationalisation API with the school zone, not manual offsets.
8. **No daylight saving logic is written.** The design uses a zone database (not a fixed "+3") so that a change of law is handled by a database update. Tests include a date before and after the year end and a term that crosses a year boundary.
9. **Scheduled jobs run in UTC** but compare against each school's local time (see the evening report tick in [notifications.md](../03-architecture/notifications.md)).
10. **Calendar.** Academic years and terms are data with start and end dates (FR-ORG-001), holidays are rows, and a school day is a date inside a term, not a holiday, whose weekday is in the school's `working_days` setting (default Monday to Friday, BR-011). A Saturday school sets the setting, no migration is needed (OQ-018). Review deadlines count school hours between `day_start` and `day_end` on those days (ADR-0003).

## Consequences

- One function defines "today", which makes tests with a fixed time easy (test helpers can set a clock value).
- Reports for a "day" mean a school day in the school zone, not a UTC day. An approval at 23:30 UTC on Monday is Tuesday 02:30 in Tanzania. Queries by day must use the zone. A wrong boundary would move late-night submissions to the wrong day, so it is tested.
- Offline users cannot move "today" by changing their phone clock.
- If a second country is added later, its zone and calendar rules come from the same columns.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| Store local time without zone | Ambiguous, breaks if the zone rules change, and breaks any future expansion |
| Hard-code UTC+3 | Works today. Fragile if the law changes and unnecessary, since zone data is available |
| Use the user's browser zone | A traveller or a wrong device setting would change school days |
| Use UTC days for reports | Moves the evening and the late night into the wrong school day |
| Trust the device clock for entry dates | Wrong clocks are common. Would allow backdating |
| Database session zone set to the school | Connection pooling shares sessions. Fragile |
