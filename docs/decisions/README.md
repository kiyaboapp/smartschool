# Architecture decision records

Each record states the context, the decision, its consequences and the alternatives that were considered. The template is [0000-template.md](0000-template.md). Records are short and are not edited after acceptance, except to fix mistakes or to add a "Superseded by" line. A changed decision gets a new number.

## Index

| ADR | Title | Status | Topics |
|-----|-------|--------|--------|
| [0001](0001-docs-only-first.md) | Documentation first, no application code yet | Accepted | Process |
| [0002](0002-canonical-role-model.md) | Canonical role model | Accepted | Multi-role per account, memberships, role assignments with scope |
| [0003](0003-fallback-approver-design.md) | Fallback approver design | Accepted | Approval chains without deadlock |
| [0004](0004-not-entered-semantics.md) | "Not entered" is not "Not taught" | Accepted | Derived display status |
| [0005](0005-tech-stack.md) | Technology stack | Accepted | Supabase versus alternatives, Capacitor versus PWA versus native, Cloudflare Pages, exit plan |
| [0006](0006-hosting-and-data-residency.md) | Hosting location and data residency | Proposed (lawyer gate) | No Supabase region in Africa, PDPC cross-border permit, self-hosting fallback |
| [0007](0007-tenant-isolation.md) | Tenant isolation and multi-country stance | Accepted | Shared database with RLS, composite keys, Tanzania only |
| [0008](0008-identity-and-two-factor.md) | Identity, password reset and two-factor | Accepted | Phone or email, admin-issued reset, TOTP, recovery |
| [0009](0009-offline-sync.md) | Offline drafts, idempotent submit and conflict rules | Accepted for R2 | Offline store choice, idempotency keys, conflict table |
| [0010](0010-student-and-enrolment-model.md) | Student and enrolment model, derived attendance totals | Accepted | Students, enrolment history, per-student marks |
| [0011](0011-retention-and-archive.md) | Retention and archive | Accepted (provisional periods) | Tiers, archive job, pseudonymisation |
| [0012](0012-reports-and-pdf.md) | Reports and PDF generation | Accepted | Database computed figures, print, client PDF, server merge |
| [0013](0013-notification-channels.md) | Notification channels and scheduling | Accepted | In-app, push, optional SMS, quiet hours, evening report |
| [0014](0014-time-zone-handling.md) | Time zone and school-day handling | Accepted | Africa/Dar_es_Salaam, EAT UTC+3, no DST, server "today" |
| [0015](0015-soft-delete-and-audit.md) | Soft delete, record versions and the audit log | Accepted | Versions, append-only audit, identifiers only |
| [0016](0016-review-authority-and-matrix-rules.md) | Review authority follows the approval chains | Accepted | Matrix exceptions, chief as author, head override, 7 day support grant |
| [0017](0017-smartschool-never-holds-money.md) | SmartSchool never holds or moves money | Accepted (applies if fees are built) | Fee ledger, licensed partner, no settlement |

## Topic to record

| Question | Read |
|----------|------|
| Why Supabase and what if we must leave? | ADR-0005 |
| Can real student data be hosted outside Tanzania? | ADR-0006 |
| Why a PWA first and an Android shell later? | ADR-0005 |
| Why not a replication engine for offline? | ADR-0009 |
| How do roles work when one person has several duties? | ADR-0002, ADR-0007 |
| Why are attendance totals derived? | ADR-0010 |
| What does "archive" mean? | ADR-0011 |
| Which time is "today"? | ADR-0014 |
| Who can delete what? | ADR-0015, ADR-0011 |
| Why does the matrix list the chief and the head as they do? | ADR-0016 |
| Will the product handle school fees or money? | ADR-0017 |

## Status meanings

| Status | Meaning |
|--------|---------|
| Proposed | Recommended, but a named condition is open (for example a lawyer's note). Do not build on it with real data |
| Accepted | Decided. Implementation may rely on it |
| Superseded | Replaced by a later record, named in the header |
| Rejected | Considered and declined. Kept for the record |

## Open conditions across records

| Condition | Record | Question |
|-----------|--------|----------|
| Lawyer's note on cross-border transfer and pilot position | ADR-0006 | OQ-002, OQ-004 |
| Retention periods | ADR-0011 | OQ-006 |
| SMS provider, cost and second-factor SMS | ADR-0008, ADR-0013 | OQ-013, OQ-023 |
| Leaders without smartphones | ADR-0008 | OQ-024 |
| Device and network measurements at the pilot school | ADR-0006, ADR-0009, ADR-0012 | OQ-010 |
