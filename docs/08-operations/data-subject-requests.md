# Data subject requests

How a request about a person's own data is received, checked, carried out and recorded. Requirements: FR-PRV-003 (procedure with an audit entry), FR-PRV-004, NFR-PRI-004, NFR-PRI-005. Design: [privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md) section 6, [retention-and-archive.md](../04-data/retention-and-archive.md) section 4.

**Legal status: not verified.** The rights a person has, the **deadline to answer**, the grounds to refuse and the form of a request under the Personal Data Protection Act, 2022 were **not read** from the Act in this project. Every response time below is an **internal planning target**, not a legal fact. **Verify with a lawyer** ([legal-checklist.md](../06-delivery/legal-checklist.md) L-13). The PDPC page on cross-border transfers lists data subject rights among its checklist items (High confidence, read earlier), so the rights exist in some form.

## 1. Who does what

| Party | Role |
|-------|------|
| The person (student, parent or guardian of a student, teacher, other staff) | Asks |
| The school (controller, AS-11) | Receives the request, checks the person's identity and standing, decides |
| The operator (processor) | Carries out the technical steps on the school's written instruction, and helps with the answer |
| The lawyer | Advises on refusals, deadlines and unclear cases |

The operator is SmartSchool ([ADR-0021](../decisions/0021-operator-and-processor-roles.md), roles to confirm). A personal data breach that affects a request or a person follows [breach-notification-policy.md](breach-notification-policy.md) (school told within 24 hours, notice within 72 hours, internal standard). A request sent to the operator directly is passed to the school within 2 working days, unless the person is a staff member of the operator or the law says otherwise (lawyer).

## 2. Request types

| Type | Meaning | Mechanism |
|------|---------|-----------|
| Access | Which data is held about me or my child | Export of the person's records (function, reviewed file) |
| Correction | Fix wrong data | Normal screens. An approved record is corrected by revision with history (BR-009) |
| Deletion | Remove data | Pseudonymise across tables, with limits (section 5) |
| Restriction or objection | Stop optional processing | Flag removes the person from optional processing (push, SMS). Core attendance cannot be switched off by a student |
| Portability | Receive data in a usable format | Same as access, in CSV. Whether the law grants this right is not verified |

## 3. Steps

```mermaid
flowchart TD
    A["Request received by the school or the operator"] --> B["Log it: date, channel, type, no details of the data"]
    B --> C["School checks identity and standing: staff member, or parent or guardian of the student"]
    C -->|"cannot confirm"| D["Ask for more proof, or refuse with reason"]
    C -->|"confirmed"| E["Lawyer if the case is unclear, or a legal hold or dispute exists"]
    E --> F["School gives written instruction to the operator"]
    F --> G["Operator performs: export, correction support, or pseudonymise"]
    G --> H["Second person checks the result"]
    H --> I["Answer to the person, in plain language"]
    I --> J["Close the log. Audit entry holds request ID and action, no names"]
```

| Step | Detail | Target (internal) |
|------|--------|--------------------|
| Receive and log | Request register kept by the school, copy of the ID and type held by the operator. The register holds a request ID, dates, type and outcome, **not** the data | Same day |
| Identity check | A staff member: the school knows them. A student: the request must come from the parent or guardian. The school can compare the person with the guardian recorded for the student (name, phone, relationship, consent form reference, FR-STU-006), but a match on the system is not proof. How the school checks parenthood is its own process and a lawyer question | 5 working days |
| Instruction | Written (message or email) from the school's `school_admin` or `head_teacher` | |
| Execution | Section 4 to 6 | 10 working days after instruction |
| Check | A second person verifies the output before it leaves | |
| Answer | Sent by the school, or by the operator on its behalf | Total target 30 days from receipt (**planning default only**) |
| Record | Request register, audit entry with the request ID | |

## 4. Access

1. The operator runs the export function for the **person** (student or staff member), within the school only. It lists: profile and contact (staff), for a student the roll entry with name parts, sex, status and date of birth if held, the enrolment history with form and term, the status events with dates, reasons and other school names, the guardians linked to the student, the attendance marks and statuses by date, the derived measures **computed at the moment of the export** (they are not stored, so the export is the only copy, and it states that flags are prompts for staff), the flag dismissals, follow-up entries about the person, records authored (staff), announcements and notifications addressed to the person, consent acceptances. For a guardian who asks about their own data: the guardian record and the list of linked students by name only.
2. It does **not** include other people's data: a class list shows only the requested student. Reviewer comments about a teacher (for example a return reason) are included for the teacher, with the reviewer's name only if the lawyer says so.
3. The file is reviewed by a second person, watermarked with the request ID and date, delivered through a signed link or in person, and deleted from the operator's side after the link expires.
4. An audit entry records the event with identifiers only (no names).

**Gap.** The access export function is **not** in the draft schema ([04-data README](../04-data/README.md) lists what is not built). It is part of WP-26 ([estimates.md](../06-delivery/estimates.md)). Until it exists, the operator runs a reviewed query under the two-person rule.

## 5. Deletion and pseudonymisation

| Data | Action | Kept and why |
|------|--------|--------------|
| Student profile | `pseudonymise_student`: first name becomes `Student`, middle name is removed, last name becomes a code (so the full name is `Student <code>`), admission number becomes a hash, date of birth is cleared | A code row so that historic aggregates remain valid |
| Guardians of the student | The links are deleted, and a guardian linked to no other student is deleted (T21.85). A guardian who also has another child in the school stays until that child is pseudonymised | Nothing. The school keeps the paper consent form in its own files |
| Status events | Kind and dates stay. The reason and the other school name are cleared (T21.86) | Counts of transfers and graduations |
| Flag dismissals and derived measures | Dismissals are deleted (free text). Measures are not stored and need no deletion. They cannot be computed once the marks are gone | Nothing |
| Attendance marks | Already deleted after the live window. Within the window, marks are kept unless the lawyer says the school must delete | The school's record duty (OQ-006) |
| Attendance summaries | Kept. They hold counts only | Aggregates are not personal data if no one can be identified (lawyer to confirm) |
| Free text that might name the student (announcements, conduct reports, notes) | Search and clear text that names the student | |
| Follow-up entries about the student | Cleared of detail, counts kept | |
| Staff profile | Deactivate, then clear phone and email after the retention period. The name stays as a label in history rows because history must stay readable | Legal and school record duty |
| Audit log | Not edited. It holds identifiers only, so it contains no names to remove | Append-only by design (ADR-0015) |
| Backups | Age out within 35 days. The person is told this | FR-SCH-004 |

**Refusal cases** (lawyer decides): the school must keep the record by law, a legal hold exists, the request is not from an entitled person. A refusal is written, with the reason and the right to complain, and recorded.

## 6. Correction

The school corrects through normal screens. Student name parts, sex, date of birth or admission number, and guardian name or phone, by `school_admin` (S-STU-03). A wrong status is not edited: the school records the event that corrects it, for example a readmission after a mistaken transfer out (S-STU-04). A typo in the reason of an event cannot be corrected today (a known gap, [state-machines.md section 7](../02-requirements/state-machines.md#7-student-status)). Attendance status after approval by a correction revision with a reason, reviewed like any revision (FR-ATT-010). The operator helps only when the screens cannot do it, with a second person watching. The previous approved figures stay in history.

## 7. Restriction or objection

A flag on the student or staff member removes them from optional processing. In R1 and R2 this means no push or SMS to that person. A guardian can ask that their phone number is not used: `school_admin` ends the link (`ended_on`) or removes the number, and the discipline masters then have nothing to call. The at-risk flags are never sent to anyone, so there is nothing to switch off there. The record of attendance itself cannot be switched off by the student. Reports that the school must produce still include the person.

## 8. Data subject request record

| Field | Content |
|-------|---------|
| Request ID | |
| Received on, by | |
| Type | Access, correction, deletion, restriction, portability |
| Subject (role only, for example "student, Form II") | No name in the operator's copy |
| Identity check result | |
| Instruction date and by whom | |
| Action taken, by whom, checked by whom | |
| Answer sent on | |
| Refusal reason, if any | |
| Lawyer consulted | Yes or no |

## 9. Staff requests about the operator's own data

Accounts and audit data about staff users are personal data too. A staff member can read their own profile (S-SET-01) and the audit entries about their own actions through `school_admin` or `head_teacher` (S-AUD-01). The same procedure applies.

## 10. Testing the procedure

Before the pilot, run one dry request on the demo school: one access, one correction, one deletion. Check that the audit entry has no name, the export has only the person's data, and pseudonymised records still appear in aggregates. Add the test to the catalogue (AT-073).
