# Glossary

English and Swahili terms used in the documents and the UI. Swahili labels are proposed and should be checked with teachers. "Code" is the identifier used in the database and the documents.

## Roles (see [roles-and-permissions.md](../02-requirements/roles-and-permissions.md))

| Code | English | Swahili | Definition |
|------|---------|---------|------------|
| `platform_admin` | Platform Administrator | Msimamizi wa Mfumo | Operator who creates schools. No access to school content. |
| `school_admin` | School Administrator | Msimamizi wa Shule | Manages accounts, roles and structure in one school. |
| `head_teacher` | Head Teacher | Mkuu wa Shule | Leads the school. Comments and closes cases. Last-resort approver. |
| `deputy_head` | Deputy Head Teacher | Makamu Mkuu wa Shule | Sees all records and covers for reviewers. |
| `chief_academic` | Chief Academic Master | Mtaaluma Mkuu | Reviews teaching records and documents. Owns timetable. |
| `assistant_academic` | Assistant Academic Master | Mtaaluma Msaidizi | Prepares lesson data and follow-ups. |
| `senior_discipline` | Senior Discipline Master | Mwalimu Mkuu wa Nidhamu | Reviews student attendance and records staff attendance. |
| `assistant_discipline` | Assistant Discipline Master | Mwalimu Msaidizi wa Nidhamu | Same entry, fallback reviewer. |
| `duty_teacher` | Teacher on Duty | Mwalimu wa Zamu | Posts announcements and the conduct report. |
| `class_teacher` | Class Teacher | Mwalimu wa Darasa | Records attendance for a stream. |
| `subject_teacher` | Subject Teacher | Mwalimu wa Somo | Teaches a subject in a stream. |
| `storekeeper` | Storekeeper | Mtunza Stoo | Records textbook stock. |

## Education and school terms

| English | Swahili | Definition |
|---------|---------|------------|
| Form (I to VI) | Kidato (cha kwanza hadi cha sita) | Secondary year. Forms I to IV are O-level, V to VI are A-level. |
| Ordinary level (O-level) | Kidato cha Kwanza hadi cha Nne | Forms I to IV, ending with CSEE. |
| Advanced level (A-level) | Kidato cha Tano na cha Sita | Forms V and VI, ending with ACSEE. |
| Stream | Mkondo | A group within a form (for example Form II A). |
| Class | Darasa | Used informally for a form or a stream. In the model a class is the form level. |
| Term | Muhula | Part of the academic year. |
| Academic year | Mwaka wa masomo | A calendar year of school. |
| Period | Kipindi | A timetabled teaching slot. |
| Timetable | Ratiba | Weekly table of periods. |
| Scheme of work | Maazimio ya kazi | Plan for a subject over a term. |
| Lesson plan | Andalio la somo | Plan for a single lesson. |
| Topic, subtopic | Mada, mada ndogo | Syllabus units. |
| Exercise | Zoezi | Work given to students after a lesson. |
| Syllabus | Muhtasari wa mtaala, Silabasi | Curriculum content per subject and form. |
| Enrolment | Uandikishaji | A student being on a stream roll for a year. |
| Roll | Orodha ya wanafunzi | The list of students. |
| Guardian | Mlezi | A parent or other adult responsible for a student. Held as contact references, does not sign in. |
| Duty roster | Ratiba ya zamu | Who is on duty when. |
| Holiday | Likizo | A non-school day. |
| NECTA | NECTA, Baraza la Mitihani la Tanzania | National Examinations Council of Tanzania. |
| CSEE, ACSEE, FTNA, PSLE | same | National exams at Form IV, Form VI, Form II and end of primary. |

## Attendance

| English | Swahili | Definition |
|---------|---------|------------|
| Present | Yupo | Student at school. |
| Truant | Mtoro (utoro) | Absent without permission or known reason. |
| Permitted | Ruhusa | Absent with permission. |
| Sick | Mgonjwa | Absent because of illness. Only the category is stored. |
| Attendance | Mahudhurio | Daily presence record. |
| Absentee | Asiyehudhuria | Student who is not present. |
| Student-days | Siku-wanafunzi | Sum over days of students counted. |

## Records and states (see [state-machines.md](../02-requirements/state-machines.md))

| English | Swahili | Definition |
|---------|---------|------------|
| Not entered | Haijajazwa | No record exists for something that should have one. |
| Draft | Rasimu | Saved but not submitted. |
| Pending review | Inasubiri | Submitted and waiting for a reviewer. |
| Submitted | Imewasilishwa | Sent for review. |
| Returned | Imerudishwa | Sent back with a reason. |
| Approved | Imeidhinishwa | Accepted by a reviewer. |
| Taught | Imefundishwa | Lesson given, approved. |
| Not taught | Haikufundishwa | Lesson not given, approved with a reason. |
| Promised | Imeahidiwa | A make-up date is promised. |
| Overdue | Imechelewa | Promised time passed with no report. |
| Compensated | Imefidiwa | Make-up lesson confirmed. |
| Closed | Imefungwa | Case closed with the Head comment. |
| Waived | Imesamehewa | No make-up needed, with reason. |
| Revision | Marekebisho | A correction to an approved record. |
| Override | Kuidhinisha kwa dharura | Last-resort approval by the head. |
| Delegation | Kukasimu | Temporary handover of review powers. |
| Fallback approver | Mkaguzi mbadala | Next reviewer when the first is unavailable. |
| Follow-up, make-up | Ufuatiliaji, kufidia | Tracking and repeating a missed lesson. |
| Evening report | Ripoti ya jioni | Daily list of gaps and open cases. |
| Conduct report | Ripoti ya nidhamu ya shule | Daily report by the teacher on duty. |

## Data and legal

| English | Swahili | Definition |
|---------|---------|------------|
| PDPA | Sheria ya Ulinzi wa Taarifa Binafsi | Personal Data Protection Act, 2022. |
| PDPC | Tume ya Ulinzi wa Taarifa Binafsi | Personal Data Protection Commission. |
| Data controller | Mdhibiti wa taarifa | Decides why and how personal data is processed. In SmartSchool the school, to be confirmed with a lawyer ([ADR-0021](../decisions/0021-operator-and-processor-roles.md)). |
| Data processor | Mchakataji wa taarifa | Processes data for a controller. In SmartSchool the operator, to be confirmed. |
| Operator | Mwendeshaji wa mfumo | SmartSchool, the organisation that runs the system for schools. Its registered company name and number are placeholders. |
| Student record | Rekodi ya mwanafunzi | The central entity: name, sex, admission number, enrolment history, status events, guardian links. Attendance and derived measures attach to it ([ADR-0018](../decisions/0018-student-as-central-entity.md)). |
| Derived measure | Kipimo kinachotokana na data | A per-student figure computed from marks and enrolments, for example attendance rate. Computed, not stored. |
| Awareness (breach) | Wakati wa kujua tukio | The moment the incident lead confirms that personal data may have been exposed. Starts the 24 and 72 hour clocks of [breach-notification-policy.md](../08-operations/breach-notification-policy.md). |
| Tenant | Mpangaji (shule) | One school and its data, isolated from others. |
| RLS | RLS | Row Level Security in the database. |
| Audit log | Kumbukumbu za ukaguzi | Append-only history of sensitive actions. |
| TCRA | TCRA | Tanzania Communications Regulatory Authority. |
| SLA (in this project) | Muda wa juu | Time after which a fallback reviewer becomes eligible. |
