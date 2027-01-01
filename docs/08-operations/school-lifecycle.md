# School lifecycle

From signing a school to closing its account: onboarding, the start and end of each term and year, staff changes, suspension, and leaving with an export. Requirements: FR-SCH-001 to FR-SCH-006, FR-ORG-001, FR-ORG-008, FR-STU-003, FR-STU-004, FR-USR-009. Screens: [platform.md](../05-ux/screens/platform.md), [admin.md](../05-ux/screens/admin.md), [audit-and-settings.md](../05-ux/screens/audit-and-settings.md). Retention: [retention-and-archive.md](../04-data/retention-and-archive.md).

## 1. School status

FR-SCH-006 defines four statuses. Status controls sign-in for the whole school.

```mermaid
stateDiagram-v2
    [*] --> pilot: "platform_admin creates school"
    pilot --> active: "agreement signed, Gate 2 passed"
    pilot --> suspended: "stop rule or incident"
    active --> suspended: "non-payment, incident, request"
    suspended --> active: "resolved"
    suspended --> pilot: "pilot resumes"
    active --> archived: "exit and export done"
    suspended --> archived: "exit and export done"
    archived --> [*]
```

The draft schema stores the status on `schools` and shows nothing to the administrator of a suspended school (T12.21 to T12.23). The transition rules above are operating rules and are **not all enforced by the draft database** (only the status values and the sign-in effect are). Enforcement of the allowed transitions is a build detail to add.

## 2. Onboarding a new school

Roles: `platform_admin` (operator) and the school's first `school_admin`. Time is an estimate to confirm in the pilot: about 1 day of the school administrator's time plus 1 day of help.

| # | Step | Who | Screen or tool | Done when |
|---|------|-----|----------------|-----------|
| 1 | Agreement, processing agreement and privacy notice in place ([legal-checklist.md](../06-delivery/legal-checklist.md)) | Product owner | Documents | Signed copies on file |
| 2 | Create the first administrator's account in the identity service, with a temporary password | Operator | Identity service (server function) | Account exists |
| 3 | Create the school and the first `school_admin` | `platform_admin` | S-PLT-02 (function `create_school`) | School row, settings defaults, six levels Form I to Form VI, audit row |
| 4 | First sign-in, password change, two-factor enrolment, recovery codes saved | First `school_admin` | S-AUT-03, S-AUT-04 | Second factor active (FR-AUT-005) |
| 5 | Add a **second** `school_admin` (so a lost factor has a backup) | First `school_admin` | S-ADM-01, S-ADM-04 | Two admins |
| 6 | School profile: name, registration number, ownership, levels offered, region, district, time zone (default Africa/Dar_es_Salaam), language default, logo | `school_admin` | S-SET-04 | Saved |
| 7 | School settings: `lesson_entry_mode`, attendance cut-off time, evening report time (default 16:30), `backdate_days`, SMS off | `school_admin` | S-SET-05 | Decisions recorded with the sponsor |
| 8 | Academic year and terms (dates from the current Ministry circular, OQ-011) | `school_admin` | S-ADM-06 | One current term |
| 9 | Streams for each form | `school_admin` | S-ADM-07 | |
| 10 | Subjects and syllabus topics (CSV import, FR-ORG-004) | `chief_academic` or `school_admin` | S-ADM-08, S-ADM-09 | Import report clean |
| 11 | Period grid, timetable with clash check, duty roster, holidays | `school_admin`, `chief_academic` | S-ADM-10, S-ADM-12, S-ADM-13 | Timetable published |
| 12 | Staff accounts and roles. In R1 one by one. CSV import in R2 (FR-USR-008). Temporary passwords handed over in person or by the office | `school_admin` | S-ADM-01, 02, 04 | Every staff member has an account and a role |
| 13 | Student roll by CSV or spreadsheet with preview and duplicate handling (FR-STU-003, FR-STU-014), each student with an admission event, an enrolment and, if the file has them, a guardian. **Only from Stage 1 for real names** (NFR-PRI-009, BR-049): a school that starts on the free stage uses synthetic names | `school_admin` | S-STU-05, S-STU-01 | Each class teacher has checked their stream. The guardians of every student are present or the school knows which are missing |
| 13a | Alert thresholds of the school reviewed (defaults are untuned starting values, [derived-student-measures.md](../04-data/derived-student-measures.md) section 4) | `school_admin` with `deputy_head` | S-STU-11 | Decision recorded with the sponsor |
| 14 | Training sessions by role ([training-and-onboarding.md](../06-delivery/training-and-onboarding.md)) | Operator and liaison | Demo school | Assessments passed |
| 15 | Privacy notice shown and accepted at each person's first sign-in (FR-PRV-001) | Each user | S-AUT-03 | Acceptance recorded |
| 16 | Go-live check: one full day in parallel with paper, review chain tested with real people, fallback tested with a delegation | Operator, liaison | | Pilot stage criteria |
| 17 | Status set to `pilot` or `active` | `platform_admin` | S-PLT-03 | |

**Data quality warning.** A wrong roll or timetable spoils attendance and lesson reports for weeks. Spend the time at steps 10, 11 and 13.

## 3. Start of each term

| # | Task | Who |
|---|------|-----|
| 1 | Confirm term dates from the circular and set the new term as current (exactly one term current, FR-ORG-001). Fix holidays | `school_admin` |
| 2 | Roll over the timetable: copy as a **draft** (FR-ORG-008), review changes of teachers and periods, then publish | `chief_academic` |
| 3 | Review role assignments: staff who left (deactivate, BR-039), new staff (create), class teacher and duty roster changes. Expired assignments drop out by date | `school_admin` |
| 4 | Review delegations and the review chain: every level has at least two possible reviewers, no vacancy warning | `deputy_head` |
| 5 | Check settings: cut-off, evening report time, SMS cap | `school_admin` |
| 6 | Reminder to staff about the privacy rules and two-factor | `head_teacher` |
| 7 | Operator: restore drill this term ([backup-and-restore.md](backup-and-restore.md)), price check ([cost-model.md](cost-model.md)), review of overrides and fallback use | Operator |
| 8 | Refresher or new-staff training | Operator and liaison |

## 4. End of year: rollover, promotion and archive

| # | Step | Detail |
|---|------|--------|
| 1 | Close the year's last term | All attendance and lesson records reviewed or explained. Pending items resolved or waived. Open missed-lesson cases closed or waived |
| 2 | Produce and keep the year reports | Term and year attendance, teaching and missed-lesson reports, exported as PDF or printed (school's own record, R2 PDF) |
| 3 | Create the next academic year and its terms | S-ADM-06 |
| 4 | Create next year's streams | S-ADM-07. Streams are per year |
| 5 | **Promotion** (FR-STU-004, S-ADM-16 for the whole year in R2, S-STU-04 for one student in R1): record a `promoted` or `repeated` event for each student and add the enrolment of the next year, record transfers out and graduates (Form IV leavers at O-level schools, Form VI leavers at A-level schools). Preview first. Nothing is deleted. Old enrolments and events stay | `school_admin`, with class teachers' lists |
| 6 | Copy the timetable as a draft for the new year | `chief_academic` |
| 7 | Staff changes for the year | `school_admin` |
| 8 | Archive job | Runs nightly. Data older than the live window (current plus two previous academic years, provisional OQ-006) is archived: marks deleted after summaries are proven, notes cleared, students pseudonymised when no live enrolment remains. The dry run and the rules are in [retention-and-archive.md](../04-data/retention-and-archive.md) |
| 9 | Legal hold check | If a dispute exists, `platform_admin` sets the hold before the job runs, on the school's written request |

Whether the school wants a register of former students that is kept longer (instead of pseudonymisation) is a school and lawyer decision (OQ-006).

## 5. Leavers and joiners (during the term)

| Event | Action | Requirement |
|-------|--------|-------------|
| Teacher leaves | `school_admin` deactivates the membership the same day. Roles end, sessions are revoked, the history keeps their name | FR-USR-009, BR-039, AT-010 |
| Teacher transfers within the school | End the old assignment, add the new one with dates | FR-USR-003 |
| Class teacher absent for some days | Delegation or timetable cover (R2) | FR-USR-006, FR-ORG-009 |
| New teacher | Create account, assign roles, training | FR-USR-001 |
| Lost phone | Suspend or revoke sessions from the device list (R2), issue a new temporary password when needed | FR-AUT-003, FR-AUT-007 |
| Student transfers in or out | Record the event (transfer in with the first enrolment, transfer out with its date and the other school as free text). The open enrolment ends on that date, guardians stay, history kept (S-STU-04) | FR-STU-004, BR-041 |
| Student discontinues, graduates or dies | Record `discontinued` (reason required), `graduated` or `deceased`. The student leaves the roll and the at-risk list. No detail about the reason for a death or an illness is recorded | FR-STU-004, BR-012 |
| Student returns after a transfer or discontinuation | Record `readmitted`, then add an enrolment with reason `readmission`. The roll does not reopen by itself | BR-041 |
| Guardian changes phone number or relationship | `school_admin` edits the guardian. Ending a link needs the end date | FR-STU-006 |

## 6. Suspension

| Case | Action |
|------|--------|
| Security incident at a school | `platform_admin` suspends the school or one account. Users see a clear message (S-STA-08). The school sponsor is told at once |
| Non-payment | After notice in the service agreement. Suspended schools keep their data. Export is still possible on request |
| Request by the school | Suspension on written request. Reactivation the same way |
| Pilot stop | The stop rule in [pilot-plan.md](../06-delivery/pilot-plan.md) |

## 7. Offboarding and export (FR-SCH-004)

| # | Step | Who |
|---|------|-----|
| 1 | Written request from the school sponsor. Reason recorded | Sponsor |
| 2 | Second confirmation by `head_teacher` for a deletion request (FR-SCH-004) and a 7 day maximum for a support grant (FR-SCH-005, OQ-030) | `school_admin`, `head_teacher` |
| 3 | Check for a legal hold or open disputes | Operator, lawyer if unsure |
| 4 | **Export**: every table of the school as CSV and the reports as PDF, plus the documents from storage, into a private bucket. Download through a signed link by `school_admin` (S-SET-07). The export is logged and watermarked | `school_admin` |
| 5 | The school confirms in writing that it has the export and can open it | Sponsor |
| 6 | **Deletion**: rows of the school in foreign-key order, then files. Accounts of staff who belong to no other school are deleted or pseudonymised. An audit entry with counts only remains | Operator, second person watching |
| 7 | **Backups**: data remains in backups until they age out, at most 35 days ([backup-and-restore.md](backup-and-restore.md) section 2) | |
| 8 | Confirmation letter to the school: what was deleted, when, what remains in backups until which date, what is kept by law (for example aggregated counts, audit entries without names) | Product owner |
| 9 | School status set to `archived` | `platform_admin` |

**A staff member who belongs to two schools** keeps their account and the other school's data. Only the leaving school's membership, roles and records are removed or pseudonymised.

## 8. Checklist summary for the operator

| Moment | Gate |
|--------|------|
| Before onboarding | Agreement, processing agreement, notice, hosting decision |
| Before go-live | Two admins, two-factor, roll checked, timetable published, training passed |
| Each term | Term checklist, restore drill, price check |
| Each year | Promotion, archive, retention check |
| Exit | Export acknowledged, deletion done, letter sent, backups aged out |
