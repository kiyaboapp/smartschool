# Goals and non-goals

## Goals

| ID | Goal | Measure | Release |
|----|------|---------|---------|
| G-01 | Daily student attendance per stream, reviewed and reported | Records reviewed within SLA, reports available same day | R1 |
| G-02 | Lesson records per timetable period, reviewed by the academic office | 95 percent of periods with a record within a school day | R1 |
| G-03 | Missed lessons tracked from record to confirmed make-up and head comment | Every missed lesson has a case, overdue cases visible | R1 |
| G-04 | Correct separation of entry and review, with fallback that never stalls | No item older than the SLA without an eligible reviewer | R1 |
| G-05 | A structure that fits Tanzanian schools: academic year, terms, forms, streams, student roll | Model supports rollover and promotion | R1 to R2 |
| G-06 | Usable on cheap Android phones and poor networks | NFR-PER targets met on the test device | R1 to R2 |
| G-07 | Kiswahili and English throughout | NFR-USE-001 | R1 |
| G-08 | Compliance with Tanzanian data protection law | Registration, processing agreement, retention job in place before production | R1 to R2 |
| G-09 | Schools can trust and leave the system | Tenant isolation tests pass, export and deletion exist | R1 to R2 |
| G-10 | Low cost to run per school | Cost model with verified prices | R1 |
| G-11 | The student is the central entity: names, enrolment history, status events, guardian links and derived per-student measures, for Tanzanian schools only (owner decision 2027-01-01, [ADR-0018](../decisions/0018-student-as-central-entity.md)) | Student register and derived measures working with role-restricted access | R1 to R2 |
| G-12 | A free start that is safe: free tiers only with synthetic data, a paid database plan before real student records ([ADR-0019](../decisions/0019-staged-hosting.md)) | No real student record on a free database plan | R1 |

## Non-goals (for R1 to R3)

| Non-goal | Why |
|----------|-----|
| Fee collection and mobile money payments | Financial regulation and reconciliation are a separate product. Mobile money is only listed in [tanzania-context.md](tanzania-context.md) as context. |
| Exam marking, grades, NECTA registration and analysis | Valuable, but a different domain. Candidate for a later phase after R3 decision. |
| Student health records and counselling notes | High sensitivity. The system stores reason categories only (BR-012). Full student tracking (ADR-0018) does not include illness detail. |
| Parent portal and parent SMS | Needs consent design and costs. Candidate for R3 after legal review (OQ-013, OQ-040). Guardian contact references are stored from the student register onward (OQ-015, ADR-0018), guardians do not sign in. |
| Full HR, payroll, leave management | Out of scope. Only staff attendance as a daily record is in scope. |
| Boarding, dormitories, hostel roll-call | Different workflows (OQ-019). |
| Operation outside Tanzania | **Decided 2027-01-01: Tanzania only** (OQ-003). Legal and hosting rules differ. The data model keeps `country` out of the way for later. |
| Primary and pre-primary schools | Structure is similar but not validated (OQ-012). The data model does not forbid it. |
| Replacing government reporting systems | The system can export data. It does not claim to be an official system (OQ-016). |
| AI features | Not needed for the core, and they raise extra privacy questions. |

## Operator and company

The system is operated by **SmartSchool**. Its registered company name and number are placeholders: `[to be filled: registered company name]`, `[to be filled: BRELA number]`. They are not invented ([ADR-0021](../decisions/0021-operator-and-processor-roles.md), OQ-043).

## Scope boundaries by release

| Release | In scope |
|---------|----------|
| R1 | Web, online. Auth, structure, roll, attendance, staff attendance, lessons, documents, missed-lesson cases, announcements, evening report, basic reports, audit, in-app notifications. |
| R2 | Android app, offline drafts, push, optional SMS, PDF and print, promotion and rollover, hardening, security test, multi-school membership. |
| R3 | Textbook module, structured lesson plan form, announcement read counts, other extensions chosen after pilot feedback. |
