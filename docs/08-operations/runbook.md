# Support runbook

The ten most likely support problems and what to do, plus routine tasks. Requirement: NFR-OPS-003. Written before the code, from the design, so each item is a **hypothesis** to be confirmed against the pilot support log. Screen IDs refer to the [screen index](../05-ux/screens/README.md). Who does what: first line is the school's `school_admin`, second line is the operator.

**Rules for all steps.** Verify the person before changing their account (see problem 1). Use the screens, not SQL. If SQL on production is unavoidable, a second person watches and an audit note is written. Never ask for or record a password. Never ask a user to send screenshots that show student names over a messaging app.

## Top 10 problems

### 1. "I forgot my password" or "I cannot sign in"

| Check | Action |
|-------|--------|
| Does the user have email or phone registered? | Use the reset by code (S-AUT-02). The code is single use and expires |
| No working email or phone | `school_admin` issues a **temporary password** (S-ADM-01, account actions). Verify identity first: the admin knows the person, or asks the sponsor to confirm by phone. The temporary password works once and expires in 48 hours. The user must change it at first sign-in (S-AUT-03) |
| Account suspended or school suspended | Message says so. `school_admin` reactivates the account. A suspended school needs `platform_admin` (S-PLT-03) |
| Too many attempts | Wait for the delay to pass. Rate limits apply (NFR-SEC-006). Repeated lockouts: check for a shared phone or a wrong number |
| `school_admin` who is the only admin is locked out | Second admin resets. If none, `platform_admin` recovers with a recorded reason (last-admin rule, BR-008) |
| Two-factor device lost | Use a recovery code. If none, another `school_admin` removes the factor with `aal2`, a reason and notification. For the last admin, `platform_admin` does it |

Log the request type. Aim to solve in one contact.

### 2. "The form for my class does not open" (wrong class or missing class)

| Cause | Fix |
|-------|-----|
| The role `class_teacher` is not assigned to that stream, or its dates have ended | `school_admin` checks S-ADM-04: scope stream and valid-from, valid-to |
| The stream or the academic year is not set up | S-ADM-06, S-ADM-07 |
| The day is a holiday or outside term dates | Check S-ADM-13 and S-ADM-06. The form is closed on non-school days (FR-ATT-012) |
| The school is in the wrong term | Exactly one term is current. Fix dates |
| Another teacher already submitted this stream | The screen says so. Talk to them. The second person does not overwrite. Use a correction request (S-ATT-02) |

### 3. "A period is missing from my timetable"

1. `school_admin` or `chief_academic` opens the timetable (S-ADM-10). Is the slot there, with the right teacher, stream and effective dates?
2. Was the period replaced by a term rollover draft that was never published? (See [school-lifecycle.md](school-lifecycle.md).) Publish it.
3. Is the teacher's `subject_teacher` assignment for that subject and stream missing (S-ADM-04)?
4. If a cover is needed for one day use cover and swaps (R2, S-ADM-11). In R1, the academic office records the lesson on behalf of the teacher under `lesson_entry_mode`.

### 4. "My attendance was returned and I do not understand why"

Open the notification (S-COM-04) and the review detail (S-REV-02). The reason is at least 10 characters. Fix the marks and submit again. If the reason is unclear, the reviewer adds a clarification. The reviewer cannot change figures (FR-ATT-003). Escalate only if the reviewer is unreachable: the item becomes eligible for level 2 after the timeout.

### 5. "Nobody is approving our items"

| Check | Action |
|-------|--------|
| Is the level 1 reviewer absent? | `deputy_head` or `head_teacher` records a delegation or unavailability (S-ADM-05). Level 2 opens after 3 school hours for attendance (1 school day for lessons and documents), counted on school days between opening and closing time (OQ-026 decided) |
| Is there a vacancy alert? | `school_admin` assigns the missing role (S-ADM-04) |
| Item has passed its last deadline with no action (attendance 2 school days, lessons and documents 2 school days) | `head_teacher` opens the item (it becomes readable at that point) and can approve as override with a comment. It is flagged in the audit |
| Author is the only person with the role | Exclusion means another person with the next level reviews. Assign a second person |

### 6. "The numbers in the report are not what I expect"

1. Are pending or returned records the difference? Reports show approved only, with a separate line for pending and returned (FR-RPT-007).
2. Check the header: date range, cut-off, filters (FR-RPT-008).
3. Is a stream **Not entered** and not zero? (FR-ATT-013)
4. Is a revision pending? The last approved figures stay in force ("revision pending" badge).
5. Is the student roll correct for that date? Enrolments are dated (FR-STU-002).
6. If still wrong, collect the report header and the school, stream and date, and escalate to second line. **Do not** send names.

### 7. "A student is missing from or wrongly on the roll"

`school_admin` opens the profile in S-STU-02: check the status, the timeline and the enrolment. A transferred, withdrawn, graduated or deceased student is not on the form. A wrongly recorded event is not edited: record `readmitted` (with a reason) and add an enrolment with reason `readmission`. A new student is added with S-STU-03, which also records the admission event and the first enrolment. Enrolment history is kept, so moving a student ends the old enrolment and starts a new one. Overlapping enrolments are refused. A wrong past mark is corrected by revision, not deleted.

### 8. "I cannot upload my lesson plan"

| Check | Fix |
|-------|-----|
| File above 10 MB | Compress the file or photograph pages at lower size. Photos are resized by the phone |
| Unsupported type (allowed: PDF, DOC, DOCX, JPG, PNG) | Convert |
| Network dropped | Try again on better signal. The upload can be repeated |
| Document already approved | Create a new version ([er-documents.md](../04-data/er-documents.md)) |
| The file opens as 403 for a colleague | Expected. Only the author, reviewers and roles in the matrix can open it |

### 9. "The app is slow or does not load"

1. Ask: which phone, which network, which screen.
2. Try sign-in on another phone or network. If it works there, it is the network. Advise the staff room connection or turn on data saver (S-SET-01).
3. Check the status from the operator side: probe, provider status, errors.
4. If several schools report it, treat as incident severity 2 ([monitoring-and-incidents.md](monitoring-and-incidents.md)).
5. Record the phone model and speed for the device survey (OQ-010).

### 10. "The system was down and I could not record attendance"

1. Confirm the outage window from the monitor and tell the school.
2. The teacher keeps the paper register as before.
3. After restore, enter the missed days through late entry within `backdate_days`. Older days need `deputy_head` approval (FR-ATT-011, OQ-025: the approval path is still to be built, so until then the operator enters a request under the written instruction of the `deputy_head`, noting it in the incident log).
4. Reviewers approve as usual. Reports for the days are labelled with late entries.
5. Note the outage in the incident log and the service report to the school.

## Routine tasks

| When | Task | Who |
|------|------|-----|
| Daily in the pilot | Read errors and the review queue health | Lead developer |
| Weekly | Review support log, overrides, fallback use, support grants, SMS spend | Product owner |
| Start of each term | Term checklist in [school-lifecycle.md](school-lifecycle.md). Restore drill ([backup-and-restore.md](backup-and-restore.md)) | School admin, lead developer |
| Each term | Re-read provider prices ([cost-model.md](cost-model.md)). Check certificate and domain dates | Product owner |
| When staff leave | Deactivate the membership the same day (BR-039) | `school_admin` |
| Yearly | Breach rehearsal ([breach-notification-policy.md](breach-notification-policy.md): 24 h school, 72 h notice, internal standard), secrets rotation, review of the legal checklist | Product owner |
| Each term | Check the scheduled dump to R2 ran and the free-tier limits still hold ([hosting-and-costs.md](../03-architecture/hosting-and-costs.md)) | Lead developer |

## Top ten log

Keep the count of support requests by problem number. When a problem appears more than 5 times in a month, change the product or the training, not only the runbook.
