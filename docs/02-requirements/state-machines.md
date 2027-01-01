# State machines

Role codes come from [roles-and-permissions.md](roles-and-permissions.md). Every transition names the **event**, the **actor** (role code or `system`) and the **guard**. In diagrams the label format is `event [guard] by actor`.

Common guard **G-NSR** (no self-review): the reviewer is not the author (`entered_by`) and not the teacher concerned (BR-004).
Common guard **G-ELIG(level)**: the reviewer holds the role for the level and the level is eligible by delegation, timeout, exclusion or vacancy (section 5).

## 1. Student attendance record (one per stream per school day)

```mermaid
stateDiagram-v2
    [*] --> Draft : open form by class_teacher
    Draft --> Draft : mark students by class_teacher
    Draft --> Submitted : submit [marks equal the roll of the day] by class_teacher
    Submitted --> Approved : approve [G-NSR and G-ELIG] by reviewer
    Submitted --> Returned : return [reason required and G-ELIG] by reviewer
    Returned --> Submitted : resubmit [changes saved] by class_teacher
    Approved --> Revising : request correction [reason required] by class_teacher
    Revising --> Approved : approve revision [G-NSR and G-ELIG] by reviewer
    Revising --> Approved : reject revision [reason required and G-ELIG] by reviewer
    Revising --> Approved : withdraw revision by class_teacher
```

Notes:
- The **reviewer** is `senior_discipline`, falling back per [section 5](#5-fallback-approver-design).
- "Marks equal the roll" means the set holds exactly one status (present, truant, permitted or sick) for every student on the stream roll of that day, no more and no fewer. Totals are derived, so a mismatch between names and counts cannot be saved (BR-006).
- **Default present.** Opening the form writes a `present` mark for every student on the roll (FR-ATT-001), so "every student has a mark" is true from the start and cannot be the protection against a skipped student. What the server checks at submission is that the set still equals the roll (a student enrolled or moved after the form opened makes it false, error `marks_do_not_match_roll`, test T3.24). The only prompt is "All 42 present?" when nobody is absent. A teacher who changes two marks and leaves the others at the default gets no prompt. That is an accepted trade-off: the default is the common case, a forced step per name would cost minutes a day in a 60-student form, and the reviewer and the absentee list catch an implausible day. A "reviewed names" step stays an option if the pilot shows silent defaults (OQ-044).
- `Approved` is not a final state: a correction starts a revision. The record stays until the retention job archives it (ADR-0011).
- `Revising` keeps the last approved figures effective in reports until the revision is approved (BR-009). Reports show a "revision pending" badge. A rejected or withdrawn revision leaves the approved figures in force and the rejected marks stay as history (added with the data model, see [state-diagrams-reference.md](../04-data/state-diagrams-reference.md)).
- There is no stored state "Not entered". See section 6.

## 2. Lesson record (one per timetable period occurrence)

```mermaid
stateDiagram-v2
    [*] --> Draft : open period by author
    Draft --> Submitted : submit [outcome chosen and topic or reason filled] by author
    Submitted --> Approved : approve [G-NSR and G-ELIG] by chief_academic or fallback
    Submitted --> Returned : return [reason required and G-ELIG] by chief_academic or fallback
    Returned --> Submitted : resubmit by author
    Approved --> Revising : edit approved record [reason required] by author
    Revising --> Approved : approve revision [G-NSR and G-ELIG] by reviewer
    Revising --> Approved : reject revision [reason required and G-ELIG] by reviewer
    Revising --> Approved : withdraw revision by author
```

- **Author** is `subject_teacher` or `assistant_academic`, subject to `lesson_entry_mode`. `teacher_id` (who taught) and `entered_by` (who keyed) are stored separately.
- **Outcome** is `taught` or `not_taught`. `not_taught` needs a reason category (teacher absent, teacher late, students absent, event, exam, no room, public holiday, other) and a free-text note.
- Approval of a `not_taught` record triggers the missed-lesson follow-up (section 4) through the `system` actor.
- Difference from source: the source sent an edited approved record back to "pending", which blanked it in reports. Here the last approved version stays effective while the revision waits.

## 3. Teaching document (lesson plan or scheme of work)

```mermaid
stateDiagram-v2
    [*] --> Draft : create metadata by author
    Draft --> Submitted : submit [file or in-app content present] by author
    Submitted --> Approved : approve [G-NSR and G-ELIG] by chief_academic or fallback
    Submitted --> Returned : return [reason required] by chief_academic or fallback
    Returned --> Submitted : resubmit by author
    Approved --> Superseded : replace with new version by author
    Superseded --> [*]
```

- `Superseded` means a newer version went through approval. The old file is kept. `Approved` is not final (it can be superseded) and `Superseded` is the only end state.
- In the source, "file is optional" for plan flags. Here a document row may exist as a **flag only** (for example "plan exists on paper in the academic office"). Such a row is `Approved` only by `chief_academic` and is shown as "Paper only" in reports.

## 4. Missed-lesson follow-up and compensation

Created by the system when a lesson record with outcome `not_taught` is approved. One follow-up per missed period.

```mermaid
stateDiagram-v2
    [*] --> Recorded : lesson record approved as not_taught by system
    Recorded --> ExplanationReceived : record explanation verbal or letter by assistant_academic or deputy_head or head_teacher
    Recorded --> Waived : waive [valid reason and two parties and neither is the teacher] by chief_academic or deputy_head
    ExplanationReceived --> Promised : record promise [date and time in the future] by assistant_academic
    ExplanationReceived --> Waived : waive [valid reason and two parties and neither is the teacher] by chief_academic or deputy_head
    Promised --> Promised : reschedule [history kept and count limited to 2] by assistant_academic
    Promised --> Overdue : promised time passed without report by system
    Overdue --> Promised : reschedule [new date in the future] by assistant_academic
    Promised --> MakeupReported : report make-up lesson given by subject_teacher
    Overdue --> MakeupReported : report make-up lesson given by subject_teacher
    MakeupReported --> Compensated : confirm [approved make-up record and G-NSR and role rule] by chief_academic or deputy_head or assistant_academic
    Promised --> Compensated : confirm without report [reason required and teacher has no working account and approved make-up record] by chief_academic or deputy_head
    Promised --> Waived : waive [valid reason and two parties and neither is the teacher] by chief_academic or deputy_head
    Overdue --> Waived : waive [same rule] by chief_academic or deputy_head
    MakeupReported --> Waived : waive [same rule] by chief_academic or deputy_head
    MakeupReported --> Promised : reject report [reason required] by chief_academic
    Compensated --> Closed : head comment and close by head_teacher
    Waived --> Closed : head comment and close by head_teacher
    Closed --> [*]
```

Rules tied to this diagram:
- "Overdue" is a **derived** state. It is computed from the promised time and the clock in the school timezone. The stored value stays `Promised`. Overdue items drive the red alert (FR-FUP-007).
- Confirmation by `assistant_academic` is allowed only after the teacher's own report exists (second-party rule). `chief_academic` or `deputy_head` may confirm without a report when the teacher has no working account, with a reason and an approved make-up record (BR-020, edge `Promised` to `Compensated`). The case is flagged "confirmed without teacher report".
- `deputy_head` confirms only when no `chief_academic` is available: no holder other than the teacher concerned, or every holder has declared unavailability for lessons (FR-USR-006). Otherwise the function answers `chief_available`.
- **Waiver is the exit for a teacher who has left.** It is allowed from `Recorded`, `ExplanationReceived`, `Promised`, `Overdue` and `MakeupReported`. It needs a reason and two parties with different roles and different people (`chief_academic` and `deputy_head`, in either order), and neither may be the teacher concerned (G-NSR). `Compensated` is kept for a real make-up lesson, so the "delivered including make-up" measure is never inflated by a case that was in fact waived (test T20.6 to T20.9).
- A make-up lesson must itself be a recorded period (a free timetable slot or an extra period) so it appears in the teacher's taught hours.
- The original period stays `not_taught` forever. See the display rule in section 6.
- Limit of 2 reschedules is a default school setting, beyond it `deputy_head` must approve.

## 5. Fallback approver design

Goal: an item must never be stuck because a reviewer is absent, and the mechanism must not rely on information that only the absent reviewer can supply. Decision record: [ADR-0003](../decisions/0003-fallback-approver-design.md).

```mermaid
flowchart TD
    S["Item submitted, clock starts"] --> R1["Level 1 may review at once"]
    R1 --> D1{"Decision made?"}
    D1 -->|"approve or return"| Done["Item Approved or Returned"]
    D1 -->|"not yet"| C2{"Level 2 eligible? delegation, exclusion, vacancy or level 2 deadline"}
    C2 -->|"not eligible"| W2["Level 2 cannot act yet, item stays open to level 1"]
    W2 --> D1
    C2 -->|"eligible"| R2["Level 2 may review as well"]
    R2 --> D2{"Decision made?"}
    D2 -->|"approve or return"| Done
    D2 -->|"not yet"| C3{"Level 3 exists and is eligible? same four tests, level 3 deadline"}
    C3 -->|"exists but not eligible"| W3["Level 3 cannot act yet"]
    W3 --> D2
    C3 -->|"eligible"| R3["Level 3 may review as well"]
    R3 --> D3{"Decision made?"}
    D3 -->|"approve or return"| Done
    D3 -->|"not yet"| C4{"Level 4 exists and is eligible? level 4 deadline"}
    C4 -->|"exists but not eligible"| W4["Level 4 cannot act yet"]
    W4 --> D3
    C4 -->|"eligible"| R4["head_teacher with comment: override approval, flagged"]
    R4 --> Done
    C3 -->|"record type has no level 3"| A["Alert school_admin"]
    C4 -->|"record type has no level 4"| A
```

The drawing shows the longest chain. A record type has only the levels of [roles-and-permissions.md section 6](roles-and-permissions.md#6-approval-chains-and-the-fallback-approver-design): attendance four, lessons and documents three (level 3 is the head override), staff attendance two (level 2 is `head_teacher`, not an override). A level that does not exist for the type leads to the alert. Each "deadline" is the deadline of that level in the table below, counted from submission, and a level that is eligible by delegation, exclusion or vacancy does not wait for it.

Eligibility conditions for a level above 1, any one is enough:

| Path | Condition | Who sets it | Depends on the replaced reviewer's data? |
|------|-----------|-------------|-------------------------------------------|
| Delegation | Previous level has a delegation covering today (FR-USR-006), or `deputy_head` or `head_teacher` declared them unavailable for a date | The reviewer in advance, or leadership | No. Set by the reviewer or by leadership, never by a record the reviewer owes. |
| Timeout | Item pending longer than the SLA for its level | `system` clock | No |
| Exclusion | Previous-level holder is the author or the teacher concerned | `system` from the data | No |
| Vacancy | No active assignment for the previous-level role | `system` | No |

**Deadlines (one rule, counted from submission in school time).** A school hour is a minute of a school day between `day_start` and `day_end` (default 07:30 to 15:30, so **one school day is 8 school hours**). A school day is a date inside a term, not a holiday, whose weekday is in the school's `working_days` (default Monday to Friday, a Saturday school adds 6). Time outside school hours and on non-school days does not count. The clock starts at submission and is not restarted at each level.

| Record type | Level 2 opens after | Level 3 opens after | Level 4 opens after | Stored (school hours) |
|-------------|---------------------|---------------------|---------------------|-----------------------|
| Student attendance | 3 school hours | 1 school day | 2 school days | 3, 8, 16 |
| Lesson record, teaching document | 1 school day | 2 school days | none | 8, 16 |
| Staff attendance | 1 school day (`head_teacher`) | none | none | 8 |

A Friday 14:00 attendance submission (default hours) opens level 2 on Monday 09:00, level 3 on Monday 14:00 and level 4 on Tuesday 14:00, and never on Saturday or Sunday (tests T18.1 to T18.3, T18.14 to T18.18). A school changes a deadline with `school_settings.sla_hours_override`, in school hours. If the opening hours change, the overrides are reviewed with them. Past the last term with a calendar the remaining time counts as elapsed time, so the function always ends. The staff attendance deadline existed only in SQL before and is stated here (OQ-026 is resolved by this rule).

Anti-patterns removed from the source:
- **Absence derived from staff attendance entered by the replaced approver.** Attendance of a discipline master is entered by the other discipline master, or by `deputy_head` (the policy lets the deputy enter rows for discipline masters only, and a school with one discipline master needs no one else). It is informational only. A row entered by the deputy excludes the deputy from reviewing it, so it goes to level 2 (`head_teacher`) at once if no other `deputy_head` exists (tests T10.15 to T10.20).
- **Blind last-resort approval.** The head is the override at the last level but reads approved data only (rule 4 of the roles file). The schema therefore lets the head read an item under review from the moment it is eligible for the head (`private.can_review_now`), not earlier, so the override decision is informed and the comment is not the only evidence (tests T6.13a, T6.15a, T10.19).
- **Auto-approval when the Chief enters.** Replaced by exclusion, which routes to `deputy_head`.
- **Unordered choice between fallbacks.** The order is fixed per record type, so two people do not approve the same item. Approval is a compare-and-set: the first valid decision wins and the other reviewer sees "already reviewed".

## 6. What the user sees for a timetable period (display semantics)

The status of a period is **derived** from the lesson record (if any), the calendar and the follow-up. It is never a single stored flag. Swahili labels are the UI strings.

| Display status | Swahili | Condition | Counts as taught | Counts in the evening report |
|----------------|---------|-----------|------------------|-------------------------------|
| Upcoming | Inakuja | Period end time is in the future | No | No |
| Not entered | Haijajazwa | Period has ended, school day is not a holiday, and no lesson record exists | No | Yes, listed as "not entered" |
| Draft | Rasimu | A draft exists, not submitted | No | Yes, listed as "draft not submitted" |
| Pending review | Inasubiri | Submitted, waiting for a reviewer | Not yet | Listed only when pending longer than the SLA |
| Returned | Imerudishwa | Reviewer returned it with a reason | No | Yes |
| Taught | Imefundishwa | Approved, outcome `taught` | Yes | No |
| Not taught | Haikufundishwa | Approved, outcome `not_taught`, follow-up is `Recorded`, `ExplanationReceived` or `Promised` with the promised time still ahead | No | Yes, with the follow-up state |
| Not taught, make-up reported | Haikufundishwa, fidia imeripotiwa | Follow-up is `MakeupReported`, waiting for confirmation | No | Yes, until confirmed |
| Not taught, overdue | Haikufundishwa, imechelewa | Follow-up is `Promised` and the promised time has passed | No | Yes, red |
| Not taught, compensated | Haikufundishwa, imefidiwa | Follow-up is `Compensated`, or `Closed` after compensation | No on the original day. Yes in the "delivered including make-up" measure | No |
| Not taught, waived | Haikufundishwa, imesamehewa | Follow-up is `Waived`, or `Closed` after a waiver (two parties agreed, for example the teacher left) | No. Not in the "delivered including make-up" measure either | Yes while `Waived` and not yet closed, no after `Closed` |
| Holiday or no school | Likizo | Calendar says no school | Not applicable | No |

Rules:
1. **Not entered is not Not taught.** The first is a gap in the record. The second is a fact that was recorded and approved. Reports never merge them (BR-014).
2. **Compensated does not rewrite history.** On its original day the period stays "not taught", with a green "compensated on <date>" badge. The teacher's delivered-lesson measure counts the make-up on the day it occurred. Two measures are shown side by side: "taught on schedule" and "delivered including make-up".
3. **Pending is not Taught.** Head and leadership figures use approved records only (FR-RPT-008).
4. The evening report (FR-RPT-001) lists Not entered, Draft, Returned, long-Pending, Not taught (open) and Overdue items, grouped by teacher.

These are **12** display statuses for a period. The same pattern applies to attendance: a stream with no record for a school day is "Not entered" (Haijajazwa), never "zero absent".

## 7. Student status

One record per student, held in `students.status` and moved only by recorded events in `student_status_events` ([ADR-0018](../decisions/0018-student-as-central-entity.md), BR-040, BR-041). Nobody edits the status. The actor of every event is `school_admin`. The SQL is `private.student_next_status` and the trigger `private.student_event_before_insert`, tested as T21.2 and T21.26 to T21.46 ([state-diagrams-reference.md section 7](../04-data/state-diagrams-reference.md#7-student-status) lists the evidence line by line).

```mermaid
stateDiagram-v2
    [*] --> Active : "admission or transfer_in by school_admin"
    Active --> Active : "promoted or repeated by school_admin"
    Active --> Transferred : "transfer_out by school_admin"
    Active --> Withdrawn : "discontinued [reason required] by school_admin"
    Active --> Graduated : "graduated by school_admin"
    Active --> Deceased : "deceased by school_admin"
    Transferred --> Active : "readmitted by school_admin"
    Withdrawn --> Active : "readmitted by school_admin"
    Transferred --> Deceased : "deceased by school_admin"
    Withdrawn --> Deceased : "deceased by school_admin"
    Graduated --> Deceased : "deceased by school_admin"
```

Status names and their Swahili labels (for screens, see [students.md](../05-ux/screens/students.md)):

| State | Swahili | Meaning | On the roll |
|-------|---------|---------|-------------|
| Active | Anasoma | The student is at the school | Yes, if an enrolment is open |
| Transferred | Amehamia shule nyingine | Left for another school | No |
| Withdrawn | Ameacha shule | Discontinued, with a reason | No |
| Graduated | Amehitimu | Finished the last form | No |
| Deceased | Amefariki | The school records the death (no detail) | No |

Event kinds and what they do:

| Event kind | Swahili | From | To | Effect on the roll |
|------------|---------|------|----|--------------------|
| `admission` | Kuandikishwa | none | Active | None by itself. The school adds the enrolment |
| `transfer_in` | Amehamia hapa | none | Active | None by itself. The other school is named as free text |
| `promoted` | Amepandishwa darasa | Active | Active | None. A new enrolment for the next year is added separately (reason `promotion`) |
| `repeated` | Amerudia darasa | Active | Active | None. A new enrolment for the next year (reason `repeat`) |
| `transfer_out` | Amehama | Active | Transferred | The open enrolment ends on the event date |
| `discontinued` | Ameacha | Active | Withdrawn | Same. A reason is required |
| `graduated` | Amehitimu | Active | Graduated | Same |
| `deceased` | Amefariki | Active, Transferred, Withdrawn, Graduated | Deceased | Same, if an enrolment is open |
| `readmitted` | Amerudi shuleni | Transferred, Withdrawn | Active | None. The roll does not reopen: `school_admin` adds an enrolment with reason `readmission` |

Guards:
- **G-LEGAL:** the pair (current state, event kind) is in the tables above. Any other pair, a second admission, or any event after `deceased` fails with `illegal_transition`.
- **G-DATE:** the event date is not after the school's today (`future_event`) and not before the previous event (`event_out_of_order`).
- **G-REASON:** `discontinued` has a reason of 3 to 300 characters, with no medical detail (`reason_required`).
- **G-ENROL:** a leaving event is refused when the student was enrolled on or after the event date (`event_before_enrolment_start`).

Notes:
- A new student starts `Active` and must get a first event, `admission` or `transfer_in`, before the save completes. There is no student without history.
- A wrong event is not edited or deleted. A mistaken `transfer_out` or `discontinued` is undone by `readmitted` with a reason. A typo in a reason has no correction path yet (a gap, recorded in the data docs).
- `Graduated`, `Transferred` and `Withdrawn` students keep their marks for the live window (BR-018). They are dropped from the at-risk list, which lists active students only (BR-046).
- Pseudonymisation does not change the state. It clears names, guardians, reasons and the other school name ([retention-and-archive.md](../04-data/retention-and-archive.md) section 4).
- The derived measures are not states. They are computed when read and have no state machine ([derived-student-measures.md](../04-data/derived-student-measures.md)).

