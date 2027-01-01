# Commercial model and go-to-market (R3 candidate 5, not a build item)

**Purpose.** Show what price ranges can cover the running cost, what a free pilot costs, and how sensitive the result is, so that the product owner can decide OQ-014 ("what is the price and who pays for hosting, SMS and support?") and OQ-039 (pricing form). **No price is decided here.** The scenarios are calculations from explicit assumptions, not a price list and not a forecast of demand.

All cost inputs come from [cost-model.md](../08-operations/cost-model.md) (infrastructure verified on 2027-01-01 or marked estimate, support hours and hourly cost are assumptions) and the effort inputs from [estimates.md](../06-delivery/estimates.md). TZS figures use 1 USD = 2,800 TZS (rounded, Medium confidence).

## 1. Assumptions

| # | Assumption | Value | Status | If wrong |
|---|------------|-------|--------|----------|
| C1 | Infrastructure cost per month, whole platform | TZS 98,000 at 1 school, 140,000 at 5, 286,000 at 20, 462,000 at 50 | From [cost-model.md](../08-operations/cost-model.md) section 3. Provider prices verified, compute steps and misc are estimates | Re-read the provider pages each term |
| C2 | Support cost | USD 5 (TZS 14,000) per hour, 2, 5 or 10 hours per school per month | **Pure assumption.** Pilot will measure hours | Margin moves more with this than with the provider plan (see section 5) |
| C3 | Development cost is recovered separately | Not in the running-cost margin. An illustrative salary of TZS 2,500,000 per month (USD 893) is used only in section 4 | **Pure assumption, not researched** | Replace with the real cost |
| C4 | Average school size | 600 students | **Assumption.** The pilot school's size is not known (Nundu roll to be asked, OQ-007) | Per-student pricing scales with it |
| C5 | Schools pay per term or per year in advance | One invoice per term (see C7) | Assumption | Late payment raises the cash gap |
| C6 | Share of invoiced money actually collected | 100 percent in the base case, 90, 80 and 60 percent in the sensitivity | Assumption. **No data on school payment behaviour was found** | See section 5 |
| C7 | School calendar: two terms (OQ-011 default) | Two invoices a year | OQ-011 is open | Adjust invoice dates |
| C8 | SMS is a pass-through at cost | School pays the gateway, TZS 20 per message on the basic tier (Medium confidence) | [cost-model.md](../08-operations/cost-model.md) section 2.5 | Gateway price or sender ID fee changes |
| C9 | Taxes (VAT, withholding, income tax) | **Excluded** | Not researched. L-21 in [legal-checklist.md](../06-delivery/legal-checklist.md) | Margins fall by the tax rate. Get an accountant |
| C10 | Demand: number of schools reachable | **Unknown.** No verified count of Tanzanian secondary schools was read in this pass | **Not verified, no figure is given** | The scenarios use 1, 5, 20 and 50 schools as illustrations, matching the cost model |

## 2. Break-even price per school per month (running cost only)

Break-even price = (infrastructure of the scale) / schools + support hours x TZS 14,000. This repeats the table in [cost-model.md](../08-operations/cost-model.md) section 5, in TZS only.

| Schools | 2 h support | 5 h support | 10 h support |
|--------:|------------:|------------:|-------------:|
| 1 | 126,000 | 168,000 | 238,000 |
| 5 | 56,000 | 98,000 | 168,000 |
| 20 | 42,300 | 84,300 | 154,300 |
| 50 | 37,200 | 79,200 | 149,200 |

Reading: with 5 support hours, a price below about TZS 80,000 per school per month does not cover running cost at any scale of this model. With 10 hours, even TZS 150,000 barely does. **The support load decides the price.** The pilot must measure it ([pilot-plan.md](../06-delivery/pilot-plan.md), exit criterion 6).

## 3. Pricing forms considered

| Form | Example | Good | Bad |
|------|---------|------|-----|
| Flat per school per month | TZS 100,000 | Simple to explain and invoice. Predictable for the school | Small and large schools pay the same. Support hours may grow with size |
| Per student per year | TZS 2,000 per student per year, 600 students = TZS 1,200,000 per year = 100,000 per month | Scales with school size and with value | The school must keep an accurate count. Needs a count rule (enrolled on a date) |
| Tiers by school size | Up to 400, 401 to 800, above 800 students | Fair, still simple | Boundary arguments. More to maintain |
| Onboarding fee plus subscription | One-time fee covers import and training (see [training-and-onboarding.md](../06-delivery/training-and-onboarding.md)), then a lower monthly price | Pays for the most support-heavy month | A barrier at the start for a school with a small budget |
| Free with paid add-ons | Free core, paid SMS, exports, extra modules | Lowers the barrier | Free users still cost support. Hard to fund. Not recommended before support cost is known |

**Recommended default (OQ-039):** a flat price per school per month, invoiced once per term in advance (the monthly price times the months the term covers), stated in TZS, with SMS passed through at cost. Revisit per-student or tiers when at least 10 schools exist and the support hours are known by school size. The equivalence of the forms at 600 students: TZS 1,000 per student per year = TZS 50,000 per month, 2,000 = 100,000, 3,000 = 150,000.

## 4. Pricing scenarios

Scenario prices are **illustrations** chosen to span the break-even range in section 2: A = TZS 50,000, B = TZS 100,000, C = TZS 150,000 per school per month. Monthly margin = price x schools x collection rate minus infrastructure minus support cost. Development cost is not included.

### 4.1 Margin per month at 100 percent collection, 5 support hours per school

| Schools | Running cost (TZS) | A: 50,000 | B: 100,000 | C: 150,000 |
|--------:|-------------------:|----------:|-----------:|-----------:|
| 1 | 168,000 | -118,000 | -68,000 | -18,000 |
| 5 | 490,000 | -240,000 | 10,000 | 260,000 |
| 20 | 1,686,000 | -686,000 | 314,000 | 1,314,000 |
| 50 | 3,962,000 | -1,462,000 | 1,038,000 | 3,538,000 |

Running cost at 20 schools = 286,000 + 20 x 5 x 14,000 = 1,686,000. At 50 schools = 462,000 + 50 x 5 x 14,000 = 3,962,000.

### 4.2 What it takes to pay for development (illustration)

Using C3 (TZS 2,500,000 per month for one developer, an assumption) and the expected effort of R1 plus R2 of 150 weeks, about 34.5 months (150 / 4.345 weeks per month, [estimates.md](../06-delivery/estimates.md) section 5), the development cost is about **TZS 86 million** (USD 30,700) **before** any rework beyond the estimate. A continuing developer after launch costs TZS 2.5 million per month. Before the student register moved into R1 the figures were 133 weeks, about 31 months and TZS 77 million, so the register adds about TZS 9 million of build cost (estimate effect in [estimates.md](../06-delivery/estimates.md) section 3.3).

| Question | B (100,000) | C (150,000) |
|----------|-------------|-------------|
| Margin at 50 schools, 5 h support | 1,038,000 per month, **does not** cover one developer (2,500,000) | 3,538,000 per month, **covers** one developer with 1,038,000 left |
| Margin left after paying one continuing developer, 50 schools | Negative (1,038,000 minus 2,500,000 = -1,462,000) | 1,038,000 per month |
| Months to recover TZS 86 million from that margin | Never | About 83 months (86,000,000 / 1,038,000) after reaching 50 schools |
| Conclusion | A flat TZS 100,000 does not fund one developer at 50 schools | TZS 150,000 funds one continuing developer at about 50 schools, and the build cost is not recovered within years |

The honest reading: at these assumptions the product is **a small business at best**, that needs about 50 paying schools at about TZS 150,000 per month to sustain one developer, or **outside funding** (grants, sponsor, a partner) for the build. If the support load is 2 hours instead of 5, the same prices work at a much smaller scale (section 5). The product owner should decide whether the aim is a business, a service for one group of schools, or a funded public good, because it changes the price.

## 5. Sensitivity

### 5.1 Price and support hours at 20 schools (margin per month, TZS, 100 percent collection)

| Price per school per month | 2 h | 5 h | 10 h |
|---------------------------:|----:|----:|-----:|
| 50,000 | 154,000 | -686,000 | -2,086,000 |
| 100,000 | 1,154,000 | 314,000 | -1,086,000 |
| 150,000 | 2,154,000 | 1,314,000 | -86,000 |

### 5.2 Collection rate at 20 schools, 5 h support (margin per month, TZS)

| Collected | B: 100,000 | C: 150,000 |
|----------:|-----------:|-----------:|
| 100 percent | 314,000 | 1,314,000 |
| 90 percent | 114,000 | 1,014,000 |
| 80 percent | -86,000 | 714,000 |
| 60 percent | -486,000 | 114,000 |

### 5.3 Exchange rate (infrastructure is priced in USD)

At 20 schools, price B, 5 h support, if the shilling weakens so that infrastructure in TZS is 10 percent or 20 percent higher, margin falls from 314,000 to 285,400 and 256,800. The effect is small beside the support and collection effects, because infrastructure is only 17 percent of running cost at 20 schools (286,000 of 1,686,000). A falling shilling raises costs but prices are in TZS, so review the price each year.

### 5.4 What moves the result most

| Driver | Swing in the tables above |
|--------|---------------------------|
| Support hours per school (2 to 10) | About 2.2 million per month at 20 schools, at every price level |
| Price (A to C) | 2.0 million per month at 20 schools |
| Collection rate (100 to 60 percent) | 0.8 million at price B, 1.2 million at price C |
| Exchange rate (plus 20 percent) | About 57,000 per month |
| Scale (5 to 50 schools) | Fixed infrastructure shrinks per school, support does not |

The first item means the commercial plan should invest early in **reducing support**: training, runbook, the password reset paths, and clear import templates ([runbook.md](../08-operations/runbook.md)).

## 6. The free pilot term

| Item | Proposal (OQ-039) |
|------|-------------------|
| Who | Nundu Secondary School (AS-02), the pilot school |
| Length | From Gate 1 to Gate 2, and at most two terms in total. A written end date in the pilot agreement |
| What is free | All R1 features, training, and support within agreed hours. SMS is not part of R1. If R2 SMS is tried, the school pays the gateway |
| What the school gives | Named contact and liaison, data for import, feedback sessions, permission to measure usage (counts only), and an honest exit statement (pilot-plan Gate 2, criterion 4). A public case study **only with written consent**, and never with children's data |
| Cost to us | Infrastructure TZS 98,000 per month plus support. **4 months at 5 h** = 4 x (98,000 + 70,000) = TZS 672,000. **6 months at 10 h** = 6 x (98,000 + 140,000) = TZS 1,428,000. **12 months at 10 h** = TZS 2,856,000. Excludes development, legal and tax (computed from C1 and C2) |
| After the pilot | Founding-school offer: a price lock for 12 months and a discount of 50 percent for the first term. The school has a choice to leave with its data (FR-SCH-004). **No automatic conversion to a paid plan** without a signed agreement |
| Why not free for longer | A free product does not test willingness to pay, and the running cost above is real. A paid second school is the evidence of value ([pilot-plan.md](../06-delivery/pilot-plan.md) Gate 2, criterion 4) |

Free schools use the same service, so the **security, privacy and tenant rules are identical**. "Free" never means lower protection, and the processing agreement (NFR-PRI-004) is signed even for the pilot.

## 7. Go-to-market

### 7.1 Sequence

| Step | When | Content | Evidence of success |
|------|------|---------|--------------------|
| 1. Pilot | Gate 1 to Gate 2 | One school, stage plan A, B, C | Gate 2 criteria |
| 2. Second and third school | After Gate 2, with R2 in progress | Schools close to the pilot, introduced through the pilot school and the district education office (OQ-016). Discounted founding price | Two schools sign a paid agreement |
| 3. First paying schools | Gate 3 | Penetration test done, load test done, DPIA done ([07-quality/README.md](../07-quality/README.md)) | Invoices paid |
| 4. Regional growth | After 10 schools | Per-school support hours known by size. Review price form (section 3). Consider a second support person | Support hours at or below the assumption |
| 5. Extensions | From Gate R3 | Modules in [README](README.md), one at a time, priced as add-ons if they add cost (SMS, payments) | Requests in writing |

### 7.2 Channels (to test, not verified)

| Channel | Note |
|---------|------|
| Pilot school head teacher and staff | The strongest reference. Needs a written statement at Gate 2 |
| District and regional education offices | Can recommend or block. Approach through the pilot school. Their role in approving software for schools is **not verified** (OQ-016) |
| Head teachers' associations and school-owner groups | Names and reach not researched. Ask the pilot school which exist |
| Church, NGO or company school networks | Schools in a network decide together and can adopt faster. Not researched |
| Demo school with synthetic data | Allowed before Gate 1 ([pilot-plan.md](../06-delivery/pilot-plan.md) section 2). Use for every sales conversation |

### 7.3 Offer and message

- What a head teacher buys: **a daily view of attendance and taught lessons that is reviewed and can be trusted**, and follow-up of missed lessons. Not "a school management system".
- Proof: the pilot measures in [pilot-plan.md](../06-delivery/pilot-plan.md) section 5 (share of streams submitting on time, review time, periods with a record).
- Safety: data stays with the school, export at any time, tenant isolation tested ([07-quality/README.md](../07-quality/README.md)).
- Language: Kiswahili first in conversation and on paper, English in documents (NFR-USE-001, OQ-031).
- Payment: invoice per term in TZS, a receipt, and a clear termination clause.

### 7.4 Things not to do

| Do not | Reason |
|--------|--------|
| Quote a price from this file | It is an illustration |
| Promise the 20-week plan or any date without the cautious margin | [estimates.md](../06-delivery/estimates.md) section 6 commitment rule |
| Sell features that are only R2 or R3 | Android, offline, PDF, SMS are later. Say so |
| Use children's data in demos or case studies | Synthetic data only. Legal checklist |
| Sign with a school before the processing agreement is ready | NFR-PRI-004 |

## 8. Risks and open items

| Risk or item | Control |
|--------------|---------|
| Schools will not pay the needed price | Measure in the second and third school. Keep the cost low. Look at funded models (section 4.2) |
| Support load is higher than assumed | Measure in the pilot. Invest in self-service. Raise price by size tier |
| Payment timing (terms, government funding cycles) | Invoice at the start of each term. Confirm with schools how they pay. **Not verified** |
| Competitors and existing school software in Tanzania | **Not researched in this pass.** Do a short market scan before step 2 (OQ-039) |
| Tax, registration and invoicing rules (TRA, VAT, business licence) | **Verify with an accountant and lawyer** (L-21 in [legal-checklist.md](../06-delivery/legal-checklist.md)) |
| Price in TZS, cost partly in USD | Review yearly (section 5.3) |

Decisions needed are recorded in [open-questions.md](../01-vision-and-scope/open-questions.md): OQ-014 (price and who pays), OQ-039 (pricing form and free pilot term), OQ-035 (R3 order).
