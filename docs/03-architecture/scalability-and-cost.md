# Scalability and cost

Requirements: NFR-SCL-001, NFR-SCL-002, NFR-PER-001 to NFR-PER-005, NFR-AVA-001 to NFR-AVA-005, NFR-COS-001, NFR-COS-002. The full per-school cost model is in [cost-model.md](../08-operations/cost-model.md). The staged hosting plan (free pilot, paid plan before real data, own server later), free-tier limits with sources and exit steps are in [hosting-and-costs.md](hosting-and-costs.md) and [ADR-0019](../decisions/0019-staged-hosting.md). This file gives the sizing logic and verified price inputs so that architecture choices are checked against cost.

## 1. Design target

From NFR-SCL-001: 50 schools, 1,500 students and 80 staff each, 250 school days. About 75,000 students and 4,000 staff in total at the target. (The requirement text says "roughly 100,000 students" as the outer bound with headroom. The arithmetic below uses 75,000 and shows the 100,000 case.)

## 2. Volumes

| Item | Per school per year | 50 schools per year | Assumption |
|------|---------------------|---------------------|------------|
| Attendance marks | 1,500 x 250 = 375,000 rows | 18.75 million | One mark per enrolled student per school day, stored in full (decision in [ADR-0010](../decisions/0010-student-and-enrolment-model.md)) |
| Attendance sessions | 40 streams x 250 = 10,000 | 500,000 | 40 streams per school assumed |
| Lesson records | 40 streams x 7 periods x 250 = 70,000 | 3.5 million | 7 periods a day, all timetabled periods recorded |
| Review events | about 90,000 | 4.5 million | One per attendance session, lesson record and document, plus returns |
| Audit rows | about 150,000 | 7.5 million | Approvals, returns, role and account events |
| Notifications | about 150,000 | 7.5 million | Two per review on average |
| Idempotency receipts | about 90,000 (30 day window: 8,000 live) | 4.5 million written, 0.4 million live | |
| Documents | 80 x 40 = 3,200 files, about 3.2 GB | 160 GB | 1 MB average |

**Row data size.** Roughly 100 bytes per attendance mark plus index overhead, 150 to 200 bytes effective. 375,000 x 200 B is about 75 MB. With sessions, lessons, reviews, audit and notifications (about 400,000 more rows at 250 B) the row data is about 100 MB per school per year, which agrees with NFR-SCL-001. With a three-year live window the steady state is 50 schools x 3 x 100 MB, about 15 GB, plus indexes.

**Alternative considered:** store only absentees (rows for non-present) and derive "present" from the roll. It cuts mark rows by 90 percent. Rejected for R1 to R3 because completeness ("every student has exactly one status", FR-ATT-002) is then a derived claim, not a stored fact, and late roll changes would silently change history. It remains an option if volume grows 10 times ([ADR-0010](../decisions/0010-student-and-enrolment-model.md)).

**Student register rows (ADR-0018).** Per school about 1,500 students, 1,500 enrolment rows per year, a few hundred status events per year and about 1,500 to 3,000 guardian links. That is under 10,000 rows and under 5 MB. It does not change the sizing above. Derived measures are computed views over the marks and add no storage.

## 3. Throughput

| Scenario | Load | Design response |
|----------|------|-----------------|
| Morning peak (NFR-SCL-002) | 80 class teachers in a school in 30 minutes, 20 schools at the same time: 1,600 submits in 30 minutes, about 1 per second on average, bursts of maybe 10 per second | Each submit is one function call and one transaction of about 60 rows. Trivial for Postgres. The constraint is connection count, not CPU |
| Connection limits | Provider plan limits per instance size. Smaller sizes have 60 (Micro) to 90 (Small) direct connections and 200 to 400 pooler connections (pricing page, retrieved 2027-01-01) | Use the gateway and the transaction-mode pooler, never long-lived direct connections from functions. Short transactions. Check pooler use in the load test |
| Report queries | Term attendance for 1,500 students in 5 s (NFR-PER-004) | Composite indexes, daily summary table updated on approval, report functions with timeouts |
| Evening report | Every 5 minutes a tick checks schools, 50 schools at 16:30, a few seconds each | Idempotent tick, run in the database |
| Refresh for offline cache | Each phone pulls the roll of its own streams, 60 students x 100 B | Negligible |

Approximate peak of 10 requests per second is well inside a Small or Medium instance. **Do not size by guess.** The R2 load test (`docs/07-quality`) decides.

## 4. Indexing and partition rules

| Table | Rule |
|-------|------|
| `attendance_marks` | Primary key `(school_id, session_id, revision_no, student_id)`. Secondary index `(school_id, student_id, day)` for per-student history (column `day` denormalised from the session by trigger for index reasons) |
| `attendance_sessions` | Unique `(school_id, stream_id, day)`. Index `(school_id, status, submitted_at)` for review queues |
| `lesson_records` | Unique `(school_id, slot_id, occurrence_date)`. Index `(school_id, teacher_id, occurrence_date)` |
| `audit_log` | Partition by month on `at`. Index `(school_id, at)` and `(school_id, entity_type, entity_id)` |
| `notifications` | Index `(recipient_membership_id, read_at, created_at)`. Purge read items older than 90 days |
| All policy columns | Index on `school_id` first in composite indexes, because every query starts with the tenant floor |

Partitioning of attendance marks is **not** needed below about 100 million rows. At 18.75 million rows per year and a 3 year live window (about 56 million) it stays unpartitioned. Revisit at 80 million.

## 5. Headroom and scaling steps

| Step | Trigger | Action |
|------|---------|--------|
| 0 | Stage 0 free pilot limits (500 MB database, pausing, no backups) | Move to the Pro plan before any real student record ([ADR-0019](../decisions/0019-staged-hosting.md)) |
| 1 | Latency high at peak | Increase compute size (Micro, Small, Medium, Large) |
| 2 | Reads heavy for reports | Add a read replica for report functions (paid add-on, provider page) |
| 3 | Marks table above 80 million rows | Partition by school group or by year. Or switch to absentees-only storage with a migration |
| 4 | Single project limits or school contracts demanding isolation | Dedicated project for a large customer (same schema, same migrations). Tenancy stays identical ([ADR-0007](../decisions/0007-tenant-isolation.md)) |
| 5 | Jurisdiction requires in-country hosting, or cost or latency (Stage 2) | Move to self-hosted Postgres in the approved data centre. Plan in [ADR-0005](../decisions/0005-tech-stack.md) exit section and [hosting-and-costs.md](hosting-and-costs.md) section 6 |

## 6. Verified price inputs

All prices from the provider pages below, **retrieved 2027-01-01 (sandbox clock, consistent with page timestamps seen in December 2026)**. Confidence High for what the page stated on that date. Prices change. The cost model must re-read them when it is written (NFR-COS-001). No exchange rate is given here because none was verified.

### Supabase ([pricing](https://supabase.com/pricing), [billing guide](https://supabase.com/docs/guides/platform/billing-on-supabase), [backups](https://supabase.com/docs/guides/platform/backups))

| Item | Free | Pro |
|------|------|-----|
| Projects | 2 free projects. Paused after 1 week of inactivity | Pro and Team never pause. One project's compute is included as a $10 monthly credit (covers a Micro instance). Additional projects pay their full compute |
| Database size | 500 MB per project | 8 GB disk included per project, then $0.125 per GB |
| Egress | 5 GB | 250 GB included, then $0.09 per GB |
| Storage | 1 GB, 50 MB max file | 100 GB included, then $0.021 per GB (page says $0.021 and $0.0213 in two places) |
| Monthly active users | 50,000 | 100,000 included, then $0.00325 per user |
| Automatic backups | None. The provider advises regular exports | Daily, last 7 days |
| Point-in-time recovery | Not available | Add-on, $100 per month per 7 days retention |
| Compute sizes (hourly billed, per month) | | Micro $10 (1 GB RAM), Small $15 (2 GB), Medium $60 (4 GB), Large $110 (8 GB, dedicated 2 vCPU), XL $210 |
| Phone (SMS) multi-factor add-on | Not available | $75 per month for the first project, $10 per further project |
| Leaked password protection, single session per user, session timeouts | Not included | Included |
| Log retention | 1 day | 7 days |
| Platform audit logs, SOC 2 report | Not included | Not included on Pro. Included on Team |
| Realtime | 200 peak connections, 2 million messages | 500 and 5 million |
| Edge Function invocations | 500,000 | 2 million included, then $2 per million |
| Custom domain | Not available | $10 per month per domain |
| Region | Chosen at creation and cannot be changed later ([regions](https://supabase.com/docs/guides/platform/regions)). Migration means a new project | |

The Pro plan's fixed monthly fee was not captured in the retrieved extract. **Read it from the pricing page when building the model.**

### Cloudflare Pages ([limits](https://developers.cloudflare.com/pages/platform/limits/))

| Item | Free plan |
|------|-----------|
| Builds | 500 per month, 1 at a time, 20 minute timeout |
| Files per site | 20,000, 25 MiB per file |
| Projects | 100 per account |
| Custom domains | 100 per project |
| Deployments | 30 day retention for non-recent ones, the 100 most recent and the current production one are always kept. Rollback only to retained deployments |

The app is one project with a few hundred files. The free plan is sufficient. Cloudflare Pages is the primary static host and Vercel free (Hobby) is only a non-commercial fallback, because its terms limit Hobby to personal or non-commercial use ([hosting-and-costs.md](hosting-and-costs.md) section 3.3). The documentation page notes that other Cloudflare products are suggested for large numbers of sites. See [ADR-0005](../decisions/0005-tech-stack.md) for the portability rule.

### Cloudflare R2 ([pricing](https://developers.cloudflare.com/r2/pricing/))

Free tier per month: 10 GB-month storage, 1 million Class A and 10 million Class B operations, no egress fee (retrieved 2027-01-01, High). Used for the operator's own scheduled dumps ([backup-and-restore.md](../08-operations/backup-and-restore.md)).

### Other (not verified in this session)

| Item | Status |
|------|--------|
| Firebase Cloud Messaging price and limits | Not re-read this session. General knowledge: no per-message charge (Medium). Read the current terms at build time |
| SMS gateway price and Tanzanian sender ID rules | Unknown. OQ-013 |
| Email sender | Free tier suffices for resets. Choose at build time |
| Error monitoring | Free tier probable. Must pass the no-personal-data test |
| Domain name | Registrar price not verified |

## 7. Monthly cost structure (not a price list)

| Layer | Fixed or per school | Driver |
|-------|---------------------|--------|
| Platform plan (Pro) | Fixed for all schools | One project serves all schools |
| Compute size | Fixed step, grows with peak load | Micro or Small for the pilot, Medium from about 20 schools (to be tested) |
| Disk and storage | Per school, small | Rows 100 MB per school per year, files 3.2 GB per school per year |
| Egress | Per school, small | Roll refresh and report JSON are small. File downloads dominate |
| PITR | Fixed, optional | Not needed for RPO of 24 hours (NFR-AVA-002) in R1 |
| Phone MFA add-on | Fixed, optional | Only if SMS second factor is chosen (OQ-023) |
| SMS | Per school, capped | Off by default |
| Domain, email, monitoring | Fixed, small | |

At 1 school (the pilot) the fixed part dominates, at 50 schools per-school variable cost is small, which means the price per school can fall as the number grows. The break-even price is calculated in `docs/08-operations/cost-model.md`.

## 8. Performance budget for clients

Unchanged from the requirements and listed here so that architecture choices can be checked:

| Budget | Value | Architecture consequence |
|--------|-------|--------------------------|
| First load of sign-in page over 400 kbit/s, 400 ms | 8 s or less (NFR-PER-001) | Code splitting. Sign-in route loads the identity library and nothing else. Static assets through a CDN |
| Sign-in route and initial JavaScript | Sign-in route 250 KB or less with 150 KB of JavaScript, main route 200 KB of JavaScript or less, compressed (NFR-PER-002) | No heavy UI kit. PDF, charts and the local store load on demand |
| Attendance form for 60 students | Open 2 s, submit 3 s (NFR-PER-003) | Roll from local cache or one small request. Submit is one function call |
| Device | 2 GB RAM, 360 px wide (NFR-PER-005) | Virtualised long lists only above 200 rows. No large in-memory report tables |

## 9. Availability

| Goal | Design |
|------|--------|
| 99.5 percent on school days 06:00 to 18:00 (NFR-AVA-001) | One provider region. No multi-region failover in R1 to R3. Probe from outside the provider. Maintenance outside school hours |
| RPO 24 hours, RTO 1 school day (NFR-AVA-002) | Daily provider backup (paid plan) plus a daily logical dump to private R2 storage the operator controls (NFR-AVA-007). The provider's backup does not include stored files, so the buckets are copied **daily** (incremental) to the operator's storage, which gives files the same 24 hour recovery point. A failed provider backup triggers an on-demand dump (up to 48 hours until then). Restore drill each term (NFR-AVA-003). Detail: [backup-and-restore.md](../08-operations/backup-and-restore.md) |
| Provider failure | Exit plan in [ADR-0005](../decisions/0005-tech-stack.md) and a paper fallback in the runbook. The attendance paper register remains in the pilot (OQ-016) |
