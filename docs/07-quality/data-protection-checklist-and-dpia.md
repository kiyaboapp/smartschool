# Data protection checklist and DPIA outline

**This is a working document, not legal advice.** It has two parts: a checklist of privacy duties and their evidence, and the outline of a data protection impact assessment (DPIA) for the processing of school attendance, student register and teaching records, which include the names of children, the contact details of their guardians, and figures derived from attendance. Version of 2027-01-01 (sandbox clock): rewritten for [ADR-0018](../decisions/0018-student-as-central-entity.md), which made the student the central entity. Whether the law **requires** a DPIA, and its form, is **not verified** (verify with a lawyer, [legal-checklist.md](../06-delivery/legal-checklist.md) L-15). The outline follows the general structure of an impact assessment and can be adapted to what the PDPC requires. The cross-border permit checklist read on the PDPC page includes a **risk assessment** ([privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md) section 1, High confidence), so a completed DPIA is useful for the permit in any case.

Background: [privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md) (data inventory, principles, retention, processors, breach flow), [data-dictionary.md](../04-data/data-dictionary.md) (privacy class per column), [retention-and-archive.md](../04-data/retention-and-archive.md).

## Part A. Privacy duties checklist

Status: **Designed** means the design or the draft schema contains the control. **Built** is filled in when the build exists. **Legal** means the content depends on the lawyer.

| # | Duty (general principle) | Control | Evidence | Designed | Built | Legal |
|---|--------------------------|---------|----------|----------|-------|-------|
| A1 | Register before processing | Operator registers with the PDPC | Certificate | n/a | | Yes (L-03) |
| A2 | Clear roles: controller and processor | School is the controller, SmartSchool the operator and processor, processing agreement per school ([ADR-0021](../decisions/0021-operator-and-processor-roles.md), **confirm with a lawyer**) | Signed copy | Template to draft | | Yes (L-04, L-06) |
| A3 | Lawful basis and notice, in plain language, in the users' languages | Privacy notice at first sign-in and in the footer, acceptance recorded | S-AUT-03, S-SET-06, AT-059 | Yes | | Yes (L-09, L-10) |
| A4 | Purpose limitation and minimisation | Field register. No diagnosis, no photos, no national ID. Guardian contact limited to a name and one phone. Date of birth optional and off by default | [data-dictionary.md](../04-data/data-dictionary.md), NFR-PRI-002 | Yes | | Partly |
| A5 | Accuracy | Corrections by revision with history | AT-033, AT-042 | Yes | | No |
| A6 | Storage limitation | Retention job, archive, pseudonymisation | AT-055, T16 | Yes, provisional periods | | Yes (L-11) |
| A7 | Security | Tenant isolation, role matrix, audit, secrets, backups | [security-review-checklist.md](security-review-checklist.md) | Yes | | No |
| A8 | Data subject rights: access, correction, deletion, restriction or objection | Procedure with audit entry | [data-subject-requests.md](../08-operations/data-subject-requests.md), AT-073 | Yes | | Yes (L-13) |
| A9 | Breach handling and notification | Breach flow and rehearsal, internal 72 hour standard | [breach-notification-policy.md](../08-operations/breach-notification-policy.md), [monitoring-and-incidents.md](../08-operations/monitoring-and-incidents.md) | Yes | | Yes, deadline not verified (L-12) |
| A10 | Cross-border transfer rules | Hosting decision, permit if needed. Real names only from Stage 1, after the gate ([ADR-0019](../decisions/0019-staged-hosting.md)) | [ADR-0006](../decisions/0006-hosting-and-data-residency.md), NFR-PRI-009 | Decision pending | | Yes (L-07) |
| A11 | Processors under contract | Processor register and agreements | [privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md) section 7 | Yes | | Yes (L-08) |
| A12 | Accountability: records and review | Audit log, yearly review, this document | [legal-checklist.md](../06-delivery/legal-checklist.md) L-24 | Yes | | No |
| A13 | Children's data: extra care | Role-scoped access by field, no student accounts, no medical detail, watermark on exports, flags are prompts | NFR-PRI-008, FR-PRV-002, FR-PRV-004, [roles-and-permissions.md](../02-requirements/roles-and-permissions.md) section 7 | Yes | | Yes |
| A14 | Privacy by design for each release | Checklist in section 9 of the privacy document | Release checklist | Yes | | No |
| A15 | Staff data | Staff contact data limited to admin and the person. Cleared after retention | T12.27 to T12.29 | Yes | | Partly |
| A16 | Support access | Time-boxed read-only grants, audited. Grants can never name student, guardian or marks tables | T14, T21.81, FR-SCH-005 | Yes (R2) | | No |
| A17 | Guardian contact: lawful use, notice and consent reference | Only `school_admin` writes. Read by listed roles only. The school holds the paper form, the system holds its reference and date. Deleted with the student record | T21.12 to T21.25, T21.85, FR-STU-006, FR-STU-007, AT-123 to AT-125, AT-141 | Yes | | Yes (L-09, L-10, basis for children's data not read from the Act) |
| A18 | Derived data about a child (flags) | Computed, not stored. Prompt for staff. Dismissal with a reason. Thresholds set by the school | T21.49 to T21.80, T21.91 to T21.97, BR-043 to BR-046, AT-132 to AT-139 | Yes | | Partly (profiling rules not read from the Act) |
| A19 | Where real data may live | No real names on a free database plan. Gate before Stage 1. Daily encrypted dump to R2 | NFR-PRI-009, NFR-AVA-006, NFR-AVA-007, [hosting-and-costs.md](../03-architecture/hosting-and-costs.md) | Yes | | Yes (L-07) |
| A20 | Retention of student identity after leaving | Pseudonymisation of the student, deletion of guardians, clearing of free text | T16.9, T21.85, T21.86, AT-055, AT-140 | Yes, provisional periods | | Yes (L-11) |

## Part B. DPIA outline

Fill in **before Gate 1** ([pilot-plan.md](../06-delivery/pilot-plan.md)) and update at each release that changes data or processors.

### B1. Description of the processing

| Item | Content (pre-filled from the design, to be confirmed) |
|------|--------------------------------------------------------|
| Controller | The school, for its students, guardians and staff (AS-11, OQ-004, verify with a lawyer). SmartSchool is the controller of its own account and billing data only |
| Processor | SmartSchool as operator. Legal entity name, BRELA number and TIN are placeholders until the owner supplies them (OQ-043, [ADR-0021](../decisions/0021-operator-and-processor-roles.md)) |
| Purpose | Keep the student register and its history, record daily student attendance and taught lessons, route records to reviewers, follow missed lessons, show staff which students may need attention (prompts computed from approved attendance), contact guardians of absent students, report to school leaders. Not for marketing, not for sale, and no automated decision about a child: a person decides what to do with a flag |
| Data subjects | Students (children of Form I to VI), their guardians (name and one phone number), teachers and other staff. Guardians and students are not users of the system |
| Data | As listed in the inventory: student first, middle and last name, sex, admission number, optional date of birth, class and stream, status history (admission, transfer, promotion, repeat, graduation, discontinuation, with a short reason), guardian name, phone, relationship and consent form reference, attendance status, absence category, derived measures (computed, not stored), flag dismissals, staff contact and role data, lesson records, review decisions and comments, documents, audit identifiers, device tokens. **Not held:** diagnosis, national ID, photo, exact address, guardian email or workplace, punctuality of students |
| Volume | Design target 50 schools, 1,500 students and 80 staff per school ([scalability-and-cost.md](../03-architecture/scalability-and-cost.md)), so up to 75,000 student records and about as many guardian records. Up to 250 mark rows per student per year (NFR-SCL-003). The pilot is one school |
| Recipients | School roles per [roles-and-permissions.md section 7](../02-requirements/roles-and-permissions.md#7-student-data-by-role-and-field). Operator support by time-boxed grant only, never to student or guardian data. Sub-processors in the register |
| Transfers | Database on a platform region outside Tanzania unless ADR-0006 decides otherwise (Supabase has no African region). Encrypted dumps to Cloudflare R2. Push token to Google (R2). SMS gateway (R2, optional, off by default). Real student data moves to a host only from Stage 1 ([ADR-0019](../decisions/0019-staged-hosting.md)) |
| Retention | Provisional: current plus two previous academic years for detail, aggregates kept, audit 5 years (BR-018, BR-019, ADR-0011). After the live window the student is pseudonymised and the guardians deleted ([retention-and-archive.md](../04-data/retention-and-archive.md)) |
| Technology | Managed PostgreSQL with row level security, static host, Android shell (R2) |

### B2. Necessity and proportionality

| Question | Answer to record |
|----------|------------------|
| Is each data item needed for the purpose? | Yes, see the data dictionary privacy class and purpose columns. Review every new field |
| Could less data do the job? | Attendance is a four-value status. Reasons are categories. Considered and rejected: storing absentees only ([ADR-0010](../decisions/0010-student-and-enrolment-model.md)). Names are needed to mark the right child (ADR-0018). Guardian contact is limited to a name and one phone, because a second number or an email adds risk without a need the owner stated. Derived measures are computed, not stored, so no second copy exists |
| Why are names stored at all? | The owner decided on 2027-01-01 that the system keeps full student tracking (ADR-0018). Without names a class teacher cannot mark a child present or absent, and a school cannot follow a child over years |
| Lawful basis for guardian contact and for derived flags | Not read from the Act. The school decides as controller. The system records a reference to the school's form and date. **Verify with a lawyer** before Stage 1 |
| Are students and guardians informed? | Notice through the school, in Kiswahili and English, with the form reference recorded per guardian. Lawyer to confirm who informs parents and what the form must say (L-10) |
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
| DP-11 | Function creep: later features (parent SMS, fees) use data for new purposes | Students, guardians | 2 | 3 | 6 | Roadmap requires new DPIA and lawyer review (OQ-015). Guardian contact is not used for SMS today | Low | Review before each new purpose |
| DP-12 | The whole student roll of a school is taken by a stolen account, an insider or a careless export | Students, guardians | 2 | 4 | 8 | Role list per field, two-factor for leadership and `school_admin`, watermarked and audited exports, no guardian phone in exports, paged lists ([security-and-threat-model.md](../03-architecture/security-and-threat-model.md) I12) | Medium: a valid leader session reads all names, reads are not logged | Decide on audit of reads (threat model gap), training |
| DP-13 | Guardian name and phone used for a private purpose, or reach a person who should not have them | Guardians, students | 2 | 4 | 8 | Read only by listed roles. Class teacher loses access when the student leaves the roll. Only `school_admin` writes. Deleted at pseudonymisation (T21.12 to T21.18, T21.34, T21.85). Threat I13 | Medium: reading is not logged per row, a number can be copied by hand | Staff notice, consider read audit |
| DP-14 | A derived flag labels a child wrongly (truant, at risk) and the label follows the child | Students | 3 | 3 | 9 | Flag is a prompt, not a finding. Computed from approved marks only. Dismissal with a reason. Only active students. Thresholds set by the school. Nothing sent to guardians | Low to medium. Staff may still treat a flag as a verdict | Training text, pilot review of thresholds, no export of flags |
| DP-15 | Real names loaded on a free database plan that pauses or has no backup, so the records are lost or exposed | Students, guardians | 3 | 4 | 12 | Stage gate: real data only on the paid plan with daily backups. Own daily encrypted dump. Restore drill each term (NFR-PRI-009, NFR-AVA-005 to NFR-AVA-007, [ADR-0019](../decisions/0019-staged-hosting.md)) | Low if the gate holds. The gate is a human step | Gate checklist signed before the first real import |
| DP-16 | Guardians are not told, or the school has no lawful basis to hold their phone numbers | Guardians | 3 | 3 | 9 | Consent or notice reference and date recorded per guardian. Notice text in two languages. School is the controller (FR-STU-006) | Medium until the lawyer confirms the basis | Lawyer (L-09, L-10) before Stage 1 |
| DP-17 | Names of former students kept for ever, or a deleted child still found in backups | Students | 2 | 3 | 6 | Pseudonymisation after the live window. Backups age out within 35 days (FR-SCH-004) | Low | Lawyer sets the periods (OQ-006) |
| DP-18 | A roll import file with children's names stays on a laptop or in a chat | Students, guardians | 3 | 3 | 9 | The file is parsed in the browser and not stored on the server. Training rule to delete it. Threat I16 | Medium, the school's own copy is outside the system | Training, school policy |

### B4. Decision and review

| Field | Value |
|-------|-------|
| Residual risk accepted by | Controller (school sponsor) and operator. **Not accepted yet.** The highest residual risks are DP-12, DP-13 and DP-16 |
| Measures to complete before go-live | From the table and the checklist above. Before the first real student record: lawyer's note on roles, basis for children's data and guardian contact, and breach deadline (A2, A9, A17), the cross-border gate (A10, A19), a processing agreement, PDPC registration, and a passed restore drill |
| DPO or equivalent | Whether one is required is not verified (question 10 in [legal-checklist.md](../06-delivery/legal-checklist.md)) |
| Consultation with the PDPC needed | Not verified |
| Review date | Before each release that adds data, and at least yearly |
| Version and date | |
