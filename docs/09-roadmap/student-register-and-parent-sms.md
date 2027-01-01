# Student register extensions and parent SMS (R3 candidate 2)

**Requirements today:** the roll, enrolment and history exist in R1 and R2 (FR-STU-001 to FR-STU-005, ADR-0010). **Not covered today:** guardian contact data. NFR-PRI-002 forbids "guardian contact" in R1 and R2, and OQ-015 defers parent SMS to R3 after legal review. Goals file: [goals-and-non-goals.md](../01-vision-and-scope/goals-and-non-goals.md) lists the parent portal and parent SMS as R3 candidates.

Source: the SRS v7.0 addendum mentioned parent SMS and a richer student register. It gave no consent design, no cost and no opt-out.

## 1. What this candidate contains

| Part | Content | Personal data added |
|------|---------|---------------------|
| A. Register extensions | Admission record fields the school already keeps on paper: guardian name and relationship, alternate contact, year of admission, previous school, transfer in and out notes | Yes (guardian identity) |
| B. Guardian contact and consent | A guardian phone number per student, the consent or notice basis, opt-out | Yes (phone numbers of adults linked to children) |
| C. Parent SMS | Short messages to a guardian: absence of the student today, a school notice (closing date, meeting) | Yes (sends data about a child to a phone) |

Part A is a small extension. Parts B and C are the risky ones. They can be shipped separately, in the order A, then B with C.

## 2. Dependencies

| Needs | Status |
|-------|--------|
| Students and enrolment | Exists in the draft schema (`students`, `enrolments`) |
| Approved attendance as the only trigger for absence SMS | Exists (approval state, [state-machines.md](../02-requirements/state-machines.md)). Decision below |
| SMS gateway, sender ID, cost cap, delivery status | R2 (FR-NTF-003, WP-24). The outbox table exists (`notification_outbox`). Open: OQ-013 |
| Lawyer opinion on lawful basis, consent from parents for children's data, SMS content rules | **Not yet.** OQ-015 (owner: lawyer). Also [legal-checklist.md](../06-delivery/legal-checklist.md) L-20 for TCRA |
| Update of NFR-PRI-002 and the data inventory ([privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md)) | Needed when this item starts |
| DPIA update ([data-protection-checklist-and-dpia.md](../07-quality/data-protection-checklist-and-dpia.md)) | Needed. Guardian phones are a new risk to individuals |

## 3. Design sketch

### 3.1 Data

```mermaid
erDiagram
  students ||--o{ student_guardians : has
  guardians ||--o{ student_guardians : "is linked to"
  guardians ||--o{ guardian_contacts : "has"
  guardians ||--o{ guardian_consents : "gives"
  guardian_contacts ||--o{ notification_outbox : "receives"
  schools ||--o{ guardians : owns

  guardians {
    uuid id PK
    uuid school_id FK
    text full_name
    text relationship
    timestamptz removed_at
  }
  student_guardians {
    uuid school_id FK
    uuid student_id FK
    uuid guardian_id FK
    boolean is_primary
  }
  guardian_contacts {
    uuid id PK
    uuid school_id FK
    uuid guardian_id FK
    text phone_e164
    timestamptz verified_at
    timestamptz opted_out_at
  }
  guardian_consents {
    uuid id PK
    uuid school_id FK
    uuid guardian_id FK
    text purpose
    text basis
    text evidence
    timestamptz recorded_at
    uuid recorded_by FK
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
2. One guardian may be linked to several students (siblings), so consent is given once per guardian and purpose.
3. `phone_e164` is stored in the international format (+255 and nine digits). The Tanzanian numbering format is **General knowledge, not verified in this pass**. Validate it against the TCRA numbering plan before building the check.
4. Phone numbers are personal data of adults and are linked to a child. They are read only by a narrow role set (proposal: `school_admin` maintains, `class_teacher` reads for their stream, `senior_discipline` and `assistant_discipline` read for follow-up). They are excluded from exports unless needed and from logs (NFR-PRI-006).
5. Retention follows the student's record ([retention-and-archive.md](../04-data/retention-and-archive.md)). When a student leaves, links are ended and contacts are deleted after the retention period, or at once on request (FR-PRV-003).
6. The consent row records purpose, basis, evidence (for example "signed admission form 2028-01-15") and who recorded it. The basis is a **lawyer decision**. Possible bases are consent of the parent, or the school's own legitimate function as controller. The doc does not choose.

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
| Who records consent (school at admission) and whether a paper form is enough | OQ-040 |
| Estimate (judgment, not measured) | Part A: 3 to 5 days. Part B: 5 to 8 days. Part C: 6 to 10 days plus the R2 gateway work (WP-24, expected 8 days). Total for A, B and C about 14 to 23 days, expected 18 |
| Gate to start | Gate 2 passed, lawyer's written view on OQ-015, a gateway quote, DPIA updated, three schools asking |
| Acceptance tests to add | Tenant isolation on guardian tables, no SMS from unapproved attendance, no message after opt-out, cap stops sending, log holds no phone numbers |
