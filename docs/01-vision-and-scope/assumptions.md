# Assumptions

Assumptions are things the plan relies on without proof. Each has an ID, what breaks if it is wrong, and how to check. When an assumption is checked, move it to a decision or to an ADR.

| ID | Assumption | If wrong | How to check | Owner |
|----|------------|----------|--------------|-------|
| AS-01 | First users are Tanzanian government or private secondary schools (Form I to VI). | Structure and reports change. | Pilot interviews | Product owner |
| AS-02 | One pilot school (Nundu Secondary School) will use R1 for a full term. | No real data to validate the design. | Written agreement with the school | Product owner |
| AS-03 | Each school has a timetable with fixed daily periods. | Lesson tracking per period does not fit. | Collect the pilot timetable | Academic master |
| AS-04 | A student roll with admission numbers exists or can be typed once at setup. | Attendance by student cannot start. Fall back to a CSV from the school or paper. | Ask for the roll in week 1 (OQ-007) | School admin |
| AS-05 | Teachers own an Android phone or share one, and can use a data bundle during school hours. | Offline and SMS needs rise. | Device survey (OQ-010) | Product owner |
| AS-06 | Staff can read Kiswahili or English screens. | More translation and icons. | Usability test | Product owner |
| AS-07 | Head teacher and deputy will act on alerts and evening reports. | Tool adoption fails regardless of design. | Interview and pilot | Product owner |
| AS-08 | Attendance is taken once per day per stream (morning). Period-level attendance is out of scope. | Model changes to per-period attendance. | Ask the school (OQ-018) | Discipline master |
| AS-09 | Schools are day schools in R1. Boarding roll-call is out of scope. | Extra attendance types are needed. | Ask the school (OQ-019) | Product owner |
| AS-10 | A single developer with part-time help will build R1. | Schedule and scope slip (see the roadmap). | Roadmap estimate and review | Product owner |
| AS-11 | The school acts as controller of student data and the operator (SmartSchool) as processor. Registered company name and number are placeholders. | Contract and registration obligations change. | Lawyer (OQ-004, [ADR-0021](../decisions/0021-operator-and-processor-roles.md)) | Product owner |
| AS-12 | A managed PostgreSQL provider with daily backups (paid plan) is acceptable to schools and to the law. The free plan is used with synthetic data only. | Hosting changes. | Lawyer and ADR ([ADR-0019](../decisions/0019-staged-hosting.md), OQ-002) | Product owner |
| AS-13 | Schools have power and connectivity for at least part of the day. | Offline becomes R1. | Pilot observation | Product owner |
| AS-14 | The academic calendar has two terms and the Ministry publishes dates. | Calendar entry is manual. Terms are already data. | Circular (OQ-011) | School admin |
| AS-15 | The source SRS date "December 2026" is correct for version 7.0. The sandbox clock and page timestamps are consistent with it. | Version history is unknown. | Ask the author for history | Product owner |
| AS-17 | Every school is in Tanzania (owner decision 2027-01-01). | A second country needs its own legal, curriculum and hosting review. | ADR-0007 notes, OQ-003 | Product owner |
| AS-18 | Schools can supply a student list (CSV or spreadsheet), or the operator keys it once, and guardians give contact details at admission on paper. | Register needs manual keying. | Pilot week 1 (OQ-007, OQ-040) | School admin |
| AS-16 | Teachers accept entering data on a phone instead of paper. | Academic office keeps keying everything (mode `academic_office`). | Pilot | Product owner |
