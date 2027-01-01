# Roadmap

This section says what comes after the first pilot, in what order, and under which conditions. It covers releases R1 to R3, the gates between them, the later ideas taken from the source SRS v7.0 addendum, and what happens if the product is stopped. Dates are **planning figures from [estimates.md](../06-delivery/estimates.md)**, not promises. Every number in this folder is either taken from a named file of this repository or marked as an assumption.

## 1. Releases and gates

| Release | Content | Expected effort, one developer | Gate at the end |
|---------|---------|-------------------------------|-----------------|
| R1 | Web, online. **Student register** (roll, guardians, status events, import, derived measures, at-risk list), attendance, staff attendance, lessons, documents, follow-up, announcements, dashboards, online reports, in-app notifications, privacy and audit, hosting stage gates and the daily dump to R2. Pilot at one school (Nundu Secondary School, AS-02) | 307 build days before rework (255 before the register moved in), **101 calendar weeks expected (84 before), 140 cautious (116 before)** ([estimates.md](../06-delivery/estimates.md) sections 3.3 and 5) | Gate 1 before real data, which now includes the Stage 0 to Stage 1 hosting gate (AT-142, NFR-AVA-006). Gate 2 at the end of the pilot ([pilot-plan.md](../06-delivery/pilot-plan.md)) |
| R2 | Android shell, offline drafts, PDF, push, optional SMS, multi-school, rollover, two-factor for leadership, support grants, export and deletion, hardening | 148 build days before rework, 49 calendar weeks expected, 67 cautious | Gate 3 before the first paying school ([07-quality/README.md](../07-quality/README.md)) |
| R3 | Extensions chosen after pilot feedback. Candidates below | **Not estimated.** Each item gets its own estimate when chosen | Gate R3: the item-specific conditions in sections 3 and 4 |

R1 and R2 together: 150 weeks expected, 206 cautious for one developer (133 and 183 before the student register moved into R1). A second developer is assumed to give a factor of 1.7, which is an assumption and not a measurement. The source claim of 20 weeks is not supported ([estimates.md](../06-delivery/estimates.md) section 4).

```mermaid
flowchart LR
  L["Legal track: lawyer, PDPC registration, hosting decision"] --> G1
  R1["R1: web, online, student register"] --> H["Stage 0 to Stage 1: paid Supabase, restore drill"]
  H --> G1["Gate 1: real data allowed"]
  G1 --> P["Pilot stages A, B, C"]
  P --> G2["Gate 2: end of pilot"]
  G2 --> R2["R2: Android, offline, PDF, hardening"]
  R2 --> G3["Gate 3: first paying school"]
  G3 --> R3["R3: extensions, one module at a time"]
```

The legal track starts in week 1 and runs in parallel. Its duration is unknown ([legal-checklist.md](../06-delivery/legal-checklist.md), [estimates.md](../06-delivery/estimates.md) section 7), so **no real student data, and no real student name, is processed until Gate 1**, whatever the build status. Gate 1 includes the move from the free database plan to a paid plan with backups (Stage 1, [ADR-0019](../decisions/0019-staged-hosting.md)).

## 2. Order of the R3 candidates

R3 holds five candidates. The student register is not one of them any more, it is in R1. They are listed in the order recommended below, with the reason. The order is a **recommendation**, to be confirmed with the pilot school at Gate 2 (OQ-035).

| Order | Candidate | File | Source | Why here |
|-------|-----------|------|--------|----------|
| 1 | Textbook stock and ratio | [textbooks.md](textbooks.md) | v7 addendum, FR-BOK-001, FR-BOK-002 | Smallest, no new personal data, reuses enrolments. A safe first R3 module |
| 2 | Parent SMS (and later a parent portal) | [student-register-and-parent-sms.md](student-register-and-parent-sms.md) | v7 addendum, OQ-015 | High value to schools. The guardian numbers are already stored in R1, so what is left is sending to them, which adds SMS cost and a new purpose. Needs the legal review first |
| 3 | Exams and NECTA analysis | [exams-and-necta-analysis.md](exams-and-necta-analysis.md) | v7 addendum | Large new domain (marks, grading). Needs the official grading rules verified |
| 4 | Fees and mobile money | [fees-and-mobile-money.md](fees-and-mobile-money.md) | v7 addendum | Financial regulation. Start with a fee ledger without payments. Payments last or never |
| 5 | Commercial model and go-to-market | [commercial-model-and-go-to-market.md](commercial-model-and-go-to-market.md) | OQ-014 | Not a build item. Runs from Gate 2 so that the first paying school at Gate 3 has a price |

The commercial model is not a software release, but its decisions gate R2 (who pays for hosting and SMS) and so it is listed with the others.

## 3. Conditions common to every R3 item

An R3 item starts only when **all** of these are true.

1. Gate 2 passed and at least one school (not only the pilot school) asked for the item in writing.
2. The item has an owner who can answer its open questions.
3. Its legal review is done where it adds personal data or money flow (each file says which).
4. The design sketch in this folder has been turned into requirements with IDs in [functional.md](../02-requirements/functional.md), acceptance tests in [acceptance-test-catalogue.md](../07-quality/acceptance-test-catalogue.md) and an estimate with a range.
5. The release does not lower the quality gates. Tenant isolation tests, role tests and the definer register review extend to every new table ([test-strategy.md](../07-quality/test-strategy.md)).

## 4. Later ideas, not planned

These appear in the source or in review, and have **no design yet**. They stay here until a school asks and the conditions in section 3 hold.

| Idea | Note |
|------|------|
| Parent portal (read-only view for a guardian) | Follows parent SMS. Needs guardian identity and consent ([student-register-and-parent-sms.md](student-register-and-parent-sms.md)) |
| Boarding and evening roll-call | Out of scope in OQ-019 |
| Primary and pre-primary schools | Out of scope in OQ-012 |
| Other countries | Out of scope. Tanzania only, decided 2027-01-01 (OQ-003, [ADR-0007](../decisions/0007-tenant-isolation.md)) |
| Structured lesson plan form, announcement read counts | Already R3 in [functional.md](../02-requirements/functional.md) (FR-DOC-006, FR-ANN-003) |
| Timetable generation | Not in the source. Would be a large separate project |
| Government reporting exports | Depends on OQ-016 (which forms must the school keep using) |

## 5. Sunset and exit

The product can stop or a school can leave. Both cases are designed before they happen, because children's records are involved.

| Case | What happens | Where it is specified |
|------|--------------|----------------------|
| One school leaves | Export in open formats, deletion on request, backups age out within 35 days | FR-SCH-004, [school-lifecycle.md](../08-operations/school-lifecycle.md) |
| The operator stops the product | 90 days written notice to every school (proposal, OQ-036). Export offered to every school. Data deleted after the schools confirm, or after 90 more days. Processors informed. PDPC deregistration to be checked with the lawyer | [school-lifecycle.md](../08-operations/school-lifecycle.md), [data-subject-requests.md](../08-operations/data-subject-requests.md) |
| The hosting provider becomes unusable | Exit plan with plain PostgreSQL export, the daily dump in R2 and the self-hosting fallback (Stage 2) | [ADR-0005](../decisions/0005-tech-stack.md), [ADR-0006](../decisions/0006-hosting-and-data-residency.md), [hosting-and-costs.md](../03-architecture/hosting-and-costs.md) section 6 |
| Pilot fails Gate 2 | One extension term. Then the product owner decides to change direction or stop | [pilot-plan.md](../06-delivery/pilot-plan.md) section 6 |

A decision to stop is a risk-register item in its own right (see R-01 and neighbours in [risk-register.md](../07-quality/risk-register.md)). The cost of keeping the service alive for 90 days of notice is the pilot-size infrastructure figure of USD 35 per month ([cost-model.md](../08-operations/cost-model.md) section 3), plus support time.

## 6. Files in this folder

| File | Purpose |
|------|---------|
| [student-register-and-parent-sms.md](student-register-and-parent-sms.md) | Parent SMS and parent portal after the register moved into R1: consent per purpose, messages, cost. Name kept for link stability |
| [exams-and-necta-analysis.md](exams-and-necta-analysis.md) | Exam and marks model, grading scheme as configuration, analysis reports |
| [textbooks.md](textbooks.md) | Stock, shortfall formula, ER sketch, screens |
| [fees-and-mobile-money.md](fees-and-mobile-money.md) | Fee ledger first, payments later, regulatory gates |
| [commercial-model-and-go-to-market.md](commercial-model-and-go-to-market.md) | Assumptions, pricing scenarios, free pilot term, sensitivity |

## 7. Confidence convention

Facts about Tanzania carry a source, a retrieval date (2027-01-01 sandbox date, confirm before relying on it) and a confidence level High, Medium or Low. "Verify with a lawyer" marks legal points. "Estimate" or "assumption" marks numbers with no source.
