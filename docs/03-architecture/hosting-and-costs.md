# Hosting and costs

Decision records: [ADR-0019](../decisions/0019-staged-hosting.md) (staged hosting), [ADR-0006](../decisions/0006-hosting-and-data-residency.md) (data residency gate), [ADR-0005](../decisions/0005-tech-stack.md) (stack and exit plan), [ADR-0021](../decisions/0021-operator-and-processor-roles.md) (roles). Money model: [cost-model.md](../08-operations/cost-model.md). Sizing: [scalability-and-cost.md](scalability-and-cost.md).

**Dates.** Every "retrieved" date in this file is 2027-01-01, which is the reading of the sandbox clock used for this project. It is a label, not proof of the real date. Prices and limits change. Re-read each source before any quote to a school and before moving to the next stage.

**Owner decision (2027-01-01), words kept:** "BUT FEXIBKY WILL BE VERCEL FREE ACCOUNT, LATER CAN HAVE OR USE CLOUDFLARE PAGES AND LEST GO CLODFLARE PAGES DIRET THROUGH WE CAN HAVE OUR OWN SERVER BUT NOW WE WANT ALMOST EVEURETHING FREELY FOR STARTNG. THATS I WHAY WE CAME WITH SUPABSE+CLOUDFLARE FREEELY". Read as: free to start, Cloudflare Pages preferred, Vercel free acceptable for flexibility, own server later, Supabase plus Cloudflare for the data and edge.

## 1. Recommendation in short

1. **Front end: Cloudflare Pages, free plan.** It serves public files only.
2. **Vercel free (Hobby): fallback for the static front end in a non-commercial pilot only.** Not for student data, not once a school pays.
3. **Database and identity: Supabase.** Free plan for synthetic data (Stage 0). **Pro plan before any real student record** (Stage 1). Own server or a closer region later (Stage 2).
4. **Backups: our own scheduled `pg_dump` to Cloudflare R2** from day one, in addition to anything the provider does.

## 2. Staged plan

```mermaid
flowchart LR
    S0["Stage 0: free pilot, synthetic data, Supabase Free, Cloudflare Pages Free, dump to R2 free"] -->|"gate: lawyer note, PDPC registration, processing agreement, first real school"| S1["Stage 1: real data, Supabase Pro, Cloudflare Pages Free, dump to R2"]
    S1 -->|"trigger: permit impractical, cost, latency, school contract"| S2["Stage 2: own server in Tanzania or closer region, same SQL"]
```

| Stage | Data allowed | Front end | Database | Backups | Exit from this stage |
|-------|--------------|-----------|----------|---------|----------------------|
| 0 Free pilot | Synthetic or invented names only. Nothing a real child could be identified by | Cloudflare Pages Free (Vercel Hobby acceptable, non-commercial only) | Supabase Free (may pause, no backups, 500 MB) | Scheduled `pg_dump` to R2, restore tested once | Dump and restore into a Pro project. No code change except the connection settings |
| 1 Real data | Real student and guardian records of schools that passed the gates | Cloudflare Pages Free | Supabase Pro, a specific region chosen by measured latency and the lawyer (ADR-0006) | Provider daily backup (7 days) plus own dump to R2 plus daily file copy | Dump, restore on the new host, school-by-school cut-over |
| 2 Own server or closer region | As stage 1 | Cloudflare Pages or the same server | Self-hosted PostgreSQL (and identity and storage replacements, see ADR-0005) in a Tanzanian data centre, or a closer region if a platform offers one | Own backups, tested each term | None planned |

**Gate from stage 0 to stage 1 (all required):** the [ADR-0006](../decisions/0006-hosting-and-data-residency.md) point 3 list (lawyer's note, permit or in-country choice, processing agreement, PDPC registration of the operator, latency measured) and a budget for the Pro plan.

## 3. Free and paid limits read on 2027-01-01

Each row: limit, source, retrieved date, confidence. Confidence is for what the page said on the date. "High" means the page text was read in full or in the relevant table.

### 3.1 Cloudflare

| Item | Free limit | Source | Retrieved | Confidence |
|------|-----------|--------|-----------|------------|
| Pages builds | 500 per month, 1 at a time, 20 minute timeout | [Pages limits](https://developers.cloudflare.com/pages/platform/limits/) | 2027-01-01 | High |
| Pages files | 20,000 per site, 25 MiB per file | same | 2027-01-01 | High |
| Pages projects, custom domains | 100 projects per account, 100 custom domains per project | same | 2027-01-01 | High |
| Pages deployments kept | 100 most recent plus the production one, others 30 days | same | 2027-01-01 | High |
| Pages Functions | Count toward the Workers request quota | same | 2027-01-01 | High |
| Workers Free requests | 100,000 per day, 10 ms CPU per request, 50 subrequests, 5 Cron Triggers per account | [Workers limits](https://developers.cloudflare.com/workers/platform/limits/) | 2027-01-01 | High |
| R2 free tier | 10 GB-month storage, 1 million Class A and 10 million Class B operations per month, **no egress fee** | [R2 pricing](https://developers.cloudflare.com/r2/pricing/) | 2027-01-01 | High |
| R2 Standard price beyond free | USD 0.0185 per GB-month. The page says new pay-as-you-go subscriptions, or re-subscriptions, on or after January 1, 2027 pay this from the start, and older ones keep USD 0.015 until March 15, 2027 (page text, re-read on the same date) | same | 2027-01-01 | High |
| Free plan and commercial use | The Self-Serve Subscription Agreement s.2.6 says Free Services are free until Cloudflare ends them "in our sole discretion" and Cloudflare has "no liability for any harm or damage" arising from them. The text read contains **no clause that limits the free plan to personal or non-commercial use**. The Developer Platform terms (Pages, Workers, R2) add that Cloudflare may temporarily limit requests or storage under load, may remove content it judges illegal or harmful (including content that "discloses sensitive personal information"), and may change `pages.dev` names with one week of notice. | [Self-Serve Subscription Agreement](https://www.cloudflare.com/terms/), [Developer Platform service-specific terms](https://www.cloudflare.com/service-specific-terms-developer-platform/) | 2027-01-01 | Medium for "no commercial-use bar in the clauses read". Low for "commercial use is allowed": the page was fetched in parts by search phrase (the words "commercial" and "Free" only), the acceptable use policy and the Pages documentation were not read in full, and a free plan with no stated service level is a poor base for a product that charges schools. A custom domain is used for production, so the `pages.dev` change clause does not apply to it |

What this means: nothing read forbids a commercial product on the free Pages plan, but Cloudflare can stop or limit a Free Service at will and states no service level for Free Services. That is acceptable for public static files that can be redeployed elsewhere in an hour (the front end holds no student data), and it is another reason why **no database and no student data sits on a free plan** (NFR-PRI-009). Before the first invoice to a school: read the acceptable use policy, and decide whether to pay for a Workers Paid or Pages plan for a support channel (price not verified).

R2 free storage is 10 GB-month. Daily dumps kept 35 days (NFR-AVA-007) need 35 times the size D of one compressed dump, so they fit only while D is under 10 / 35 = about 0.28 GB. Row data is about 100 MB per school per year ([scalability-and-cost.md](scalability-and-cost.md)), so that holds for a few schools in the first years and must be re-checked at Stage 1. Beyond it R2 is cheap: at D = 1 GB, 35 GB stored less 10 GB free is 25 GB x USD 0.0185 = about USD 0.46 per month (arithmetic on the price row above). Files (about 3.2 GB per school per year) do not fit the free tier for many schools. Check before Stage 1.

### 3.2 Supabase

| Item | Free | Pro | Source | Retrieved | Confidence |
|------|------|-----|--------|-----------|------------|
| Price | USD 0 | From USD 25 per month (plus compute above the USD 10 credit) | [pricing](https://supabase.com/pricing) | 2027-01-01 | High |
| Database size | 500 MB per project | 8 GB disk per project, then USD 0.125 per GB | same | 2027-01-01 | High |
| Pausing | **Paused after 1 week of inactivity**, 2 active projects | Never paused | same | 2027-01-01 | High |
| Automatic backups | **Not included** | Daily, kept 7 days | same | 2027-01-01 | High |
| Point-in-time recovery | Not available | Add-on USD 100 per month per 7 days | same | 2027-01-01 | High |
| File storage | 1 GB, 50 MB per file | 100 GB | same | 2027-01-01 | High |
| Egress | 5 GB | 250 GB | same | 2027-01-01 | High |
| Monthly active users | 50,000 | 100,000 | same | 2027-01-01 | High |
| Log retention | 1 day | 7 days | same | 2027-01-01 | High |
| Regions | Any plan: chosen at creation, cannot change. **None in Africa** | same | [regions](https://supabase.com/docs/guides/platform/regions) | 2027-01-01 (from ADR-0006) | High |

### 3.3 Vercel Hobby

| Item | What it says | Source | Retrieved | Confidence |
|------|--------------|--------|-----------|------------|
| Commercial use | "You shall only use the Services under a Hobby plan for your personal or non-commercial use." | [Terms of Service section 4](https://vercel.com/legal/terms) (page dated 2026-10-19) | 2027-01-01 | High |
| Vercel's use of Hobby content | On a Hobby plan or trial Pro plan, Vercel "may use Your Content to train our artificial intelligence" models and share it with third parties for that purpose (section 3) | same | 2027-01-01 | High |
| Vercel may remove Hobby projects | "with or without notice at our sole discretion" (section 4) | same | 2027-01-01 | High |
| Hobby allowances | 100 GB Fast Data Transfer, 1,000,000 function invocations, 100 deployments per day, 1 hour of runtime logs | [Hobby plan](https://vercel.com/docs/plans/hobby) (page dated 2026-11-12) | 2027-01-01 | High |

Reading: a product that charges schools is commercial use, so Hobby is **not allowed** once SmartSchool bills a school. The AI-training clause alone rules Hobby out for anything that holds personal data. Vercel's Acceptable Use Policy and fair-use guidelines pages were not fetched (empty result), so the fair-use rules are **not verified**. Confidence in "Hobby is not for a paid product": High on the quoted text, and a lawyer or Vercel support should confirm for the exact case.

### 3.4 Not verified

| Item | Status |
|------|--------|
| Cloudflare acceptable use policy and Pages documentation on commercial use | Partly read (section 3.1, Medium and Low confidence). Read in full before the first invoice to a school |
| Supabase and Cloudflare data processing terms and sub-processor lists | Not read. Needed for ADR-0006 gate |
| Latency from Tanzanian networks to any Supabase region | Not measured (OQ-010) |

## 4. Real risks, stated plainly

| Risk | Why it matters for a school system | Mitigation |
|------|-----------------------------------|------------|
| **Real minors' records on a free database without backups** | Supabase Free has no automatic backups. A mistake or a provider fault loses attendance history and student records of children. Nothing can be restored | Free plan only for synthetic data. Pro plan before real data. Own scheduled dump to R2 in every stage |
| Free project paused after a week of inactivity | School holidays exceed a week. Teachers find the system down on the first morning of term | Stage 0 only. Pro never pauses. A scheduled keep-alive is **not** used as a fix because it hides the real risk |
| 500 MB database limit | Student register, marks and history fill it after a few schools | Stage 0 only. Pro has 8 GB |
| No region in Africa | Student data leaves Tanzania. PDPC cross-border permit may be required (ADR-0006, PDPC page read 2027-01-01). The PDPC home page shows 181 transfer permits offered by November 2026, so the route exists (High) | Lawyer's note, permit application, or Stage 2 in-country host |
| Provider terms change or the free plan is withdrawn | Vercel states it may remove Hobby projects "with or without notice at our sole discretion". Other free plans can change too | Plain PostgreSQL and SQL migrations, exit steps below, yearly re-read |
| Vercel Hobby content used for AI training | Breaks minimisation and the processing agreement for any personal data | Never host data there. Static front end with synthetic data only |
| Single person holds all accounts | Loss of access locks the project | Two named owners on Cloudflare and Supabase, recovery codes offline |
| Backups hold children's data outside the approved region | A copy in R2 is also a transfer (backup-and-restore.md) | Encrypt before upload, choose the R2 location per the lawyer's note |

## 5. Backup from day one (mitigation detail)

| Item | Setting |
|------|---------|
| Tool | `pg_dump` in custom format, run by a scheduled job (CI scheduler or a small machine) |
| Target | A private Cloudflare R2 bucket. Encrypt the file before upload. Key stored separately |
| Schedule | Daily in Stage 0 and Stage 1, every dump kept 35 days (FR-SCH-004 ageing rule, NFR-AVA-007) |
| Proof | A restore into a scratch database each term, result written (backup-and-restore.md section 4) |
| Limits to verify | R2 free tier 10 GB and operation counts above. Free tier rules for the scheduler used. Whether the dump role can read the `auth` schema on the hosted service |

Full procedure and alerts: [backup-and-restore.md](../08-operations/backup-and-restore.md).

## 6. Exit and migration per stage

| From | To | Steps | Downtime | Lock-in check |
|------|----|-------|----------|---------------|
| Stage 0 | Stage 1 | 1. Create the Pro project in the chosen region after the gate. 2. Run the SQL migrations. 3. Load only real data through the import screen (no test data copied). 4. Point the front end environment variables at the new project. 5. Delete the free project | Minutes, no real users yet | Only standard PostgreSQL features, RLS and SQL functions |
| Stage 1 | Stage 2 | 1. Build the new host, restore the latest dump. 2. Replace authentication and file storage as in ADR-0005 exit plan. 3. Rehearse with a copy. 4. Cut over school by school, each school read-only for the switch. 5. Keep the old project read-only for 30 days then delete it and its backups | Per school, planned out of hours | Schema and RLS are portable. Auth and storage need replacements |
| Front end: Vercel to Cloudflare Pages or back | Any | Same build output, change the host and the domain's DNS. Environment variables copied | Minutes | Static files only |
| Any stage | Leaving the product | Export per school (FR-SCH-004), delete, backups age out in 35 days | n/a | [school-lifecycle.md](../08-operations/school-lifecycle.md) |

## 7. Decision table: Cloudflare Pages, Vercel free, own server

| Criterion | Cloudflare Pages (free) | Vercel Hobby | Own server |
|-----------|-------------------------|--------------|------------|
| Cost to start | USD 0 | USD 0 | Hardware or rental plus staff time (not priced) |
| Allowed for a paid product | No commercial-use bar found in the agreement clauses read (Medium), no service level stated, can be stopped at will. Read the acceptable use policy before the first invoice | **No**, personal or non-commercial only | Yes |
| Risk with personal data | Static files only, none | AI-training clause on Hobby content | Fully ours, so security is ours |
| Limits | 500 builds per month, 20,000 files | 100 deployments per day, sole-discretion removal | Our capacity |
| Effort | Low | Low | High (patching, backups, uptime) |
| Data residency effect | None (static) | None (static) | Can be in Tanzania |
| Use in SmartSchool | **Primary** | Fallback, non-commercial pilot, synthetic data | Stage 2 option |

## 8. Cross-border transfer and PDPC permit

Read from the [PDPC cross-border page](https://pdpc.go.tz/services/cross-border-data-transfer-permit/) (2027-01-01, High): the Commission issues permits to entities intending to transfer personal data outside the country, assesses the destination's protection, requires safeguards before transfer, and monitors. An application states data type, purpose, destination and recipient, duration and method, shows compliance, security and binding agreements. The page's checklist includes breach response mechanisms and data subject rights.

**Not read:** exceptions, fees, processing time, whether a permit is per transfer or per processor, and whether hosting by a processor abroad counts. **Verify with a lawyer.** The practical rule stays as in ADR-0006: no real student data outside Tanzania without the lawyer's answer and, if needed, a permit. Backups in R2 and any logging service count as transfers too.

## 9. Pointers

| Topic | Where |
|-------|-------|
| Why staged, and the owner's words | [ADR-0019](../decisions/0019-staged-hosting.md) |
| Region list, gate | [ADR-0006](../decisions/0006-hosting-and-data-residency.md) |
| Price inputs and monthly totals | [cost-model.md](../08-operations/cost-model.md) |
| Backup and restore drills | [backup-and-restore.md](../08-operations/backup-and-restore.md) |
| Roles of SmartSchool and the school | [ADR-0021](../decisions/0021-operator-and-processor-roles.md) |
