# Monitoring, alerts and incident response

Requirements: NFR-OPS-001 (errors and slow queries reported without personal data), NFR-AVA-001 (availability measured), NFR-PRI-007 (breach response rehearsed yearly), NFR-SEC-006. Logging rules: [audit-and-logging.md](../03-architecture/audit-and-logging.md) section 4. Breach policy: [breach-notification-policy.md](breach-notification-policy.md). Breach flow in the architecture: [privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md) section 8.

## 1. What is watched

| Signal | Source | Threshold (proposal) | Action | Privacy rule |
|--------|--------|----------------------|--------|--------------|
| Availability of sign-in page and one authenticated health function | External probe, every minute 06:00 to 18:00 East Africa Time on school days | Two failures in a row | Page the on-call person | Probe uses a synthetic account in a synthetic school |
| Application errors | Error monitor in the browser and server functions | New error type, or more than 20 per hour | Ticket. Page if it blocks sign-in or submit | Scrubbed payload, hashed user ID, no names, no free text. Marker test (AT-118) |
| Slow queries and connection pool use | Database statistics, provider dashboard | A query above 2 s at p95, pool use above 80 percent | Ticket, index review | No parameter values in logs |
| Failed and rate-limited sign-ins | Identity provider logs | More than 50 per hour for one school, or a burst from one address | Review, consider lock | Logs keep identifiers, not passwords |
| Review queue health | Database view per school | Items waiting longer than the level 3 window with no eligible reviewer (vacancy) | Alert the school's `school_admin` (in-app) and the operator if unresolved for 1 school day | Counts and IDs only |
| Schools with no submitted attendance by the cut-off | Database | More than 50 percent of streams missing | Informational to the operator (possible outage or holiday setting error) | Counts |
| Scheduled jobs: evening report tick, archive job, retention sweep, notification outbox | Job log table | A job missed twice, outbox items older than 1 hour | Alert | Counts only (T16.8) |
| Default audit partition not empty | Database check | Any row | Ticket, a partition is missing (see [retention-and-archive.md](../04-data/retention-and-archive.md)) | |
| Storage, disk, egress, active users, file storage | Provider usage page | 70 percent of included quotas | Review ([cost-model.md](cost-model.md)) | |
| Backup and dump jobs | Job result, backup list | See [backup-and-restore.md](backup-and-restore.md) section 3 | Alert | |
| SMS spend (R2) | Gateway and app counters | 80 percent of a school's cap, any school above 100 percent | Alert | Counts |
| Dependency and secret scan results | CI | New high finding | Fix within 14 days (NFR-SEC-008) | |
| Certificate and domain expiry | Probe | 30 days before | Renew | |
| Support access grants and overrides | Audit log | Any grant, any override | Weekly review by the product owner | Identifiers only |

Alert channel: a messaging group and a phone call for severity 1. Tool choices (monitor, probe, pager) are **not decided** and no vendor was verified. Pick free tiers first and check that each passes the no-personal-data test.

## 2. Severity

| Severity | Definition | Examples | Response | Update to schools |
|----------|------------|----------|----------|-------------------|
| 1 Critical | Data of one school visible to another, data loss or corruption, a privileged key exposed, sign-in down for all schools in school hours, a breach of personal data | Policy bug shows B rows to A, service key in a public repository | Start at once, any time of day the person is reachable. Incident lead named | As soon as confirmed, then every 2 hours |
| 2 High | A main function down for a whole school, wrong approvals possible, backups failing, notification storm | Attendance cannot be submitted, reviewers cannot approve | Within 1 hour in support hours | Every 4 hours |
| 3 Medium | A function degraded, workaround exists, one school affected | Reports slow, push not delivered | Same school day | Once |
| 4 Low | Cosmetic, single user | Label wrong | Next release | None |

A privacy or security event is severity 1 until shown otherwise.

## 3. Incident steps

```mermaid
flowchart TD
    A["Detect: alert, user report, provider notice, scan"] --> B["Triage within 1 hour in support hours: severity and is personal data involved?"]
    B -->|"no personal data"| C["Fix, record in the incident log, review cause"]
    B -->|"personal data possible"| D["Contain: revoke keys and sessions, disable accounts, stop exports, set read-only if needed"]
    D --> E["Preserve evidence: logs, audit rows, timestamps, no edits"]
    E --> F["Assess: which schools, which data classes, how many people, children involved, how long"]
    F --> G["Tell the product owner and the lawyer now"]
    G --> H["Within 24 h of awareness: notify affected schools (controllers)"]
    H --> I{"Within 48 h, with the lawyer: notice to the Commission and to individuals required?"}
    I -->|"yes"| J["Within 72 h (internal standard) or the legal limit if shorter: send notices"]
    I -->|"no"| K["Record the reasoning"]
    J --> L["Fix root cause, test, restore service"]
    K --> L
    L --> M["Review within 5 school days: cause, timeline, actions, risk register update"]
```

| Step | Owner | Notes |
|------|-------|-------|
| Incident lead | Lead developer by default. Product owner if the developer is the cause or unreachable | Named in the log at the start |
| Incident log | Lead developer | Time, facts, decisions, who was told. Facts only, no blame, no personal data |
| Containment choices | Lead developer, with a second person when possible | Document each action. A second person watches any production SQL |
| Communication | Product owner | Plain message in the school's language: what happened, what data, what we did, what the school should do, who to call |
| Legal | Lawyer | Notices to the PDPC and individuals |
| Review | Product owner | Produces actions with owners. Adds or updates risks |

## 4. Personal data breach: notification

The full policy, templates, severity levels and evidence log are in [breach-notification-policy.md](breach-notification-policy.md) ([ADR-0020](../decisions/0020-breach-notification-policy.md)). This section keeps the summary.

**Legal position: not verified.** The Tanzanian deadline and form of notice to the Commission and to individuals could not be read from the Act or from a reliable summary, again on 2027-01-01 (research record in [breach-notification-policy.md](breach-notification-policy.md) section 2). **Ask the lawyer before the pilot** (L-12) and write the answer there and here.

| Item | Value |
|------|-------|
| Legal deadline to notify the Commission | **Unknown. Verify with a lawyer.** Fill in: ______ |
| Legal deadline to notify data subjects | **Unknown. Verify with a lawyer.** Fill in: ______ |
| Content the notice must have | **Unknown. Verify with a lawyer** |
| Who must notify: controller (school), processor (operator) or both | **Unknown. Verify with a lawyer.** The design assumes the operator informs the school without delay and the school, as controller, decides with the operator's help (AS-11, [ADR-0021](../decisions/0021-operator-and-processor-roles.md)) |
| **Internal standard until the lawyer answers** | Tell the affected school within **24 hours** of awareness. Decide with the lawyer on notice within 48 hours. Send the PDPC notice, if required, within **72 hours** of awareness. **This is an internal policy, not a legal requirement** |

What the operator gathers for any notice, whatever the legal text says:

1. Nature of the breach (for example unauthorised read, loss, exposure by mistake).
2. Date and time found, and the best estimate of when it began.
3. Schools, data classes (P1 to P6 in the [data inventory](../03-architecture/privacy-and-data-protection.md)), number of people, whether children are involved.
4. Likely consequences for the people.
5. Measures taken and planned.
6. A contact person.

A template notice to a school, in Kiswahili and English, is kept with the incident contacts list. The contacts list (operator, product owner, lawyer, PDPC contact, provider support, each school's sponsor) is reviewed each term.

## 5. Rehearsal

Once a year (NFR-PRI-007), and before the pilot, run a tabletop exercise on one scenario from the list below. Write the findings.

| Scenario |
|----------|
| A teacher reports seeing another school's students in a list |
| A service key is found in a public repository |
| The provider reports unauthorised access to a backup |
| A lost phone with a cached roll (R2) |
| A teacher shares an attendance export on a messaging group |

Rehearsal checks: can the incident lead reach everyone on the list within 1 hour, can keys be rotated within 1 hour, can a school be set read-only, is the notice template ready, does the lawyer answer within 24 hours.

## 6. Post-incident

| Output | Where |
|--------|-------|
| Incident record | Incident log (private repository or document store with access limited to the two named people) |
| Risk register update | [risk-register.md](../07-quality/risk-register.md) |
| Tests added so that the bug cannot return | [acceptance-test-catalogue.md](../07-quality/acceptance-test-catalogue.md), SQL suite |
| Documentation fixes | Threat model, checklist |
| Notice to schools | Done before closing |
