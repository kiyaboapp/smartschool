# Privacy and data protection

Nothing here is legal advice. Tanzanian legal facts carry a source and a confidence level (High, Medium, Low) and anything not read from the Act is marked **verify with a lawyer**. Background: [tanzania-context.md](../01-vision-and-scope/tanzania-context.md) section 5. Requirements: NFR-PRI-001 to NFR-PRI-010, FR-PRV-001 to FR-PRV-004, FR-STU-005 to FR-STU-013, BR-012, BR-018, BR-019, BR-040 to BR-049. Decisions: [ADR-0018](../decisions/0018-student-as-central-entity.md) (student names, guardians and derived measures), [ADR-0019](../decisions/0019-staged-hosting.md) (where real data may live), [ADR-0020](../decisions/0020-breach-notification-policy.md), [ADR-0021](../decisions/0021-operator-and-processor-roles.md).

## 1. Legal anchor (short)

| Fact | Source | Confidence |
|------|--------|------------|
| The Personal Data Protection Act, 2022 (Chapter 44) is regulated by the Personal Data Protection Commission (PDPC) | [PDPC home](https://pdpc.go.tz), retrieved 2027-01-01 | High |
| Controllers and processors register with the Commission before collecting or processing personal data | [PDPC registration](https://pdpc.go.tz/services/registration/), retrieved 2027-01-01 | High |
| The Commission issues permits for transferring personal data out of the country and assesses the destination's protection level. An application states the data types, purpose, destination and recipient, duration and method, and shows legally binding agreements and security measures | [PDPC cross-border permit](https://pdpc.go.tz/services/cross-border-data-transfer-permit/), re-read 2027-01-01 | High |
| The checklist on that page includes: purpose clearly lawful, data minimisation, consent where required, security measures, binding agreement, destination adequacy, risk assessment, breach response, data subject rights | same | High |
| Lawful basis for processing children's data, consent rules, breach notification deadline, penalties, registration fees, whether a school or the operator is controller or processor | Not read from the Act in this project | **Verify with a lawyer** (OQ-004, OQ-006, NFR-PRI-007) |

The design assumes (OQ-004 default, [ADR-0021](../decisions/0021-operator-and-processor-roles.md), **to confirm with a lawyer**): the **school is the controller** of its students, guardians and staff data, **SmartSchool is the operator and a processor**, both register, and a processing agreement binds them (NFR-PRI-004). SmartSchool is a controller only for its own account and billing data. The legal entity name, BRELA number and TIN of SmartSchool are placeholders until the owner supplies them (OQ-043). If the lawyer finds a joint controller role, the notices and agreements change and the data model does not.

## 2. Data inventory

Classes: **P1** staff contact and account data. **P2** child identity and the adults linked to the child (student name parts, sex, admission number, date of birth if held, status history, **guardian name and phone**). **P3** child behaviour (attendance status, absent reasons category, discipline follow-up, derived attendance measures and flags). **P4** staff performance (lesson records, review decisions, explanations, Head comments). **P5** operational (settings, timetable, syllabus, no personal data). **P6** device and security (tokens, sessions, audit).

| Data | Class | Purpose | Who sees it | Retention (provisional) | Minimisation note |
|------|-------|---------|-------------|--------------------------|-------------------|
| Student first, middle and last name, admission number, sex, stream, status | P2 | Roll, attendance, reports, status history | Roles in [roles-and-permissions.md section 7](../02-requirements/roles-and-permissions.md#7-student-data-by-role-and-field). The database gives a role the whole student row or nothing | While enrolled plus the live window, then pseudonymised (section 5) | Date of birth optional, off by default, and readable with the row by every role that reads the row. No photo, no national id (NFR-PRI-002, FR-STU-005) |
| Guardian full name, one phone number, relationship, primary flag, consent or notice form reference and date | P2 | Contact about an absent child (FR-ATT-007), consent record | `school_admin`, `head_teacher`, `deputy_head`, discipline masters, and the class teacher for students on the roll today of the own stream. Never subject teachers, academic masters, storekeeper (FR-STU-007) | While the student is on the roll plus the live window, then deleted with the pseudonymisation (T21.85) | Name and one phone only. The consent reference is a form number, not a scan. No email, address, workplace or national id |
| Student status events (kind, dates, states, other school name, reason) | P2 | History of admission, transfer, promotion, repeat, graduation, discontinuation | `school_admin`, `head_teacher`, `deputy_head`, class teacher of the current stream | Kind and dates kept for counts. Reason and other school name cleared on pseudonymisation (T21.86) | Reason is short free text with an advisory warning against medical detail (BR-012). Audit entry holds kind and states only (T21.46) |
| Derived measures and at-risk flags (rate, streak, weekday pattern, trend) | P3 | Prompt to staff to follow up attendance | Roles that read the marks: deputy, discipline, head (approved marks), class teacher (own stream) | Computed when read, nothing stored, so they end with the marks (BR-018) | A flag is a prompt, not a finding. No illness detail. Punctuality is not measured (BR-047) |
| Flag dismissal (reason, date, who) | P3 | Record that staff looked at a flag | Head, deputy, discipline, class teacher (own stream) | Live window, deleted on pseudonymisation | Reason is free text of 10 to 300 characters, advisory warning against medical detail |
| Thresholds of the measures (11 numbers per school) | P5 | Configure the flags | All staff read, `school_admin` writes | Until the school leaves | No personal data |
| Uploaded roll file | P2 | Import (S-STU-05) | The browser of `school_admin` only | Not stored on the server. Only valid rows are sent | Data minimisation by design |
| Attendance marks (present, truant, permitted, sick) | P3 | Daily attendance, reports | Class teacher (own stream), discipline, deputy head. Head sees approved totals. Absentee names only for listed roles | Current plus two previous academic years, then names removed, aggregates kept (BR-018) | Category only. No free text per mark |
| Absent-student follow-up (contact made, outcome category, next action date) | P3 | Discipline follow-up (R2) | Discipline masters, deputy head | Same | No health detail (FR-PRV-002) |
| Staff name, phone, email, job title, sex | P1 | Accounts, notifications | Name to staff. Phone and email to `school_admin` and the person | While employed, then cleared after retention | Email and phone optional individually |
| Staff attendance (present, late, absent category) | P4 | Follow-up and leave tracking | Discipline, deputy head, head (approved), the person (own) | Current plus two years | Sick is a category only |
| Lesson records, exercises, missed-lesson reason category and note | P4 | Teaching monitoring | Per matrix | Current plus two years | Short notes with an advisory warning on health words |
| Review decisions, reasons, Head comments | P4 | Accountability | Per record visibility | As the record | Length limit, warning against names |
| Documents | P4 | Plans and schemes | Per matrix | Current plus two years ([file-storage.md](file-storage.md)) | No student data expected. Guidance given |
| Announcements, duty conduct reports | P4 or P3 | School operation | Per audience | Current year plus one | Conduct reports hold categories plus free text, no medical detail (FR-ANN-002). Naming students in conduct reports is discouraged in the UI |
| Device tokens | P6 | Push | System | Until sign-out or 60 days idle | |
| Sessions, auth logs | P6 | Security | Identity service | Provider retention (7 days on Pro per pricing page, retrieved 2027-01-01) | |
| Audit log | P6 | Accountability | `school_admin`, `head_teacher` | 5 years (BR-019), provisional | Identifiers only (NFR-PRI-006) |
| Idempotency receipts | P6 | Safe retries | System | 30 days | Response contains ids, no names |

## 3. Principles applied in the design

| Principle | Design measure |
|-----------|----------------|
| Purpose limitation | Every field has a purpose in the [data dictionary](../04-data/data-dictionary.md). A field without a purpose is not added (NFR-PRI-002) |
| Data minimisation | Attendance status is four values. No diagnosis, no photos, no national id. Guardian contact is one name and one phone. Derived measures are computed, not copied, so they create no second copy. Parent SMS is a separate decision and stays off by default (OQ-015) |
| Need to know | Absentee names only for roles in the matrix. Guardian contact, status history and derived measures have narrower role lists than the student row (roles-and-permissions.md section 7). Counts to more roles than names. Head sees approved only |
| Accuracy | Corrections by revision with history. Students' details and guardians are editable by `school_admin` only. Status is never edited, a wrong event is answered by a new event (BR-040) |
| Storage limitation | Retention job and archive rule (section 5). Retention is enforced by code (NFR-PRI-005) |
| Integrity and confidentiality | [security-and-threat-model.md](security-and-threat-model.md) |
| Accountability | Audit log, processing agreement, processor register, yearly review |
| Transparency | Privacy notice at first sign-in and in the footer, in Kiswahili and English. Acceptance recorded (FR-PRV-001). Notice text reviewed by a lawyer (NFR-PRI-008) |

## 4. Children's data

- The system holds names, sex, status history and behaviour records of minors, and the name and phone of their guardians. Students and guardians are not users.
- **Access** is role-scoped and enforced in the database. A subject teacher reads the student rows of the streams where they teach and nothing else about the child: no absentee list, no guardians, no status history, no derived measures. A storekeeper sees no student names.
- **Sick reason handling.** "Sick" is one of four statuses. There is no field for the illness, no note on the mark, and no report that groups by illness. The UI warns when a free-text note (lesson or conduct reports) contains words from a health keyword list (advisory, BR-012). If a teacher needs to tell the discipline master about an illness, it happens outside the system. This also covers the diagnosis risk on announcements, so the announcement editor applies the same advisory check.
- **Sex** is recorded as M or F (BR-016, OQ-005) because official returns use it. This is a known limitation and not a statement about identity.
- **Consent and lawful basis** for processing children's data by the school are the school's duty as controller. The operator provides the notice text and the agreement. The lawful basis and whether parental notices are required are **verify with a lawyer** (NFR-PRI-008).
- **Exports** of names carry a watermark with the user and the date and are logged (FR-PRV-004). Reports with names are not sent by email.
- **Screenshots** cannot be prevented. Training states the rule: no student lists on social messaging.
- **Lawful basis and notice (verify with a lawyer).** The school as controller decides the lawful basis for holding a child's record and for contacting guardians, and informs guardians. The operator supplies the notice text in Kiswahili and English and a place to record the reference and date of the form the school holds (`consent_ref`, `consent_on`). The system stores a reference, not a scan, and does not decide whether consent is needed. Whether consent or another basis applies to children's data under the Act was not read from the Act (NFR-PRI-008).
- **Guardian contact handling.** Only `school_admin` writes it. It is used to contact a family about an absent child (FR-ATT-007), not for marketing, and not for SMS unless a later decision turns parent SMS on (OQ-015). A guardian link is ended, not deleted, while the student is on the roll, and everything goes at pseudonymisation. A guardian shared by siblings stays until the last sibling is pseudonymised.
- **Derived measures and labelling risk.** A flag can label a child wrongly. The screens call it a prompt for staff and never a finding, a teacher can dismiss it with a reason, and the thresholds are the school's own. No flag leaves the system: there is no message to a guardian, no export of flags, and nobody outside the school reads them.
- **Photos, national id, medical data, religion, tribe, disability:** not collected. If disability support is needed in a future release it requires a design review and a legal opinion.
- **Real names only on a paid plan.** Student names and guardian contact are not loaded on a free database plan (BR-049, NFR-PRI-009, [ADR-0019](../decisions/0019-staged-hosting.md)).

## 5. Retention, archive and deletion

Detail of the mechanism: [ADR-0011](../decisions/0011-retention-and-archive.md). Defaults in BR-018 are **provisional** (OQ-006).

| Step | Rule |
|------|------|
| Live | Current and previous two academic years: full detail available to roles |
| Archive at year +3 | A nightly job writes daily attendance summaries (counts per stream, day, sex, status) if not already written, then deletes the per-student marks. The counts stay. Lesson record detail is kept but notes are cleared. Follow-up detail is cleared, summary counts stay |
| Students | Student rows stay while an enrolment exists in a live year. When the last enrolment leaves the live window the student row is **pseudonymised**: the name parts become `Student` and a code, the admission number a hash, the date of birth is cleared, the guardians and their links are deleted, the free text of events and dismissals is cleared, unless the school chooses to keep a register of former students (OQ-006). Table by table: [retention-and-archive.md](../04-data/retention-and-archive.md) |
| Staff | After deactivation, phone and email cleared after the retention period. The name stays in history rows as a label because history must remain readable |
| Audit | 5 years, partition drop |
| Receipts, tokens | 30 days, 60 days |
| Backups | Age out within 35 days (FR-SCH-004). Provider backup retention is 7 days on Pro (backups page, retrieved 2027-01-01), plus any PITR add-on window if bought |
| Exit | On termination the school can export its data and request deletion (FR-SCH-004). Deletion is a documented procedure with an audit entry and a confirmation letter |

A legal hold (dispute) can suspend the archive job for a school. It is a setting set only by the platform administrator with the school's written request and is logged.

## 6. Data subject rights

Procedure summary (full procedure in [data-subject-requests.md](../08-operations/data-subject-requests.md)):

| Right | Mechanism |
|-------|-----------|
| Access | Operator receives the request from the school (controller). A function exports the person's records (staff profile, records authored, or for a student the record, guardians, status events, enrolments, attendance marks and the derived measures computed at that moment) to a reviewed file |
| Correction | The school corrects through normal screens. Approved records are corrected by revision |
| Deletion | Pseudonymise a student or staff member across tables with one function that lists every table touched (for a student it includes the guardians, links, event text and dismissals), writes an audit entry, and reports what was kept and why (for example aggregates and legal records) |
| Objection or restriction | Flag on the student or staff member that removes them from optional processing (push, SMS). Core attendance cannot be switched off by a student |

Response times and what the law requires are **verify with a lawyer**.

## 7. Processors and cross-border transfers

| Party | Data seen | Location | Needed for | Note |
|-------|-----------|----------|------------|------|
| Database and authentication platform (Supabase on AWS) | All school data | Chosen region, none in Tanzania ([ADR-0006](../decisions/0006-hosting-and-data-residency.md)). Free plan for synthetic data only, Pro plan for real data ([ADR-0019](../decisions/0019-staged-hosting.md)) | Core | Permit question is the main open point (OQ-002) |
| Static hosting and CDN (Cloudflare Pages primary, Vercel Hobby only as a non-commercial fallback with synthetic data) | None (public app files). IP addresses of visitors | Global | App delivery | No personal data in the files |
| Object storage for encrypted database dumps (Cloudflare R2) | Encrypted copies of all school data. The provider cannot read them | Provider dependent | Backup ([backup-and-restore.md](../08-operations/backup-and-restore.md)) | Encryption key held by the operator, not by the provider |
| FCM | Device token, generic text | Google infrastructure | Push (R2) | Generic text only |
| SMS gateway | Phone number, generic text | Provider dependent | SMS (R2, optional) | Off by default |
| Email sender | Email address, one-time code | Provider dependent | Resets | Choose a provider that supports TLS and has a processing agreement |
| Error monitoring | Scrubbed technical data, hashed user id | Provider dependent | Operations | Must pass the marker test ([audit-and-logging.md](audit-and-logging.md)) |

The cross-border permit application needs: data types, purpose, destination country and recipient, duration and method, proof of compliance and binding agreements (PDPC page above). The provider's data processing terms and the list of its own sub-processors must be obtained and attached. This is a task for the lawyer and the product owner before real student data is loaded ([ADR-0006](../decisions/0006-hosting-and-data-residency.md)).

## 8. Breach response (NFR-PRI-007)

```mermaid
flowchart TD
    D["Detect: monitoring alert, user report, provider notice"] --> T["Triage within 2 hours: is personal data involved?"]
    T -->|"no"| L["Log as incident, fix, close"]
    T -->|"yes"| C["Contain: revoke keys and sessions, disable accounts, stop exports"]
    C --> A["Assess: which schools, which data classes, how many people, child data?"]
    A --> N["Within 24 h of awareness: notify affected schools (controllers)"]
    N --> R{"Within 48 h, with the lawyer: is notice to the PDPC and to individuals required?"}
    R -->|"yes"| P["Within 72 h (internal standard) or the legal limit if shorter: notify the Commission, and individuals as advised"]
    R -->|"no"| W["Record the reasoning"]
    P --> F["Fix root cause, review, update risk register"]
    W --> F
```

The legal time limit is not stated in the documents read for this project (searched again on 2027-01-01). It must be confirmed by a lawyer before the pilot (NFR-PRI-007). Until then the **internal** standard applies: school within 24 hours, PDPC notice within 72 hours of awareness ([breach-notification-policy.md](../08-operations/breach-notification-policy.md), [ADR-0020](../decisions/0020-breach-notification-policy.md)). The runbook keeps an incident contact list and a template notice. The plan is rehearsed once a year.

## 9. Privacy by design checklist for each release

1. New field has a purpose and a class in the data dictionary.
2. New report states which roles see names.
3. No personal data in URLs, logs, notifications, push or SMS.
4. New processor added to the register, with location and agreement.
5. Retention rule defined for any new table.
6. Lawyer's items re-read for changes in the law.
