# Data protection checklist and DPIA outline

**This is a working document, not legal advice.** It has two parts: a checklist of privacy duties and their evidence, and the outline of a data protection impact assessment (DPIA) for the processing of school attendance and teaching records, which include personal data of children. Whether the law **requires** a DPIA, and its form, is **not verified** (verify with a lawyer, [legal-checklist.md](../06-delivery/legal-checklist.md) L-15). The outline follows the general structure of an impact assessment and can be adapted to what the PDPC requires. The cross-border permit checklist read on the PDPC page includes a **risk assessment** ([privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md) section 1, High confidence), so a completed DPIA is useful for the permit in any case.

Background: [privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md) (data inventory, principles, retention, processors, breach flow), [data-dictionary.md](../04-data/data-dictionary.md) (privacy class per column), [retention-and-archive.md](../04-data/retention-and-archive.md).

## Part A. Privacy duties checklist

Status: **Designed** means the design or the draft schema contains the control. **Built** is filled in when the build exists. **Legal** means the content depends on the lawyer.

| # | Duty (general principle) | Control | Evidence | Designed | Built | Legal |
|---|--------------------------|---------|----------|----------|-------|-------|
| A1 | Register before processing | Operator registers with the PDPC | Certificate | n/a | | Yes (L-03) |
| A2 | Clear roles: controller and processor | Processing agreement per school | Signed copy | Template to draft | | Yes (L-04, L-06) |
| A3 | Lawful basis and notice, in plain language, in the users' languages | Privacy notice at first sign-in and in the footer, acceptance recorded | S-AUT-03, S-SET-06, AT-059 | Yes | | Yes (L-09, L-10) |
| A4 | Purpose limitation and minimisation | Field register, no diagnosis, no guardian contacts, no photos, no national ID | [data-dictionary.md](../04-data/data-dictionary.md), NFR-PRI-002 | Yes | | Partly |
| A5 | Accuracy | Corrections by revision with history | AT-033, AT-042 | Yes | | No |
| A6 | Storage limitation | Retention job, archive, pseudonymisation | AT-055, T16 | Yes, provisional periods | | Yes (L-11) |
| A7 | Security | Tenant isolation, role matrix, audit, secrets, backups | [security-review-checklist.md](security-review-checklist.md) | Yes | | No |
| A8 | Data subject rights: access, correction, deletion, restriction or objection | Procedure with audit entry | [data-subject-requests.md](../08-operations/data-subject-requests.md), AT-073 | Yes | | Yes (L-13) |
| A9 | Breach handling and notification | Breach flow and rehearsal, internal 72 hour standard | [breach-notification-policy.md](../08-operations/breach-notification-policy.md), [monitoring-and-incidents.md](../08-operations/monitoring-and-incidents.md) | Yes | | Yes, deadline not verified (L-12) |
| A10 | Cross-border transfer rules | Hosting decision, permit if needed | [ADR-0006](../decisions/0006-hosting-and-data-residency.md) | Decision pending | | Yes (L-07) |
| A11 | Processors under contract | Processor register and agreements | [privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md) section 7 | Yes | | Yes (L-08) |
| A12 | Accountability: records and review | Audit log, yearly review, this document | [legal-checklist.md](../06-delivery/legal-checklist.md) L-24 | Yes | | No |
| A13 | Children's data: extra care | Role-scoped access, no student accounts, no medical detail, watermark on exports | NFR-PRI-008, FR-PRV-002, FR-PRV-004 | Yes | | Yes |
| A14 | Privacy by design for each release | Checklist in section 9 of the privacy document | Release checklist | Yes | | No |
| A15 | Staff data | Staff contact data limited to admin and the person. Cleared after retention | T12.27 to T12.29 | Yes | | Partly |
| A16 | Support access | Time-boxed read-only grants, audited | T14, FR-SCH-005 | Yes (R2) | | No |

## Part B. DPIA outline

Fill in **before Gate 1** ([pilot-plan.md](../06-delivery/pilot-plan.md)) and update at each release that changes data or processors.

### B1. Description of the processing

| Item | Content (pre-filled from the design, to be confirmed) |
|------|--------------------------------------------------------|
| Controller | The school (AS-11, OQ-004, verify with a lawyer) |
| Processor | The operator of SmartSchool |
| Purpose | Record daily student attendance and taught lessons, route records to reviewers, follow missed lessons, report to school leaders. Not for marketing, not for profiling, not for sale |
| Data subjects | Students (children of Form I to VI), teachers and other staff. Parents are not data subjects in R1 and R2 (no guardian data, OQ-015) |
| Data | As listed in the inventory: student name, sex, admission number, class and stream, attendance status, absence category, staff contact and role data, lesson records, review decisions and comments, documents, audit identifiers, device tokens. **Not held:** diagnosis, guardian contact, national ID, photo, exact address |
| Volume | Design target 50 schools, 1,500 students and 80 staff per school ([scalability-and-cost.md](../03-architecture/scalability-and-cost.md)). The pilot is one school |
| Recipients | School roles per matrix. Operator support by time-boxed grant only. Sub-processors in the register |
| Transfers | Database on a platform region outside Tanzania unless ADR-0006 decides otherwise. Push token to Google (R2). SMS gateway (R2, optional) |
| Retention | Provisional: current plus two previous academic years for detail, aggregates kept, audit 5 years (BR-018, BR-019, ADR-0011) |
| Technology | Managed PostgreSQL with row level security, static host, Android shell (R2) |

### B2. Necessity and proportionality

| Question | Answer to record |
|----------|------------------|
| Is each data item needed for the purpose? | Yes, see the data dictionary privacy class and purpose columns. Review every new field |
| Could less data do the job? | Attendance is a four-value status. Reasons are categories. Considered and rejected: storing absentees only ([ADR-0010](../decisions/0010-student-and-enrolment-model.md)) |
| Are students informed? | Notice through the school. Lawyer to confirm who informs parents (L-10) |
| How are rights handled? | [data-subject-requests.md](../08-operations/data-subject-requests.md) |
| Is there a safer alternative to the operator hosting? | Self-hosting in Tanzania (ADR-0005 exit plan) is slower and costs more. The decision depends on the lawyer's view on transfers |

### B3. Risks to individuals

Scored with likelihood (1 low to 5 high) and severity for the person (1 to 5). The pre-filled scores are **planning estimates**. Re-score with the lawyer and the pilot school.

| # | Risk to the person | Who | L | S | Score | Existing controls | Residual after controls | Further action |
|---|--------------------|-----|---|---|-------|-------------------|-------------------------|----------------|
| DP-1 | A student's attendance or discipline record is read by someone who should not (another school, another role) | Students | 2 | 4 | 8 | Database isolation, role scope, tests, audit | Low | Penetration test, release rule |
| DP-2 | Leak of attendance lists by export or screenshot, shared on messaging apps | Students | 3 | 3 | 9 | Watermark, audit of exports, training | Medium, cannot be fully prevented | Training, limit exports to needed roles |
| DP-3 | Health information entered in free text ("sick with X") | Students | 3 | 4 | 12 | No field for diagnosis, category only, advisory keyword warning | Medium | Training, periodic review of notes |
| DP-4 | Data kept longer than needed | Students, staff | 3 | 2 | 6 | Retention job, pseudonymisation | Low | Lawyer sets periods |
| DP-5 | Data hosted abroad without the needed permit | All | 3 | 4 | 12 | ADR-0006 gate, synthetic data until decided | Low once gate passes | Lawyer, permit |
| DP-6 | Staff performance data (missed lessons, explanations) used unfairly or seen too widely | Staff | 3 | 3 | 9 | Role matrix, reasons as categories, head sees approved only, audit | Low to medium | Clear school policy on use of reports |
| DP-7 | Lost or shared phone exposes cached roll (R2) | Students | 3 | 3 | 9 | Only own streams cached, purge, sign-out wipe, revocation | Medium | Guidance, remote revoke |
| DP-8 | Breach not detected or notified late | All | 2 | 4 | 8 | Monitoring, incident runbook, rehearsal, internal 72 hour policy ([breach-notification-policy.md](../08-operations/breach-notification-policy.md)) | Low | Legal deadline from lawyer |
| DP-9 | Operator staff misuse of access | All | 2 | 4 | 8 | Grants, audit, key custody, agreement | Low to medium | Background checks, access reviews |
| DP-10 | A student cannot exercise rights, or wrong correction | Students | 2 | 2 | 4 | Procedure, school is the contact | Low | Test the procedure |
| DP-11 | Function creep: later features (parent SMS, fees) use data for new purposes | Students, parents | 2 | 3 | 6 | Roadmap requires new DPIA and lawyer review (OQ-015) | Low | Review before each new purpose |

### B4. Decision and review

| Field | Value |
|-------|-------|
| Residual risk accepted by | Controller (school sponsor) and operator |
| Measures to complete before go-live | From the table and the checklist above |
| DPO or equivalent | Whether one is required is not verified (question 10 in [legal-checklist.md](../06-delivery/legal-checklist.md)) |
| Consultation with the PDPC needed | Not verified |
| Review date | Before each release that adds data, and at least yearly |
| Version and date | |
