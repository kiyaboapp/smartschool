# Training and onboarding

Training is part of delivery, not an afterthought: the source plan gave it part of one three-week phase shared with the pilot. The pilot succeeds only if class teachers, reviewers and the school administrator can do their daily task without help. This file plans the training for each role, the materials, the support model and how training is measured. Screen names come from [the screen index](../05-ux/screens/README.md). The per-school setup steps are in [school-lifecycle.md](../08-operations/school-lifecycle.md).

All durations and group sizes are **planning assumptions** to be tested in the demo stage (stage 0 in [pilot-plan.md](pilot-plan.md)).

## 1. Principles

1. **Train the task, not the system.** Each session ends with the person completing their real daily task on their own phone.
2. **Both languages.** Materials in Kiswahili and English. Kiswahili wording follows [i18n-and-copy.md](../05-ux/i18n-and-copy.md) and is reviewed by two teachers (OQ-031).
3. **Low literacy in software, not in teaching.** Picture-led cards, no long manuals.
4. **Reviewers first.** A teacher who submits work that nobody reviews loses trust. Train the approval roles a week before the class teachers.
5. **Practice on a demo school** with synthetic data, so that mistakes cost nothing.
6. **Paper stays during stage A**, so training can say "this replaces nothing yet" and reduce fear.

## 2. Training per role

| Role | Tasks to master | Screens | Session | Assessment (can do alone) |
|------|-----------------|---------|---------|---------------------------|
| `school_admin` | Create staff, assign roles, import the roll, **record students, guardians with the paper form reference, and status events (transfer, promotion, repeat, graduation)**, year and terms, streams, timetable, settings, **alert thresholds**, reset passwords, suspend | S-ADM-01, 02, 04 to 14, S-STU-01 to 05, S-STU-11, S-SET-04, 05, S-AUT-02 | One day in three parts (accounts and structure, the student register, settings), plus one hands-on week with the developer | Create a teacher, assign `class_teacher`, issue a temporary password, import 20 students with one duplicate, add a guardian with a form reference, record a transfer out |
| `head_teacher` | Read dashboard, see approved attendance and pending counts, comment and close a missed lesson, use override with comment, **read the at-risk list and a student profile** | S-DSH-03, S-ATT-03, S-REV-07, S-AUD-01, S-STU-02, 08 | 75 minutes | Find today's attendance, close a case, open the at-risk list and say what a flag is and is not |
| `deputy_head` | Review staff attendance and fallback items, manage delegation, acknowledge waive, read the evening report | S-DSH-04, S-REV-01, S-ADM-05, S-ATT-06, S-RPT-03 | 90 minutes | Approve an item, record an absence delegation |
| `chief_academic` | Review lessons and documents, confirm make-up, waive, read coverage | S-DSH-05, S-REV-01, 02, 06, S-LES-04, S-RPT-10 | 90 minutes | Return a lesson with a reason, confirm a make-up |
| `assistant_academic` | Key lessons for others (if mode allows), record explanation and promise, follow overdue | S-DSH-06, S-LES-02, S-REV-03, 04 | 90 minutes | Create a case promise |
| `senior_discipline`, `assistant_discipline` | Review attendance, see unsubmitted streams, absentee list, staff attendance | S-DSH-07, 08, S-REV-01, S-ATT-03 to 06 | 90 minutes | Approve a record, find the three unsubmitted streams |
| `duty_teacher` | Announcement, conduct report | S-DSH-09, S-COM-02, 03 | 30 minutes | File a conduct report |
| `class_teacher` | Mark a stream (tick the absentees), submit, respond to return, correct an approved record, **read the own students, their attendance history and guardian contact, and dismiss a flag with a reason** | S-DSH-10, S-ATT-01, 02, S-COM-04, S-STU-01, 02, 06, 07, 08, 10 | 60 minutes, with a timed practice | Submit a stream of 40 in two minutes, dismiss a flag with a reason |
| `subject_teacher` | Today's lessons, record taught or not taught, exercises, upload plans, acknowledge make-up, My information | S-DSH-11, S-LES-01, 02, 05, 07, S-REV-05 | 45 minutes | Record a lesson in one minute, upload a PDF |
| `storekeeper` | Not in R1 (textbooks in R3) | S-DSH-12, S-BOK-01 to 03 | With R3 | |
| `platform_admin` | Create school, status, support grants. Internal only | S-PLT-01 to 03 | Internal handover | Create a demo school |

Everyone: **first sign-in and privacy notice** (S-AUT-03), **change password** and **language** (S-SET-01, 02) and for admins **two-factor** (S-AUT-04). Include the three rules every user must know:

1. Your record is reviewed by someone else. You cannot approve your own.
2. A returned record comes with a reason. Fix and send again.
3. Do not write a student's medical detail anywhere. Use the category only (FR-PRV-002).
4. **A flag on the at-risk list is a prompt to talk to the family, not a finding about a child.** A guardian phone number is for contacting the family about the child's school attendance and nothing else. It is never copied, photographed or shared (FR-STU-007, R-24 and R-25 in the [risk register](../07-quality/risk-register.md)).

## 3. Materials

| Material | Form | Language | Owner |
|----------|------|----------|-------|
| Quick card per role, one page, picture-led | Printed A5 and PDF | Kiswahili and English | Product owner with teacher review |
| Five-minute videos of the daily task (attendance, lesson record, approve, return, missed-lesson case) | Phone-sized video, about 5 MB each, shareable by messaging apps | Kiswahili with English subtitles | Lead developer |
| Demo school with synthetic data | Hosted demo | Both | Lead developer |
| Facilitator guide | Document | English | Product owner |
| "What to do when" card: forgot password, wrong class, missing period, returned item, no network | Printed | Both | Derived from the [runbook](../08-operations/runbook.md) top 10 |
| Privacy notice summary for staff | One page | Both | Lawyer reviewed ([legal-checklist.md](legal-checklist.md)) |
| Guardian notice and consent form for admission (the school's paper form, with the form reference the system stores) | One page, printed by the school | Both | Lawyer reviewed (L-09, L-10), school signs |
| Student register card for `school_admin`: import file template, duplicate handling, what each status event does | Printed A5 and PDF | Both | Lead developer |

Video size is a planning figure. Short clips avoid data bundle costs for staff (AS-05).

## 4. Schedule

| When | Who | What |
|------|-----|------|
| Stage 0 (before go-live) | Sponsor, liaison, `school_admin` | Demo walk-through with **invented names only**, device survey, settings decisions (`lesson_entry_mode`, cut-off time, backdate days, alert thresholds) |
| After Gate 1, before stage A | `school_admin` with the registrar or whoever holds the admission forms | Real roll import from the school file, guardian entry from the paper forms, check by each class teacher for their own stream. Real names are not entered before the Stage 0 to Stage 1 gate ([pilot-plan.md](pilot-plan.md) section 2.1) |
| One week before stage A | Reviewers (`deputy_head`, discipline roles, `head_teacher`) | Review roles session |
| Switch-over week | `class_teacher` group | Sessions in groups of at most 10, on their own phones, in the staff room |
| Switch-over day | All class teachers | Developer on site for the morning submission window |
| Stage B start | Academic office and subject teachers | Lessons and documents sessions |
| Each new stage | Affected roles | A 30 minute refresher and a new card |
| Term start | New staff, `school_admin` | Onboarding session, using the [school lifecycle](../08-operations/school-lifecycle.md) checklist |

## 5. Support model

| Item | Proposal |
|------|----------|
| Channel | One phone number and one messaging group per school, chosen with the liaison. In-app help text for the top problems |
| Hours | School days 07:00 to 16:00 East Africa Time during the pilot. Outside hours: next working day, except for a security incident ([monitoring-and-incidents.md](../08-operations/monitoring-and-incidents.md)) |
| Response targets | Acknowledge within 1 hour in support hours. Fix or workaround for a blocked user the same day |
| First line | The school's own `school_admin` handles resets and role changes with the runbook |
| Second line | The lead developer |
| Log | Every request is recorded with type and cause. The top 10 feed the runbook (NFR-OPS-003) and the risk register |
| Language | Kiswahili and English |
| After R1 | A named support person is hired or assigned, with escalation to the developer (risk R-12 in [risk-register.md](../07-quality/risk-register.md)) |

Support cost is priced in [cost-model.md](../08-operations/cost-model.md) as an estimate, because it is the largest unknown per school.

## 6. Measuring training

| Measure | Target | Source |
|---------|--------|--------|
| Share of trained users who complete their assessment task alone | 90 percent | Observed in the session |
| Attendance time after one week | 2 minutes or less median (NFR-USE-003) | System timestamps, timed sample |
| Support requests in week 1 versus week 4 | Falling | Support log |
| Returned items resubmitted within one school day | 80 percent | System |
| Users who still need the quick card after 4 weeks | Falling | Survey |

If a measure misses its target, the fix is a card, a screen change or a repeat session, in that order of cost.
