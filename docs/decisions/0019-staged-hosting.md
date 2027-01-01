# ADR-0019: Staged hosting, Cloudflare Pages first, Supabase for data

- **Status:** Accepted for stages 0 and 1. Stage 2 is a later option. Supersedes the "candidate arrangements" of [ADR-0006](0006-hosting-and-data-residency.md) where they differ. The cross-border gate of ADR-0006 stays in force.
- **Date:** 2027-01-01 (sandbox clock)
- **Deciders:** Product owner, planning agent. Lawyer's note still pending
- **Related:** OQ-002, OQ-014, [ADR-0005](0005-tech-stack.md), [ADR-0006](0006-hosting-and-data-residency.md), [hosting-and-costs.md](../03-architecture/hosting-and-costs.md), [cost-model.md](../08-operations/cost-model.md), NFR-AVA-005, NFR-COS-001

## Context

The owner decided on 2027-01-01 (words kept as written):

> "DEADLINE FIND YOUR WON BAS ETO DO, COME WITH SUGEGTSION WHERE TO HOST. BUT FEXIBKY WILL BE VERCEL FREE ACCOUNT, LATER CAN HAVE OR USE CLOUDFLARE PAGES AND LEST GO CLODFLARE PAGES DIRET THROUGH WE CAN HAVE OUR OWN SERVER BUT NOW WE WANT ALMOST EVEURETHING FREELY FOR STARTNG. THATS I WHAY WE CAME WITH SUPABSE+CLOUDFLARE FREEELY"

Read as: choose a base for hosting and suggest it; Vercel free is acceptable for flexibility; Cloudflare Pages is preferred ("let's go Cloudflare Pages directly"); an own server is possible later; everything should be free to start; the data layer is Supabase plus Cloudflare.

Research on 2027-01-01 (details, URLs and confidence in [hosting-and-costs.md](../03-architecture/hosting-and-costs.md)):

- Vercel's Terms of Service section 4 limit the Hobby plan to "personal or non-commercial use" and say Hobby content may be used for AI model training. A school product that charges schools does not fit, and children's data must not go there.
- Supabase Free has no automatic backups, pauses projects after 1 week of inactivity, and has 500 MB of database. No region in Africa (ADR-0006).
- Cloudflare Pages Free and Workers Free, and R2 (10 GB free storage, no egress fee), are enough for the front end and for backup copies.

## Decision

1. **Front end and static hosting: Cloudflare Pages (free plan) is the primary.** It serves only public files (HTML, JavaScript, CSS), so it holds no personal data.
2. **Vercel free (Hobby) is an acceptable fallback only for the static front end during a non-commercial pilot, with synthetic data.** It is not used once any school pays, and never for student data (terms above).
3. **Data layer: Supabase, in stages.**

| Stage | Data | Supabase plan | Condition |
|-------|------|---------------|-----------|
| 0 Free pilot | Synthetic or invented data only | Free | No real names. Free project may pause. Own scheduled dump to R2 still runs to test the restore path |
| 1 Real data | Real student records of a pilot or paying school | **Pro** (paid, daily backups, no pausing) | ADR-0006 gate passed (lawyer's note, permit or in-country host decision, processing agreement, PDPC registration). Own dump to R2 in addition (ADR-0005 exit plan) |
| 2 Own server or closer region | Growth, a legal requirement, or a school contract | Self-hosted Postgres in Tanzania, or a region closer if one appears | Decided by the gate in ADR-0006 or by cost |

4. **No real student data on the free database plan.** NFR-AVA-005 ("no free plan in production") stays.
5. **Own scheduled backup from day one:** `pg_dump` to Cloudflare R2 (10 GB free storage), encrypted, on a schedule ([backup-and-restore.md](../08-operations/backup-and-restore.md)).
6. **No lock-in rule:** the database stays plain PostgreSQL with SQL migrations. Moving between stages is dump and restore plus a domain change ([hosting-and-costs.md](../03-architecture/hosting-and-costs.md) section 6).

## Consequences

- The free start is real but limited to synthetic data. The first school with real names triggers the cost of the Pro plan (from USD 25 per month, cost-model).
- Cloudflare Pages gives no database. Server logic stays in Supabase functions and Postgres. Cloudflare Workers or Pages Functions are optional and not needed for R1.
- ADR-0006 status stays Proposed until the lawyer's note. This ADR sets the order of steps, not the legal answer.
- The front end can move between Cloudflare Pages and Vercel without data changes because it is static.

## Alternatives considered

| Option | Why not chosen |
|--------|----------------|
| Vercel Hobby as the main host | Non-commercial terms, content may be used for AI training, no data residency gain |
| Supabase Free for the first real school | No backups, pauses after a week idle, 500 MB limit. Unsafe for children's records |
| Own server from the start | Owner wants free and fast start. Costs operations work. Kept as Stage 2 |
| Cloudflare D1 or Workers-only back end | Rewrites the RLS design of ADR-0007 and leaves PostgreSQL. Not justified now |
