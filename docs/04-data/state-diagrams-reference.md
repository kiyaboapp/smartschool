# State diagrams reference

The diagrams and guards are defined once, in [state-machines.md](../02-requirements/state-machines.md). This page does not repeat them. It maps each state and transition to the column that stores it, the function that moves it, the guard in the SQL and the test that proves it. Test ids refer to [rls-tests.sql](rls-tests.sql).

Common rules in the SQL:

| Rule | SQL mechanism |
|------|---------------|
| **G-NSR** no self-review (BR-004) | `private.review_gate` raises `no_self_review` when the caller is in the excluded list (author, submitter, teacher concerned). The same people are also removed from the reviewer sets of every level, so they can never reach a fallback level |
| **G-ELIG(level)** (ADR-0003) | `private.review_eligibility` returns each level with `eligible` and the `basis` (normal, delegation, timeout, exclusion, vacant). Timeouts use `private.school_deadline` (school time). The gate picks the lowest level where the caller is a holder and the level is eligible. Else `not_a_reviewer` (holds no reviewing role for this record) or `not_yet_eligible` (holds one, the level is still closed) |
| Compare and set (BR-029) | The review function passes `p_expected_submission`. It must equal `submission_no` and the status must be `submitted` or `revising`, else `already_reviewed`. The row is locked with `for update` |
| Reason (BR-005, BR-030) | `return` needs 10 characters, and any action at an override level needs 10 characters (`reason_required`, `override_comment_required`). Check constraints on `review_events` repeat the rule |
| Idempotency (ADR-0009) | `private.idem_begin` and `idem_end` around the work. Same request id and same content returns the stored response, other content fails with `idempotency_conflict` |
| Roles and scope | `private.has_role`, `is_class_teacher_of`, `my_membership`. They return false while a temporary password is unchanged, while the school is suspended, and for a privileged role without an aal2 session |

## 1. Student attendance record

Stored in `attendance_sessions` (`status`, `revision_no`, `approved_revision_no`, `submission_no`) and `attendance_marks`.

| State or transition in the diagram | In the SQL | Function | Tests |
|------------------------------------|-----------|----------|-------|
| `[*]` to Draft, open form | Row created with `status = draft`, one mark `present` per student on the roll of the day. Re-calling on a draft or returned session adds and drops students to follow roll changes | `open_attendance` | T3.1, T3.2, T3.6 to T3.8, T3.25 |
| Draft, mark students | `update attendance_marks set status` allowed by policy only while the session is draft or returned, for the current `revision_no`, for the class teacher of the stream. Column grant limits the update to `status` | direct update | T3.9, T3.21, T4.5 |
| Draft to Submitted, marks equal the roll | The function counts the roll of that day and the marks of the current set. Any difference is `marks_do_not_match_roll`. Sets `submitted_at`, `submission_no + 1` | `submit_attendance` | T3.24, T4.1 to T4.6 |
| Submitted to Approved | `status = approved`, `approved_revision_no = revision_no`, `approved_at`. Summaries rewritten from the approved marks. Review row and audit row written | `review_attendance` (approve) | T4.25, T4.27, T4.32, T4.33 |
| Submitted to Returned | `status = returned`. Reason required | `review_attendance` (return) | T4.23, T4.36 |
| Returned to Submitted, resubmit | Same function as the first submission. `submission_no` grows, so an old review loses | `submit_attendance` | T4.37 to T4.40 |
| Approved to Revising | New marks set `revision_no + 1` from the payload, which must equal the roll. `revision_reason` stored. `status = revising`. `approved_revision_no` unchanged | `request_attendance_revision` | T5.1 to T5.4 |
| Revising to Approved, approve revision | `approved_revision_no = revision_no`, summaries rewritten | `review_attendance` (approve) | T5.10, T5.11 |
| Revising to Approved, withdraw | `status = approved`. The extra marks set stays as history | `withdraw_attendance_revision` | T5.13, T5.14 |
| Revising to Approved, reject revision (added, see [README.md](README.md) section 5 item 2) | `status = approved`, approved figures untouched | `review_attendance` (return) | T5.7, T5.8 |
| Not entered | No row exists. Not a stored state (ADR-0004) | none | fixture days without sessions |

What the reports read while a revision waits: `attendance_summaries` and the marks set equal to `approved_revision_no` (view column `is_effective`). T5.5, T5.6, T5.8.

The head teacher reads the marks of the approved set. It reads the set under review (`revision_no` of a `submitted` or `revising` session) only while `private.can_review_now` is true, that is from the moment the head is an eligible reviewer (T4.19 before, T6.13a, T6.15a, T6.15b when eligible). `Approved` has outgoing edges (revision), so the state-machines diagram no longer draws it as final.

## 2. Lesson record

Stored in `lesson_records` (`status`, `pending_revision`, `approved_at`, `submission_no`).

| State or transition | In the SQL | Function | Tests |
|---------------------|-----------|----------|-------|
| `[*]` to Draft | Insert by policy: `status = draft`, `entered_by` is the caller, `school_settings.lesson_entry_mode` allows this caller to key for this teacher. Trigger checks weekday, slot dates, school day, back-date limit, teacher equals the slot teacher, topic belongs to subject and level | direct insert | T7.1 to T7.10 |
| Draft or Returned content edits | Update policy: author only, only in those statuses, only the content columns | direct update | T7.14, T7.30, T7.32 |
| Draft to Submitted | Outcome required, topic for taught, note for not taught. `submission_no + 1` | `submit_lesson_record` | T7.13, T7.15 to T7.19 |
| Submitted to Approved | `status = approved`, `approved_at`. For `not_taught`, a follow-up case is opened by the system (`private.open_followup`) | `review_lesson_record` | T7.27, T7.35, T7.36, T7.38 |
| Submitted to Returned | `status = returned` | `review_lesson_record` | T7.28, T7.29 |
| Approved to Revising | `pending_revision` holds the proposed content (only allowed keys), `status = revising`. Approved columns untouched | `request_lesson_revision` | T7.39, T7.40, T7.41 |
| Revising to Approved | Approve applies the content and clears `pending_revision`. Reject or withdraw clears it and keeps the old content. Turning a missed lesson into taught is blocked while a case exists | `review_lesson_record`, `withdraw_lesson_revision` | T7.42 to T7.48 |

The "Approved" rule of the display table (section 6 of state-machines.md) is `status = approved`. `approved_at` stays set while a revision waits, so the head policy does **not** use it: the head reads `status = approved` rows, and a `submitted` or `revising` row only while `private.can_review_now` holds. A lesson with a pending revision is therefore hidden from the head until the head's level (T7.24, T7.37, T7.41a).

## 3. Teaching document

Stored in `document_versions` (`status`, `paper_only`, `attached_at`, `submission_no`). The parent `documents` row has no status.

| State or transition | In the SQL | Function | Tests |
|---------------------|-----------|----------|-------|
| `[*]` to Draft | Version row with a generated path. At most one version in progress per document (partial unique index) | `create_document_version` | T9.6 to T9.10 |
| File upload | Storage policy accepts only the generated path of a draft or returned version of the caller | storage insert | T9.12 to T9.21 |
| Attach | Checks the object exists in the bucket, stores size and checksum | `attach_document_file` | T9.11, T9.22 |
| Draft to Submitted | Needs `attached_at` (or paper only) | `submit_document_version` | T9.9, T9.23 |
| Submitted to Approved | The previously approved version becomes `superseded` first (unique index allows one approved) | `review_document_version` | T9.25, T9.30, T9.31 |
| Submitted to Returned | `status = returned`, a new upload path is not needed | `review_document_version` | covered by T7 pattern and T4 |
| Approved to Superseded | Side effect of approving the next version | `review_document_version` | T9.31 |
| Paper only | Version with `paper_only = true`, no path, created as `approved` by `chief_academic` only | `create_document_version` | T9.33 to T9.35 |

## 4. Missed-lesson follow-up

Stored in `lesson_followups.state` plus `followup_events`. Overdue is never stored.

| Transition | Guard in the SQL | Action name | Tests |
|------------|------------------|-------------|-------|
| `[*]` to Recorded | Opened when a `not_taught` lesson record is approved. One per lesson record (unique) | system, inside `review_lesson_record` | T7.38 |
| Recorded to ExplanationReceived | `assistant_academic`, `deputy_head` or `head_teacher`. Kind verbal or letter | `explanation` | T8.1 to T8.3 |
| ExplanationReceived to Promised | `assistant_academic`. The time must be in the future (BR-021) | `promise` | T8.4, T8.5 |
| Promised to Promised, reschedule | Limit from `school_settings.reschedule_limit`, above it `deputy_head` only. Every promise is kept in `followup_events` | `reschedule` | T8.7 to T8.9, T8.11 |
| Promised to Overdue | Derived in the view `lesson_followup_status.is_overdue` (`promised_at < now()`), state stays `promised` | none | T8.6, T8.10 |
| Promised to MakeupReported | Only the teacher concerned. The make-up must be a taught record of the same teacher dated on or after the missed one | `report_makeup` | T8.13, T8.16, T8.17 |
| MakeupReported to Compensated | `chief_academic`, `deputy_head` or `assistant_academic`. Not the teacher, not the person who keyed the make-up record. The make-up record must be approved. `deputy_head` only when no chief is available (`chief_available` otherwise), `assistant_academic` only for `confirm` | `confirm` | T8.18 to T8.21, T20.10 to T20.12 |
| Promised to Compensated without report | `chief_academic` or `deputy_head`, reason, only when the teacher membership is not active. Sets `confirmed_without_teacher_report` | `confirm_without_report` | T17.7 to T17.11 |
| MakeupReported to Promised | `chief_academic`, reason | `reject_report` | T17.3, T17.5, T17.6 |
| Recorded, ExplanationReceived, Promised (including overdue) or MakeupReported to Waived | Two parties: `chief_academic` requests with a reason, `deputy_head` completes, or the reverse (BR-025). Neither may be the teacher concerned (`no_self_review`). The request stores `waiver_reason`, the completion sets the state. `compensated` stays for a real make-up | `waive` | T8.26 to T8.29, T20.3 to T20.9 |
| Compensated or Waived to Closed | `head_teacher` with a comment of 10 characters or more. Closed is read only | `close` | T8.22 to T8.25 |

The original lesson record is never updated by any of these (T8.21).

## 5. Fallback approver levels

| Chain | Levels and roles | Defaults | Where stored |
|-------|------------------|----------|--------------|
| attendance | 1 `senior_discipline`, 2 `assistant_discipline`, 3 `deputy_head`, 4 `head_teacher` (override) | 3, 8, 16 school hours (3 hours, 1 day, 2 days) | `review_chains` |
| lesson, document | 1 `chief_academic`, 2 `deputy_head`, 3 `head_teacher` (override) | 8, 16 school hours (1 day, 2 days) | `review_chains` |
| staff_attendance | 1 `deputy_head`, 2 `head_teacher` | 8 school hours (1 day) | `review_chains` |

A school hour is a minute between `day_start` and `day_end` (default 07:30 to 15:30) on a school day of `working_days`. One school day is 8 school hours at the default opening hours. The deadline is `private.school_deadline(school, submitted_at, minutes)`.

A level above 1 opens in exactly one of four ways (ADR-0003). The SQL names each one in `review_events.basis`.

| Way | `basis` | How the SQL decides | Tests |
|-----|---------|---------------------|-------|
| Delegation | `delegation` (or the same level `normal` for a delegate) | Every holder of the previous level has a valid delegation for this record type | T6.6 to T6.8, T7.56, T7.57 |
| Timeout | `timeout` | `now() >= private.school_deadline(school, submitted_at, sla_hours * 60)`, SLA in school hours from `school_settings.sla_hours_override` or the chain default. The Friday case is T18.14 to T18.18. T6.10 to T6.14 force the levels with an override and a submission 10 days back, because the real clock of a test run is unpredictable | T6.10 to T6.14, T18.1 to T18.18 |
| Exclusion | `exclusion` | All holders of the previous level are the author or the teacher concerned | T7.49 to T7.52 |
| Vacancy | `vacant` | Nobody holds the previous level role today | T7.53, T7.55 |
| Override | `override` | The last level of a chain flagged `is_override`. Comment required, flagged in audit. The head reads the item once eligible | T6.13 to T6.17 |

Staff attendance is not an input anywhere in these functions (BR-028). No table they read is entered by the reviewer being replaced.

## 6. Other state columns

| Column | Values | Moved by |
|--------|--------|----------|
| `memberships.status` | active, suspended, deactivated | `school_admin` update. Trigger closes assignments, sets `deactivated_at`, refuses to leave a school without a `school_admin` (T12.12, T15.13, T15.14) |
| `schools.status` | pilot, active, suspended, archived | `platform_admin` update. Suspended and archived schools are invisible to their members (T12.21 to T12.23) |
| `staff_attendance.status` | draft, submitted, returned, approved | `submit_staff_attendance` (discipline masters, and `deputy_head` for a discipline master), `review_staff_attendance` (T10.*) |
| `support_grants.confirmed_at` | null until confirmed | `confirm_support_grant` by `head_teacher` or `deputy_head`, a different person from the issuer (T14.5 to T14.5f) |
| `notification_outbox.status` | pending, sent, failed, skipped_quiet_hours, cancelled | Notification worker with the service role, no user access (T11.10) |
| `students.status` | active, transferred, withdrawn, graduated, deceased | Only the trigger of `student_status_events`. Users have no privilege on the column (T21.40). See section 7 |

## 7. Student status

Stored in `students.status` (current state) and `student_status_events` (history, append only). The baseline diagram and the event table are in [state-machines.md section 7](../02-requirements/state-machines.md#7-student-status). This section keeps the SQL evidence. The transition function is `private.student_next_status(from, kind)`, the trigger is `private.student_event_before_insert`.

```mermaid
stateDiagram-v2
    [*] --> Active : "admission or transfer_in"
    Active --> Active : "promoted or repeated"
    Active --> Transferred : "transfer_out"
    Active --> Withdrawn : "discontinued, reason required"
    Active --> Graduated : "graduated"
    Active --> Deceased : "deceased"
    Transferred --> Active : "readmitted"
    Withdrawn --> Active : "readmitted"
    Transferred --> Deceased : "deceased"
    Withdrawn --> Deceased : "deceased"
    Graduated --> Deceased : "deceased"
```

| State or transition | In the SQL | Function | Tests |
|---------------------|-----------|----------|-------|
| `[*]` to Active | A student is inserted with status `active` (another value fails with `new_student_must_be_active`). A deferred constraint trigger fails the transaction unless a first event exists. The first event must be `admission` or `transfer_in` | insert trigger | T21.2, T21.3 |
| Active to Active (`promoted`, `repeated`) | Event row only. The new enrolment (next academic year, reason `promotion` or `repeat`) is a separate row written by the school admin or the class teacher | trigger on events | T21.26 |
| Active to Transferred, Withdrawn, Graduated, Deceased | The trigger sets `status`, audits `student.status_changed` (kind and states only) and sets `valid_to` of the open enrolment to the event date. It fails with `event_before_enrolment_start` when the student was enrolled on or after that date | trigger on events | T21.31, T21.32, T21.46, T21.83 |
| Transferred or Withdrawn to Active (`readmitted`) | `status = active`. The roll does not reopen: the school admin adds an enrolment with reason `readmission` | trigger on events | T21.36, T21.36b |
| Any other pair, a second admission, an event after `deceased` | `illegal_transition` | trigger on events | T21.27, T21.28, T21.33 |
| Date rules | `future_event` for a date after the school's today, `event_out_of_order` for a date before the previous event, `reason_required` for `discontinued` without a reason | trigger on events | T21.29, T21.30, T21.35 |
| Correction of a wrong event | Events cannot be updated or deleted by users (T21.38, T21.39). A mistaken `transfer_out` is undone by `readmitted` with a reason. Correcting a typo in a reason needs a definer function that is not written yet (gap) | none | none |

Only `school_admin` records events. Who reads them: `school_admin`, `head_teacher`, `deputy_head`, and the class teacher of a student on the roll of the own stream (T21.43 to T21.45).

