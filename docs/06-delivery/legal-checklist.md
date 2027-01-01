# Legal and compliance checklist

**This is a working checklist, not legal advice.** It lists what must be decided or obtained before real data is processed, what was verified from official sources, and what the lawyer must answer. Background: [tanzania-context.md](../01-vision-and-scope/tanzania-context.md) section 5, [privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md), [NFR-PRI-001 to 008](../02-requirements/non-functional.md), [ADR-0006](../decisions/0006-hosting-and-data-residency.md).

**Verification rule for this file.** A statement is a fact only if it names a source, the date it was read (sandbox clock 2027-01-01, consistent with page timestamps of December 2026) and a confidence level. Everything else is marked **verify with a lawyer**.

## 1. What was verified

| Fact | Source | Confidence |
|------|--------|------------|
| The Personal Data Protection Act, 2022 (Chapter 44) created the Personal Data Protection Commission (PDPC) | [pdpc.go.tz](https://pdpc.go.tz), retrieved 2027-01-01 | High |
| A person shall not collect or process personal data without being registered with the Commission as a data controller or data processor. Registration is online | [PDPC registration page](https://pdpc.go.tz/services/registration/), retrieved 2027-01-01 (content read in an earlier pass, see the note below) | High |
| Documents for registration: public institutions need a TIN certificate. Private organisations need a BRELA certificate, a TIN certificate and an audited financial-year report. NGOs need an NGO registration certificate and a TIN certificate | same | High |
| The Commission issues permits for transferring personal data out of the country, and assesses whether the destination gives comparable protection | [PDPC cross-border page](https://pdpc.go.tz/services/cross-border-data-transfer-permit/), retrieved 2027-01-01 | High |
| A permit application needs: data types, purpose, destination country and recipient, duration and method, proof of compliance and binding agreements | same | High |

Note: in this pass the PDPC pages returned only a page shell to the fetch tool (no readable text), so they could **not** be re-read. The facts above come from the earlier reading recorded in [tanzania-context.md](../01-vision-and-scope/tanzania-context.md). **Re-read the pages when the lawyer starts**, because fees, forms and rules may have changed.

## 2. What could not be verified and why it matters

| Topic | What is needed | Status |
|-------|----------------|--------|
| **Breach notification deadline** to the Commission and to data subjects | The exact time limit, who notifies whom, what the notice must contain | **Not verified.** Attempts to read the Act text and secondary summaries (DLA Piper data protection guide, DataGuidance, dataprotection.africa, a search engine) returned no readable content or errors on 2027-01-01. Confidence: none. **Verify with a lawyer.** Retried on 2027-01-01 with the same outcome (PDPC home and cross-border pages read, no breach rule found, Act text not reachable). Until then the incident plan uses an **internal** standard: notify the affected school within 24 hours of awareness, decide on notice within 48 hours, and send the Commission notice within 72 hours. 72 hours is a common figure in data protection laws elsewhere. This is a **planning default, not a legal fact** ([breach-notification-policy.md](../08-operations/breach-notification-policy.md), [ADR-0020](../decisions/0020-breach-notification-policy.md)) |
| Registration fee, renewal, processing time | Cost and lead time for the operator and (if needed) for each school | Not verified. Ask |
| Whether the school (controller) must also register, and whether the operator (processor) registers separately | Registration scope (OQ-004) | Not verified |
| Lawful basis for processing children's data and parental information duties | Notice wording, consent or other basis (NFR-PRI-008) | Not verified |
| Retention periods for attendance and academic records | Statutory minimums and maximums (OQ-006, BR-018) | Not verified |
| Response times for data subject requests | Deadlines for access, correction, deletion ([data-subject-requests.md](../08-operations/data-subject-requests.md)) | Not verified |
| SMS rules of the communications regulator (TCRA): sender names, registration, consent, opt-out | Needed before FR-NTF-003 (OQ-013) | Not verified |
| Penalties | Risk appetite | Not verified |
| Any pilot exception | Whether a pilot with real student data can start before registration (OQ-001) | Not verified. Default: no, register first |

## 3. Checklist

Status values: **Open**, **In progress**, **Done**. Every item starts **Open**. Gate 1 in [pilot-plan.md](pilot-plan.md) needs all items marked **G1** to be Done.

| # | Item | Owner | Needed for | Evidence | Status |
|---|------|-------|-----------|----------|--------|
| L-01 | Engage a Tanzanian data protection lawyer. Give them this file, [privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md) and ADR-0006 | Product owner | G1 | Engagement letter | Open |
| L-02 | Decide the **legal operator** (company or person who runs SmartSchool) (the owner named **SmartSchool** as operator on 2027-01-01, but the registered company name, BRELA number and TIN are placeholders, never invented) and whether it can meet the registration documents (TIN, BRELA, audited report for a private organisation) | Product owner | G1 | Decision record | Open |
| L-03 | Register the operator with the PDPC as data processor (and controller if the lawyer says so, for example for account data of the operator's own staff) | Product owner, lawyer | G1 | Certificate (NFR-PRI-001) | Open |
| L-04 | Lawyer states whether each **school** must register as controller, and whether the operator may help schools do it | Lawyer | G1 | Written note (OQ-004) | Open |
| L-05 | Lawyer's written view on a pilot before registration completes | Lawyer | G1 | Note (OQ-001). Default: register first | Open |
| L-06 | Processing agreement between school (controller) and operator (processor): purposes, data types, retention, security, sub-processors, breach notice, return and deletion, audit rights | Lawyer | G1 | Signed copy (NFR-PRI-004) | Open |
| L-07 | Hosting decision and transfer (staged plan in [ADR-0019](../decisions/0019-staged-hosting.md)): list Supabase, AWS, Cloudflare (Pages, R2) sub-processor terms, decide region, apply for the **cross-border transfer permit** if data leaves Tanzania, or choose an in-country host | Product owner, lawyer | G1 | ADR-0006 becomes Accepted, permit or written reason why none is needed (OQ-002, NFR-PRI-003) | Open |
| L-08 | Processor terms from each sub-processor: database platform, static host, FCM (R2), SMS gateway (R2), email sender, error monitoring. Record location and agreement in the processor register | Product owner | G1 for database, email and monitoring. R2 for the rest | Register ([privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md) section 7) | Open |
| L-09 | Privacy notice (staff and students) in Kiswahili and English, in plain words, reviewed by the lawyer. Text shown at S-AUT-03 and S-SET-06 (FR-PRV-001) | Product owner, lawyer | G1 | Reviewed text | Open |
| L-10 | Children's data: how the school informs parents and guardians, what basis applies, whether a parental notice template is needed (NFR-PRI-008) | Lawyer | G1 | Note and template | Open |
| L-11 | Retention periods (OQ-006, ADR-0011, BR-018). Until confirmed the provisional periods go into the agreement as provisional | Lawyer | G1 (provisional), final before second school | Agreement clause | Open |
| L-12 | Breach notification deadline and content (section 2). Confirm or replace the internal 72 hour standard in [breach-notification-policy.md](../08-operations/breach-notification-policy.md) and fill in [monitoring-and-incidents.md](../08-operations/monitoring-and-incidents.md) with the verified deadline | Lawyer | G1 | Note | Open |
| L-13 | Data subject request handling and response times ([data-subject-requests.md](../08-operations/data-subject-requests.md)) | Lawyer | G1 | Note | Open |
| L-14 | Data minimisation review: confirm the field register has no diagnosis, national ID or photos, that guardian contact is only a name and one phone, and that the date of birth is optional (NFR-PRI-002) | Product owner | G1 | Data dictionary review | Open |
| L-15 | Data protection impact assessment: fill in the outline ([data-protection-checklist-and-dpia.md](../07-quality/data-protection-checklist-and-dpia.md)) and ask the lawyer whether the law requires one | Product owner, lawyer | G1 | Completed DPIA | Open |
| L-16 | Pilot agreement with the school: scope, duration, free of charge, stop rule, data return ([pilot-plan.md](pilot-plan.md)) | Product owner | G1 | Signed copy | Open |
| L-17 | Terms of service and acceptable use for users (no shared accounts, no medical detail) | Lawyer | Before second school | Document | Open |
| L-18 | Service agreement with price, support hours, availability target, liability limit, term and termination, export and deletion (FR-SCH-004) | Lawyer | Before first paying school | Document | Open |
| L-19 | Ministry and district forms or systems that the school must still use (OQ-016) | Head teacher | Before stage C | Note | Open |
| L-20 | SMS: TCRA rules, sender ID registration, consent and opt-out, gateway contract (OQ-013) | Lawyer, product owner | Before FR-NTF-003 is switched on for any school | Note | Open |
| L-21 | Tax and invoicing for a paid service (VAT, withholding, receipts, currency) | Accountant | Before first paying school | Note. Not researched in these docs | Open |
| L-22 | Intellectual property: ownership of the code, licence of dependencies, ownership of school data (school owns, operator processes) | Lawyer | Before second school | Clause | Open |
| L-23 | Insurance and liability cover (cyber, professional) | Product owner | Before first paying school | Quote. Not researched | Open |
| L-24 | Annual review: re-read law and PDPC pages, re-confirm registration validity and renewal dates | Product owner | Yearly | Dated note | Open |

## 4. Questions for the lawyer (send as one list)

1. Is the operator a data **processor**, a **controller**, or both, for: student attendance and lesson data, staff accounts, audit logs, support records? Which registrations follow?
2. Can the operator register as a private company, and what is the current fee, renewal period and lead time?
3. May a pilot with real student names start before registration completes, and under what written conditions (OQ-001)?
4. Does hosting the database on a platform in Europe or Asia Pacific need a cross-border transfer **permit**, and what would the application contain and how long would it take (OQ-002)? Is a standard contract enough, or is a permit per destination required?
5. What is the deadline and form of notice of a personal data breach to the Commission, to the controller and to data subjects?
6. What basis and notice are needed for children's data, for the contact details of guardians, and for attendance-derived flags about a child, and who must inform parents: the school or the operator? Is a consent form required, or is a notice enough?
7. What retention periods apply to attendance registers and teaching records (OQ-006)? Is pseudonymisation of former students acceptable?
8. What are the rights of data subjects, and the deadline to answer a request?
9. What SMS rules (sender ID, consent, opt-out) apply to school notices (OQ-013)?
10. Does the law require a data protection impact assessment or a data protection officer for this processing?
11. What liability limit can the service agreement contain?

## 5. Controls already designed that support compliance

| Control | Where |
|---------|-------|
| Tenant isolation in the database, tested | [ADR-0007](../decisions/0007-tenant-isolation.md), [rls-tests.sql](../04-data/rls-tests.sql) |
| No diagnosis field, guardian contact limited to a name and one phone with role limits, category reasons only | FR-PRV-002, FR-STU-005, FR-STU-006, FR-STU-007, [roles-and-permissions.md](../02-requirements/roles-and-permissions.md) section 7, [data-dictionary.md](../04-data/data-dictionary.md) |
| Student status history, derived flags computed not stored, no flag sent out | ADR-0018, BR-040 to BR-046, [derived-student-measures.md](../04-data/derived-student-measures.md) |
| No real student names on a free database plan | NFR-PRI-009, BR-049, [ADR-0019](../decisions/0019-staged-hosting.md) |
| Audit log of identifiers only | [audit-and-logging.md](../03-architecture/audit-and-logging.md) |
| Retention and archive job | [retention-and-archive.md](../04-data/retention-and-archive.md), ADR-0011 |
| Data subject request procedure | [data-subject-requests.md](../08-operations/data-subject-requests.md) |
| Support access by time-boxed grant | FR-SCH-005 (R2) |
| Export and deletion on exit | FR-SCH-004, [school-lifecycle.md](../08-operations/school-lifecycle.md) |
