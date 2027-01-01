# Fees and mobile money (R3 candidate 4)

**Requirements today:** none. Fee collection and mobile money payments are a **non-goal** for R1 to R3 as written ([goals-and-non-goals.md](../01-vision-and-scope/goals-and-non-goals.md): "financial regulation and reconciliation are a separate product"). [tanzania-context.md](../01-vision-and-scope/tanzania-context.md) section 4 lists the mobile money services as context only. The source SRS v7.0 addendum named "fees and mobile money" without a design.

This page sketches what a **safe first step** could look like and where the hard limits are, so that a later decision is informed. It is a candidate, not a commitment.

## 1. Recommendation

| Phase | Content | Money handled by SmartSchool? | Recommended |
|-------|---------|------------------------------|-------------|
| F0 | Fee structure and a **ledger**: what each student owes, what the school recorded as received, balance, printed receipts. Payments are recorded by the bursar after the money arrived by any channel | **No.** Only records | Yes, if schools ask |
| F1 | **Reference-based reconciliation**: the school's own mobile money merchant or bank account receives payments, the bursar imports the statement (CSV) and the system matches payments to students by reference number | No. The school holds the money | Maybe, after F0 |
| F2 | **Integrated collection** through a licensed payment aggregator: a parent pays with a control number or push prompt, the aggregator settles to the school account, a callback updates the ledger | No, the aggregator holds money for a moment. SmartSchool never does | Only with a lawyer's clearance and a named licensed partner |
| F3 | SmartSchool itself holds or moves money | Yes | **Never.** It would need its own financial licence. Out of scope in every release |

The phases are ordered by regulatory exposure. F0 and F1 add no payment risk and are still useful. F2 has a large integration and compliance cost and is where most of the work and risk sits.

## 2. Facts and confidence

| Fact | Source | Confidence |
|------|--------|------------|
| Tanzanian mobile money services include M-Pesa (Vodacom), Airtel Money, HaloPesa (Halotel) and Mixx by Yas (formerly Tigo Pesa). | [tanzania-context.md](../01-vision-and-scope/tanzania-context.md) section 4, from [Wikipedia MIC Tanzania](https://en.wikipedia.org/wiki/MIC_Tanzania_Limited) and [Wikipedia M-Pesa](https://en.wikipedia.org/wiki/M-Pesa) (M-Pesa operates in Tanzania, about 7 million accounts opened by June 2016), retrieved 2027-01-01 | Medium for names, Low for current market size |
| Payment services and mobile money providers are regulated in Tanzania by the Bank of Tanzania under a national payment systems law. The exact Act, the licence categories and whether an aggregator of school fees needs a licence were **not read**. The Bank of Tanzania page timed out when read on 2027-01-01. | General knowledge only | **Low. Verify with a lawyer** before any F2 work |
| Schools may be restricted from collecting certain fees or using certain channels by government circulars. Whether and how this applies to private and government secondary schools was **not read**. | None | **Not verified.** Ask the district education office (OQ-016) and the pilot school |
| Aggregator prices and API terms (per-transaction fee, settlement time, minimum volumes) | Not read | **Not verified.** Get quotes from at least two providers (OQ-038) |
| Exchange rate used in examples | 1 USD = 2,800 TZS rounded, [cost-model.md](../08-operations/cost-model.md) section 1 | Medium |

## 3. Dependencies

| Needs | Status |
|-------|--------|
| Students, enrolment, academic years, terms | Exist |
| Role for money handling | **New.** The draft role list has no bursar. `school_admin` is the nearest role. A `bursar` role would be a new canonical role, which needs an ADR amending [ADR-0002](../decisions/0002-canonical-role-model.md) and the matrix. The job title "Bursar" is an allowed free-text label today and grants nothing (roles section 1) |
| Guardian identity and contact | Needed for receipts and reminders. Same legal gate as [student-register-and-parent-sms.md](student-register-and-parent-sms.md) (OQ-015) |
| Audit, idempotency | Exists (`audit_log`, `client_requests`). Payment callbacks need idempotency keys on the provider reference |
| Financial records retention | **Not known.** Tax and accounting retention for school receipts (years) must come from the lawyer or accountant. OQ-006 covers attendance records, not fees |
| Accounting and tax treatment of the school and of SmartSchool fees (VAT, withholding) | Not researched (L-21 in [legal-checklist.md](../06-delivery/legal-checklist.md)) |
| Legal review | **Required** for F1 and F2, recommended for F0 (financial record duties) |

## 4. Design sketch for F0 and F1

### 4.1 Concepts

| Concept | Meaning |
|---------|---------|
| Fee item | A named charge: tuition, boarding, exam fee, uniform. Per form or per student, per term or year |
| Invoice (fee statement) | The amount a student owes for a term, made from fee items, minus waivers |
| Receipt | A record that money was received: amount, date, channel (cash, bank, M-Pesa, Airtel Money, HaloPesa, Mixx by Yas), provider reference, received by |
| Allocation | A receipt can be split across a student's invoices or across siblings |
| Adjustment | A waiver, discount or correction with a reason and an approver. **Never edit a receipt**, add a reversing entry (same principle as revisions, BR-005 and [ADR-0015](../decisions/0015-soft-delete-and-audit.md)) |

Money amounts are stored as **integers in TZS** (no decimals, TZS has no practical minor unit in use here), never floating point. Balance = sum of invoice amounts minus sum of allocations plus or minus adjustments, computed in the database.

### 4.2 ER sketch

Names are proposals, not part of the validated draft schema.

```mermaid
erDiagram
  schools ||--o{ fee_items : owns
  academic_years ||--o{ fee_items : "applies in"
  levels ||--o{ fee_items : "applies to"
  students ||--o{ invoices : "is billed"
  terms ||--o{ invoices : "for term"
  invoices ||--o{ invoice_lines : contains
  fee_items ||--o{ invoice_lines : "is priced by"
  students ||--o{ receipts : "pays for"
  receipts ||--o{ receipt_allocations : "is split by"
  invoices ||--o{ receipt_allocations : "is paid by"
  invoices ||--o{ fee_adjustments : "is changed by"
  memberships ||--o{ receipts : "received by"

  fee_items {
    uuid id PK
    uuid school_id FK
    uuid academic_year_id FK
    uuid level_id FK
    text name
    bigint amount_tzs
    text period
  }
  invoices {
    uuid id PK
    uuid school_id FK
    uuid student_id FK
    uuid term_id FK
    bigint total_tzs
    text status
  }
  invoice_lines {
    uuid id PK
    uuid school_id FK
    uuid invoice_id FK
    uuid fee_item_id FK
    bigint amount_tzs
  }
  receipts {
    uuid id PK
    uuid school_id FK
    uuid student_id FK
    bigint amount_tzs
    date received_on
    text channel
    text provider_reference
    uuid received_by FK
    text status
  }
  receipt_allocations {
    uuid id PK
    uuid school_id FK
    uuid receipt_id FK
    uuid invoice_id FK
    bigint amount_tzs
  }
  fee_adjustments {
    uuid id PK
    uuid school_id FK
    uuid invoice_id FK
    bigint amount_tzs
    text reason
    uuid approved_by FK
  }
```

Constraints: amounts are positive integers, except a reversing adjustment. Allocations of a receipt never sum above the receipt amount. `provider_reference` is unique per school and channel so that an imported statement line cannot create a second receipt (idempotent import). Receipts are append-only: a mistake is corrected by a reversing receipt row with a reason.

### 4.3 Screens to design

Fee setup, student fee statement, record a receipt (fast entry for the bursar at the office), import a statement CSV with a preview and row errors (the same pattern as student import, S-ADM screens), arrears list by stream, printable receipt, and a leadership summary (collected versus expected, by form). The wireframes do not exist yet.

### 4.4 Rules that protect families

| Rule | Reason |
|------|--------|
| Fee balances are visible only to the roles that need them (proposal: bursar or `school_admin`, `head_teacher`, `deputy_head`, and the class teacher sees only "cleared or not" if the school chooses) | Fee arrears can shame a child. No list of debtors is shown to teachers or printed with names in class |
| No feature blocks a child from attendance, lessons or reports because of fees | Not a software rule, a policy choice. The system never links fee balance to attendance records |
| Reminders go to guardians only through the consent path of [student-register-and-parent-sms.md](student-register-and-parent-sms.md) | Same legal gate |

## 5. F2: integrated collection (outline only)

```mermaid
sequenceDiagram
  participant G as "Guardian"
  participant A as "Licensed payment aggregator"
  participant S as "SmartSchool"
  participant B as "School account"
  S->>A: "Request control number for an invoice (student reference, amount)"
  A-->>S: "Control number"
  S->>G: "Receipt slip or SMS with the control number"
  G->>A: "Pay by mobile money or bank"
  A->>B: "Settle to the school account"
  A->>S: "Callback with provider reference and amount"
  S->>S: "Verify signature, apply idempotency, write receipt and allocation, audit"
```

Points that must be decided before any F2 work: which aggregator and its licence (OQ-038), who is the merchant of record (the school), whether callbacks are signed, how disputes and refunds are handled, how failed callbacks are reconciled (a daily statement import from F1 as the safety net), and the cost and who pays it. **No F2 design detail is given here** because the facts above are unverified.

## 6. Security and privacy

| Topic | Rule |
|-------|------|
| Secrets | Aggregator keys only in server secrets (NFR-SEC-004), never in the client |
| Callbacks | Authenticated, idempotent, rate limited. Reject unsigned callbacks. The endpoint writes only through a definer function listed in the register |
| Logs | No phone numbers or account numbers in logs (NFR-PRI-006). Store the provider reference, not payer details |
| Children | Fee data linked to a named child is personal data. It joins the data inventory and the DPIA ([data-protection-checklist-and-dpia.md](../07-quality/data-protection-checklist-and-dpia.md)) |
| Fraud | A receipt needs the person who recorded it. A large adjustment needs a second approver. Reports of adjustments per person |
| Tenant | Standard tenant floor on every table, plus tests that a `class_teacher` cannot read fee rows |

## 7. Estimate and gates

| Item | Detail |
|------|--------|
| Estimate, judgment, not measured | F0: tables and RLS 5 to 7 days, fee setup and statements 8 to 12, receipts and print 6 to 9, tests 5 to 7, about **24 to 35 days**, expected 29. F1 adds about 10 to 15 days. F2 is **not estimated** because its inputs are unverified |
| Gate for F0 | Gate 2 passed, a bursar role decision (ADR), lawyer's view on financial record retention, three schools asking |
| Gate for F1 | F0 in use at a school for one term, a sample statement file from a real provider or bank |
| Gate for F2 | Lawyer written opinion on licensing, a named licensed aggregator with a contract and quote, security review with a penetration test of the callback, a decision that the commercial case justifies the risk ([commercial-model-and-go-to-market.md](commercial-model-and-go-to-market.md)) |
| Acceptance tests to add | Balance arithmetic, reversing entries, idempotent statement import, no teacher access, rounding (integers only), allocation never above the receipt |
