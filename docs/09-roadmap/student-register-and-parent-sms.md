# Parent SMS and parent portal (R3 candidate 2). The student register itself is core

**Status after the owner decision of 2027-01-01.** The student register is **no longer a roadmap item**. It is part of the core release R1 ([ADR-0018](../decisions/0018-student-as-central-entity.md)): student roll with name parts, status events (admission, transfer, promotion, repeat, graduation, discontinuation, readmission), guardians with one phone number and a paper consent reference, derived per-student measures, import from a file, and eleven screens S-STU-01 to S-STU-11 ([students.md](../05-ux/screens/students.md)). Requirements FR-STU-001 to FR-STU-014 and BR-040 to BR-049 are in [functional.md](../02-requirements/functional.md) and [business-rules.md](../02-requirements/business-rules.md). The extra work is in [estimates.md](../06-delivery/estimates.md) section 3.3: 52 expected days more in R1 (WP-07, WP-30 to WP-35 and small growth in five other packages).

**What stays on the roadmap in this file:** using the stored guardian numbers to **send SMS** to guardians, and a **parent portal**. Both need the lawyer's view on OQ-015 and OQ-013, a gateway quote and a verified number. File name kept so that links stay valid.

Goals file: [goals-and-non-goals.md](../01-vision-and-scope/goals-and-non-goals.md) lists the parent portal and parent SMS as R3 candidates. Source: the SRS v7.0 addendum mentioned parent SMS and a richer student register. It gave no consent design, no cost and no opt-out.

## 1. What this candidate contains now

| Part | Content | Where it stands |
|------|---------|-----------------|
| A. Register extensions | Admission record fields the school keeps on paper: guardian name and relationship, year of admission, transfer in and out notes | **Done in R1** (ADR-0018). Not part of this candidate any more. Previous school and an alternate contact are **not** stored (minimisation, NFR-PRI-002). The other school is recorded by name only in a transfer event |
| B. Guardian contact and consent | A guardian phone number per student, the consent or notice basis, opt-out | **Partly in R1.** R1 stores the guardian name, one phone number in E.164 format, the relationship, the primary flag, and the reference and date of the paper form (FR-STU-006, FR-STU-007). R3 adds: a verification step for the number, a consent record per purpose (SMS is a purpose of its own), and opt-out |
| C. Parent SMS | Short messages to a guardian: absence of the student today, a school notice (closing date, meeting) | **R3.** Adds a message about a child to a phone. Off by default |
| D. Parent portal | A read-only view for a guardian | Later idea, follows C ([README](README.md) section 4) |

The R1 paper consent form is **not** consent to SMS unless the lawyer says so. The R1 form covers storing the contact for follow-up by the school (FR-ATT-007). Lawful basis for SMS is a lawyer decision (OQ-015).

## 2. Dependencies

| Needs | Status |
|-------|--------|
| Students, enrolment, guardians and guardian links | **Exists in R1** (`students`, `enrolments`, `guardians`, `student_guardians`, [schema.draft.sql](../04-data/schema.draft.sql) section 6) |
| Approved attendance as the only trigger for absence SMS | Exists (approval state, [state-machines.md](../02-requirements/state-machines.md)). Decision below |
| SMS gateway, sender ID, cost cap, delivery status | R2 (FR-NTF-003, WP-24). The outbox table exists (`notification_outbox`). Open: OQ-013 |
| Lawyer opinion on lawful basis, consent from parents for children's data, SMS content rules | **Not yet.** OQ-015 (owner: lawyer). Also [legal-checklist.md](../06-delivery/legal-checklist.md) L-20 for TCRA |
| Read access for the sender | R1 lets only `school_admin`, `head_teacher`, `deputy_head`, the discipline masters and the class teacher of the stream read a guardian phone. The SMS job runs as a server function, not as a person, and never exports a number (FR-STU-007, FR-PRV-004) |
| Update of NFR-PRI-002 and the data inventory ([privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md)) | Needed when this item starts: SMS is a new purpose for the phone |
| DPIA update ([data-protection-checklist-and-dpia.md](../07-quality/data-protection-checklist-and-dpia.md)) | Needed. Sending to a phone is a new risk to individuals. The R1 DPIA covers storing the contact only |
| Stage 1 of the hosting plan | Real guardian numbers only exist from Stage 1 ([ADR-0019](../decisions/0019-staged-hosting.md), NFR-PRI-009) |

## 3. Design sketch

### 3.1 Data

The R1 tables are shown as they exist. The R3 additions are marked.

```mermaid
erDiagram
  students ||--o{ student_guardians : has
  guardians ||--o{ student_guardians : "is linked to"
  guardians ||--o{ guardian_consents : "R3: gives"
  guardians ||--o{ notification_outbox : "R3: receives"
  schools ||--o{ guardians : owns

  guardians {
    uuid id PK
    uuid school_id FK
    text full_name
    text phone_e164
    timestamptz phone_verified_at "R3"
    timestamptz sms_opted_out_at "R3"
  }
  student_guardians {
    uuid school_id FK
    uuid student_id FK
    uuid guardian_id FK
    text relationship
    boolean is_primary
    text consent_ref
    date consent_on
    date ended_on
  }
  guardian_consents {
    uuid id PK
    uuid school_id FK
    uuid guardian_id FK
    text purpose "R3"
    text basis "R3"
    text evidence "R3"
    timestamptz recorded_at "R3"
    uuid recorded_by FK "R3"
  }
  notification_outbox {
    uuid id PK
    uuid school_id FK
    text channel
    text status
  }
```

Rules for the sketch:

1. Guardians are school-scoped rows, not user accounts. A guardian has no login in R3 (a parent portal is a later idea, [README](README.md) section 4).
2. One guardian may be linked to several students of the same school (siblings), so consent is given once per guardian and purpose. A guardian is never matched across schools (ADR-0010 point 7).
3. `phone_e164` is stored in the international format (+255 and nine digits). The Tanzanian numbering format is **General knowledge, not verified in this pass**. Validate it against the TCRA numbering plan before building the SMS check. R1 enforces only the general E.164 shape (BR-037).
4. Phone numbers are personal data of adults and are linked to a child. **R1 already restricts reads** to the roles of FR-STU-007 and excludes numbers from every export and from logs (NFR-PRI-006, AT-141). R3 does not widen that list.
5. Retention follows the student's record ([retention-and-archive.md](../04-data/retention-and-archive.md)). Pseudonymisation of a student removes the guardian link and any guardian with no other child (NFR-PRI-010, T21.85). Deletion on request follows FR-PRV-003.
6. The R3 consent row records purpose, basis, evidence (for example "signed admission form 2028-01-15") and who recorded it. The basis is a **lawyer decision**. Possible bases are consent of the parent, or the school's own legitimate function as controller. The doc does not choose.

### 3.2 Messages

| Message | Trigger | Content rule | Default |
|---------|---------|--------------|---------|
| Absence notice | A stream's attendance is **approved** and the student is marked absent with no reason category `permitted` | "SmartSchool Nundu: <first name of student> was absent from school on <date>. Call the school on <number>." One message per student per day | Off |
| School notice | `head_teacher`, `deputy_head` or `school_admin` sends a notice to a form or the whole school | Plain text, 160 characters, no student names | Off |
| Meeting reminder | Same as a notice, with a date | Same | Off |

Design decisions with reasons:

- **Only approved attendance triggers an absence SMS.** A message sent from an unreviewed draft would state something the school has not confirmed, and the records follow the review rule (BR-004, BR-005, [business-rules.md](../02-requirements/business-rules.md)). The cost is a delay of one review cycle, about half a school day in the normal case.
- **No reason or health information in any SMS.** The message never contains a reason category (FR-PRV-002). "Sick" is not sent.
- **The student's first name only**, not the full name, and never a class list. A phone may be shared, and SMS is not private (children's data, NFR-PRI-008). The lawyer may require less.
- **Opt-out.** A reply "STOP" or a request to the school ends messages. Whether a reply channel is available depends on the gateway (incoming messages cost TZS 100 on the basic tier, [cost-model.md](../08-operations/cost-model.md) section 2.5), so an opt-out by calling the school is the baseline.
- **Quiet hours** from ADR-0013 apply (no messages at night). Absence SMS goes out after approval, not before the evening report time.
- **Cap and switch per school** in `school_settings` (OQ-032). The school pays the gateway bill ([cost-model.md](../08-operations/cost-model.md)).

### 3.3 Flow

```mermaid
sequenceDiagram
  participant T as "Class teacher"
  participant R as "Reviewer (discipline master)"
  participant S as "SmartSchool"
  participant G as "SMS gateway"
  participant P as "Guardian phone"
  T->>S: Submit attendance
  R->>S: Approve
  S->>S: "Find absent students with a verified, not opted-out contact"
  S->>S: "Queue one message per student in the outbox, within the school cap"
  S->>G: Send batch
  G-->>S: Delivery status
  G->>P: SMS
  S->>S: "Log event type and counts, no phone numbers or names"
```

## 4. Cost (from verified and estimated inputs)

Unit price: TZS 20 per outgoing SMS on the basic Africa's Talking tier, TZS 19 on the plus tier (retrieved 2027-01-01, Medium confidence, [cost-model.md](../08-operations/cost-model.md) section 2.5). VAT and sender ID fees are **not verified**.

Estimate for a school of 600 students (an **assumption**, the pilot school's size is not known):

| Assumption | Value |
|------------|-------|
| Absent share per day | 5 percent (assumption, measure in the pilot) |
| School days per month | 20 |
| Absence SMS per month | 600 x 0.05 x 20 = 600 |
| Notices | 4 per month to all guardians, 600 each = 2,400 |

| Scenario | SMS per month | Cost at TZS 20 |
|----------|--------------:|---------------:|
| Absence notices only | 600 | TZS 12,000 (USD 4.3 at 2,800) |
| Absence plus 1 notice per month | 1,200 | TZS 24,000 (USD 8.6) |
| Absence plus 4 notices per month | 3,000 | TZS 60,000 (USD 21.4) |

Compare with the per-school cap of 500 in the cost model. **Parent SMS needs its own cap**, or a higher default, because the numbers are several times higher than the optional staff alerts. The cost goes to the school, so the price list ([commercial-model-and-go-to-market.md](commercial-model-and-go-to-market.md)) shows SMS as a pass-through line.

## 5. Risks and controls

| Risk | Control |
|------|---------|
| Wrong number, message goes to a stranger | Verify the number (a code by SMS at registration, one message), say only the first name, no reason |
| Guardian did not agree | No number is used without a recorded basis. Opt-out honoured at once |
| SMS cost runs away | Cap per school, alert at 70 percent, rate limit ([cost-model.md](../08-operations/cost-model.md) section 7) |
| Children's data exposure through phone lists | Role-limited reads, no list export without watermark (FR-PRV-004) |
| Gateway or sender ID rule blocks delivery | Quote from two gateways before build (OQ-013). Confirm TCRA rules with the lawyer |

## 6. Open items, estimate and gates

| Item | Detail |
|------|--------|
| Lawful basis, consent wording, content limits, TCRA sender registration | **Verify with a lawyer** (OQ-015, OQ-013). No source read in this pass. Confidence: none, do not treat any of it as a fact |
| Who records consent (school at admission) and whether a paper form is enough | OQ-040, decided as the default of the school collecting it on paper at admission, the lawyer confirms the basis (L-10) |
| Estimate (judgment, not measured) | Part A is done in R1 and costs nothing here. Part B rest (verification, consent per purpose, opt-out): 4 to 6 days (was 5 to 8 for the whole of B). Part C: 6 to 10 days plus the R2 gateway work (WP-24, expected 8 days). Total for B rest and C about 10 to 16 days, expected 13, plus WP-24. Not part of the R1 estimate |
| Gate to start | Gate 2 passed, lawyer's written view on OQ-015, a gateway quote, DPIA updated, three schools asking, Stage 1 hosting in force |
| Acceptance tests to add | No SMS from unapproved attendance, no message after opt-out, cap stops sending, log holds no phone numbers, no message to an unverified number. Tenant isolation on guardian tables already exists (AT-124, AT-146) |
