# Cost model

**Purpose.** Show what it costs to run SmartSchool per month, per school, in TZS and USD, with every input either **verified from a provider page on the stated date** or **marked as an estimate**. It fulfils NFR-COS-001 and goal G-10 and supports OQ-014. Architecture sizing is in [scalability-and-cost.md](../03-architecture/scalability-and-cost.md). Hosting is staged ([ADR-0019](../decisions/0019-staged-hosting.md), [hosting-and-costs.md](../03-architecture/hosting-and-costs.md)). The cross-border gate is [ADR-0006](../decisions/0006-hosting-and-data-residency.md).

**Labels used.** **Verified** = read from the page on the date given. **Estimate** = a planning number with no source. Prices change, so re-read the pages each term (section 8).

## 1. Dates and exchange rate

| Item | Value | Source | Confidence |
|------|-------|--------|------------|
| Retrieval date of all prices below | 2027-01-01 (sandbox clock, consistent with page timestamps seen in December 2026). **Second read, same sandbox date:** the Supabase pricing, regions and backups pages were fetched again in a separate pass (after the first review could not re-fetch them) and the plan prices, included quotas, compute sizes, PITR price, 7-day and 14-day backup retention and the region list matched this file. The clock of the sandbox may not be the real date, so the date is a label. Re-read every page before any quote to a school and before ADR-0006 moves from Proposed | | |
| Exchange rate | **1 USD = 2,808 TZS** (2,808.33 from the rate feed, last updated 2027-01-01 00:02 UTC) | [open.er-api.com](https://open.er-api.com/v6/latest/USD), an aggregator and not the central bank | Medium |
| Rate used in this file | **1 USD = 2,800 TZS**, rounded. TZS amounts are rounded to the nearest 1,000 | Planning choice | |

The Bank of Tanzania rate page timed out when read, so the central bank rate was **not** verified. Use the bank's rate for invoices.

## 2. Verified price inputs

### 2.1 Supabase (database, authentication, storage, server functions)

Source: [supabase.com/pricing](https://supabase.com/pricing), retrieved 2027-01-01 and read a second time in a later pass with the same values, High for the content, Medium for the date label (sandbox clock). Further items from the [billing guide](https://supabase.com/docs/guides/platform/billing-on-supabase) and the [backups page](https://supabase.com/docs/guides/platform/backups), read in the architecture pass on the same date.

| Item | Verified value |
|------|----------------|
| Free plan | USD 0. 500 MB database, 1 GB files, 5 GB egress, 50,000 monthly active users. **Projects pause after 1 week of inactivity.** Limit of 2 active projects. No automatic backups |
| **Pro plan** | **From USD 25 per month** (TZS 70,000). Includes 8 GB disk per project, 100 GB file storage, 250 GB egress, 100,000 monthly active users, daily backups kept 7 days, email support, 7-day log retention. Not paused for inactivity |
| Compute credit | Pro includes USD 10 per month of compute credit, which covers one project on Micro compute |
| Additional projects | Each pays its own compute. Example on the page: a Pro organisation with 2 Micro projects costs USD 35 per month |
| Compute sizes (per month) | Micro USD 10 (1 GB RAM), Small USD 15 (2 GB), Medium USD 60 (4 GB), Large USD 110 (8 GB), XL USD 210 (architecture pass) |
| Above the included amounts | Disk USD 0.125 per GB. Egress USD 0.09 per GB. File storage USD 0.0213 per GB. Monthly active users USD 0.00325 each |
| Point-in-time recovery | Add-on USD 100 per month per 7 days of retention (architecture pass) |
| Phone (SMS) second factor | Add-on USD 75 per month for the first project (architecture pass) |
| Team plan | From USD 599 per month. SOC 2 and ISO 27001 reports, 14-day backups, 28-day logs |
| Region | Chosen at creation, cannot be changed. No region in Africa ([ADR-0006](../decisions/0006-hosting-and-data-residency.md)) |

**Reading.** The free plan is only for development, test and the Stage 0 pilot with synthetic data (NFR-AVA-005, [ADR-0019](../decisions/0019-staged-hosting.md)). It has no automatic backups and pauses after a week idle. Any real student record needs Pro or higher.

### 2.2 Static hosting

Cloudflare Pages free plan: 500 builds per month, 25 MiB per file, 20,000 files per site. Source: [limits page](https://developers.cloudflare.com/pages/platform/limits/), retrieved 2027-01-01, High. Cost **USD 0**. The app is a static bundle of a few hundred files, so the free plan is sufficient. Cloudflare Pages is the primary host. **Vercel Hobby** is USD 0 but its terms limit it to personal or non-commercial use and allow training on Hobby content, so it is a fallback for a non-commercial pilot only ([Terms section 3 and 4](https://vercel.com/legal/terms), retrieved 2027-01-01, High). Commercial terms of Cloudflare's free plan were not read: verify before the first invoice.

### 2.2a Backup copies (Cloudflare R2)

Free tier per month: 10 GB-month storage, 1 million Class A and 10 million Class B operations, no egress fee. Source: [R2 pricing](https://developers.cloudflare.com/r2/pricing/), retrieved 2027-01-01, High. Beyond the free tier Standard storage is USD 0.0185 per GB-month for subscriptions started on or after 2027-01-01. Encrypted database dumps stay in the free tier for the pilot sizes. The cost of copying files is checked before Stage 1.

### 2.3 Push

Firebase Cloud Messaging is listed under "no-cost products" on the [Firebase pricing page](https://firebase.google.com/pricing), retrieved 2027-01-01, High. Cost **USD 0** at any expected volume. Limits and terms must still be read when the Android build starts.

### 2.4 Android distribution

Google Play Console registration: **US$25 one-time** (TZS 70,000). Source: [Play Console help](https://support.google.com/googleplay/android-developer/answer/6112435), retrieved 2027-01-01, High. Prepaid cards are not accepted and identity verification applies.

### 2.5 SMS gateway options in Tanzania

SMS is **optional, off by default and paid by the school** (FR-NTF-003, ADR-0013). Two gateways were checked.

| Gateway | What was read | Confidence |
|---------|---------------|------------|
| **Africa's Talking** ([pricing page](https://africastalking.com/pricing), retrieved 2027-01-01) | A table of per-SMS prices in **TZS** for Vodacom, Airtel, Zantel, Halotel, TTCL and Tigo, with tiers by top-up amount: **outgoing TZS 20 per SMS** on the basic tier (top-up TZS 0 to 499,999) and **TZS 19** on the plus tier (TZS 500,000 to 2,499,999), a higher tier "contact sales". **Incoming** messages TZS 100 and TZS 80 on the same tiers. Up to 160 characters count as one message, and special characters reduce it to 70 characters. The page said "contact sales" for the top tier. The heading of the outgoing table was not captured in the extract, so the reading that it is the **Tanzania outgoing** table is an inference from the operator names and the TZS currency. Whether VAT is included is not stated there. Tanzania USSD prices on the same page are irrelevant here | Medium |
| **Beem** ([beem.africa](https://beem.africa/), retrieved 2027-01-01) | The site describes SMS, two-way SMS, USSD, airtime and WhatsApp products. **No prices** were on the pages that could be read. Its SMS and pricing sub-pages returned errors | Not verified. Ask for a quote |

**Not verified:** sender ID registration and fees in Tanzania, whether the gateway is licensed for the use, VAT treatment, minimum top-up, delivery reports, and TCRA rules (OQ-013, L-20 in [legal-checklist.md](../06-delivery/legal-checklist.md)). Decide after a quote from at least two gateways.

SMS cost illustrations (Estimate for message counts, verified unit prices from Africa's Talking above):

| Scenario | SMS per school per month | Cost at TZS 20 | Cost at TZS 19 |
|---|---|---|---|
| Low | 200 | TZS 4,000 (USD 1.4) | TZS 3,800 (USD 1.4) |
| Medium | 1,000 | TZS 20,000 (USD 7.1) | TZS 19,000 (USD 6.8) |
| Cap proposal | 500 | TZS 10,000 (USD 3.6) | TZS 9,500 (USD 3.4) |
| High | 3,000 | TZS 60,000 (USD 21.4) | TZS 57,000 (USD 20.4) |

A school cap of 500 SMS per month (a **proposal**, stored in `school_settings`, OQ-032) limits the school's bill to about TZS 10,000. Message counts depend on how many returned items and overdue promises occur, which is unknown until the pilot.

### 2.6 Inputs not verified

| Item | Status | Planning estimate |
|------|--------|-------------------|
| Email sender for resets | Not read. A free tier is probable | USD 0 to 10 per month (estimate) |
| Error monitoring | Not read. Free tier probable, must pass the no-personal-data test | USD 0 to 10 per month (estimate) |
| Domain name | Registrar price not read | USD 10 to 30 per year (estimate) |
| PDPC registration fee and renewal | Not read | Unknown. Ask the lawyer |
| Lawyer fees | Not priced | Get quotes |
| Penetration test | Not priced | Get quotes |
| Self-hosting in Tanzania (fallback in ADR-0005) | Not priced | Unknown. Needs a server or colocation quote and an operator for patches and backups |
| Support and development staff cost | Not researched | Parameter in section 4 |
| Taxes (VAT, withholding) | Not researched | L-21 in the legal checklist |

## 3. Monthly infrastructure cost by scale

**Stage 0 (free pilot, synthetic data only): USD 0 per month** (Supabase Free, Cloudflare Pages Free, R2 free tier), plus the domain (estimate). **The totals in the table below are Stage 1 costs** and start when the first school with real student records goes live. The owner wants "almost everything free for starting", which holds only for Stage 0. The Pro plan (from USD 25 per month) is the price of holding real children's records with backups.

Assumptions (all **estimates** of the architecture, not prices): one production project serves all schools. Pilot: staging and development use free projects with synthetic data. From R2: staging is a second project on Micro compute (USD 10). Compute steps Micro, Small, Medium, Large at about 1, 5, 20, 50 schools are **untested guesses** until the load test ([performance-test-plan.md](../07-quality/performance-test-plan.md)). Disk and file storage use the volumes in [scalability-and-cost.md](../03-architecture/scalability-and-cost.md): row data about 100 MB per school per year and files about 3.2 GB per school per year, three-year live window. The extra disk and file cost at 20 schools (about 2) and 50 schools (about 10) is computed from the verified per-GB prices and those volumes. Everything in the "domain, email, monitoring" column is an estimate.

All amounts in USD per month unless stated.

| Scenario | Schools | Pro plan | Production compute above the credit | Staging project | Disk and file storage above included | Domain, email, monitoring (estimate) | **Total USD per month** | **TZS per month** |
|---|---|---|---|---|---|---|---|---|
| Pilot, 1 school, before R2 | 1 | 25 | 0 | 0 | 0 | 10 | **35** | **98,000** |
| 5 schools, R2 | 5 | 25 | 5 | 10 | 0 | 10 | **50** | **140,000** |
| 20 schools | 20 | 25 | 50 | 10 | 2 | 15 | **102** | **286,000** |
| 50 schools (design target) | 50 | 25 | 100 | 10 | 10 | 20 | **165** | **462,000** |

Computation examples. Pilot: plan 25, production compute Micro 10 minus credit 10 = 0, misc 10 = **35**. Twenty schools: plan 25, Medium 60 minus credit 10 = 50, staging 10, extra disk 2, misc 15 = **102**. Fifty schools: plan 25, Large 110 minus credit 10 = 100, staging 10, disk and files 10, misc 20 = **165**.

**Not included:** point-in-time recovery (USD 100), the phone second factor add-on (USD 75), a read replica (paid add-on, price not read), the Team plan (USD 599), egress above 250 GB, SMS (paid by the school), Play Console fee (one time), lawyer, registration, test and staff costs.

Options that raise the fixed cost: if OQ-023 decides on an SMS second factor, add USD 75 per month (TZS 210,000) plus SMS. If the lawyer requires in-country hosting, replace this section with a self-hosting quote.

## 4. Support and staff cost (the largest unknown)

Infrastructure is small per school at scale. **Support and development time dominate.** The model uses a parameter so the product owner can set it:

| Parameter | Value used | Status |
|-----------|-----------|--------|
| Loaded cost of one support hour | USD 5 (TZS 14,000) | **Pure assumption. Not researched.** Replace with the real salary cost |
| Support hours per school per month | 2, 5 or 10 | **Estimate.** The pilot will measure it ([pilot-plan.md](../06-delivery/pilot-plan.md)) |
| Development salary | Excluded | Not part of the running cost per school |

## 5. Break-even cost per school

Break-even per school per month = infrastructure cost divided by the number of schools, plus support hours times the hourly cost. It excludes development, legal, testing, taxes and profit.

| Schools | Infrastructure per school per month (USD) | 2 h support per school per month | 5 h | 10 h |
|---|---|---|---|---|
| 1 | 35.0 | 45.0 USD, TZS 126,000 | 60.0 USD, TZS 168,000 | 85.0 USD, TZS 238,000 |
| 5 | 10.0 | 20.0 USD, TZS 56,000 | 35.0 USD, TZS 98,000 | 60.0 USD, TZS 168,000 |
| 20 | 5.1 | 15.1 USD, TZS 42,000 | 30.1 USD, TZS 84,000 | 55.1 USD, TZS 154,000 |
| 50 | 3.3 | 13.3 USD, TZS 37,000 | 28.3 USD, TZS 79,000 | 53.3 USD, TZS 149,000 |

Reading: at 1 school (the pilot) the fixed infrastructure is the main part, and at 20 or 50 schools support time is the main part. The break-even moves with the support hours more than with the provider plan. **Pricing is not decided** (OQ-014). Do not read a price from this table. The commercial scenarios are in [commercial-model-and-go-to-market.md](../09-roadmap/commercial-model-and-go-to-market.md).

## 6. One-time and yearly costs

| Item | Amount | Status |
|------|--------|--------|
| Google Play registration | USD 25 (TZS 70,000) | Verified |
| Domain name | Estimate USD 10 to 30 per year | Estimate |
| PDPC registration and renewal | Unknown | Ask ([legal-checklist.md](../06-delivery/legal-checklist.md) L-03) |
| Lawyer | Unknown | Quotes |
| Penetration test | Unknown | Quotes |
| Devices for testing (one low-end Android phone) | Unknown | Estimate after the device survey |
| Accountant and tax set-up | Unknown | L-21 |

## 7. Controls on cost

| Control | Detail |
|---------|--------|
| SMS off by default, per-school cap, rate limits | NFR-COS-002, FR-NTF-003 |
| Spend alerts | Monthly check of the provider usage page for disk, egress, file storage and active users. Alert at 70 percent of an included quota |
| File size limit 10 MB, phone-side image resizing | Keeps storage and egress small (FR-DOC-001) |
| Purge read notifications after 90 days, receipts after 30 days | [scalability-and-cost.md](../03-architecture/scalability-and-cost.md) |
| Archive job removes marks after the live window | ADR-0011 |
| Compute step only after the load test | No guessing |

## 8. Review routine

Each term, and before any quote to a school: re-read the pages listed in section 2, update the date, the rate and the tables, and record changes here. Price changes that raise the monthly total by more than 20 percent are reported to the product owner as a risk (R-10, R-19 in [risk-register.md](../07-quality/risk-register.md)).
