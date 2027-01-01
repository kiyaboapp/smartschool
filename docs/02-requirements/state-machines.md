# State machines

Role codes come from [roles-and-permissions.md](roles-and-permissions.md). Every transition names the **event**, the **actor** (role code or `system`) and the **guard**. In diagrams the label format is `event [guard] by actor`.

Common guard **G-NSR** (no self-review): the reviewer is not the author (`entered_by`) and not the teacher concerned (BR-004).
Common guard **G-ELIG(level)**: the reviewer holds the role for the level and the level is eligible by delegation, timeout, exclusion or vacancy (section 5).

## 1. Student attendance record (one per stream per school day)

```mermaid
stateDiagram-v2
    [*] --> Draft : open form by class_teacher
    Draft --> Draft : mark students by class_teacher
    Draft --> Submitted : submit [all students marked] by class_teacher
    Submitted --> Approved : approve [G-NSR and G-ELIG] by reviewer
    Submitted --> Returned : return [reason required and G-ELIG] by reviewer
    Returned --> Submitted : resubmit [changes saved] by class_teacher
    Approved --> Revising : request correction [reason required] by class_teacher
    Revising --> Approved : approve revision [G-NSR and G-ELIG] by reviewer
    Revising --> Approved : reject revision [reason required and G-ELIG] by reviewer
    Revising --> Approved : withdraw revision by class_teacher
    Approved --> [*]
```

Notes:
- The **reviewer** is `senior_discipline`, falling back per [section 5](#5-fallback-approver-design).
- "All students marked" means every student on the stream roll has exactly one status: present, truant, permitted or sick. Totals are derived, so a mismatch between names and counts cannot be saved (BR-006).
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
    Approved --> [*]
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
    Approved --> [*]
```

- `Superseded` means a newer version went through approval. The old file is kept.
- In the source, "file is optional" for plan flags. Here a document row may exist as a **flag only** (for example "plan exists on paper in the academic office"). Such a row is `Approved` only by `chief_academic` and is shown as "Paper only" in reports.

## 4. Missed-lesson follow-up and compensation

Created by the system when a lesson record with outcome `not_taught` is approved. One follow-up per missed period.

```mermaid
stateDiagram-v2
    [*] --> Recorded : lesson record approved as not_taught by system
    Recorded --> ExplanationReceived : record explanation verbal or letter by assistant_academic or deputy_head or head_teacher
    Recorded --> Waived : waive [valid reason and chief_academic and deputy_head both agree] by chief_academic
    ExplanationReceived --> Promised : record promise [date and time in the future] by assistant_academic
    ExplanationReceived --> Waived : waive [valid reason and both agree] by chief_academic
    Promised --> Promised : reschedule [history kept and count limited to 2] by assistant_academic
    Promised --> Overdue : promised time passed without report by system
    Overdue --> Promised : reschedule [new date in the future] by assistant_academic
    Promised --> MakeupReported : report make-up lesson given by subject_teacher
    Overdue --> MakeupReported : report make-up lesson given by subject_teacher
    MakeupReported --> Compensated : confirm [date and time match a real record and G-NSR] by chief_academic or deputy_head or assistant_academic
    MakeupReported --> Promised : reject report [reason required] by chief_academic
    Compensated --> Closed : head comment and close by head_teacher
    Waived --> Closed : head comment and close by head_teacher
    Closed --> [*]
```

Rules tied to this diagram:
- "Overdue" is a **derived** state. It is computed from the promised time and the clock in the school timezone. The stored value stays `Promised`. Overdue items drive the red alert (FR-FUP-007).
- Confirmation by `assistant_academic` is allowed only after the teacher's own report exists (second-party rule). `chief_academic` may confirm alone when the teacher has no working account, with a reason (BR-020).
- A make-up lesson must itself be a recorded period (a free timetable slot or an extra period) so it appears in the teacher's taught hours.
- The original period stays `not_taught` forever. See the display rule in section 6.
- Limit of 2 reschedules is a default school setting, beyond it `deputy_head` must approve.

## 5. Fallback approver design

Goal: an item must never be stuck because a reviewer is absent, and the mechanism must not rely on information that only the absent reviewer can supply. Decision record: [ADR-0003](../decisions/0003-fallback-approver-design.md).

```mermaid
flowchart TD
    S["Item submitted"] --> L1{"Level 1 reviewer available?"}
    L1 -->|"holds role and is not author and is not on delegation"| R1["Level 1 reviews"]
    L1 -->|"delegated, excluded or vacant"| L2
    R1 --> D1{"Decision"}
    D1 -->|"approve or return"| Done["Item Approved or Returned"]
    D1 -->|"no action before SLA 1"| L2{"Level 2 eligible?"}
    L2 -->|"yes"| R2["Level 2 reviews"]
    R2 --> Done
    L2 -->|"no action before SLA 2"| L3{"Level 3 eligible?"}
    L3 -->|"yes"| R3["Level 3 reviews"]
    R3 --> Done
    L3 -->|"no action before SLA 3"| L4{"Level 4 override?"}
    L4 -->|"head_teacher with comment"| R4["Override approval, flagged"]
    R4 --> Done
    L4 -->|"no such holder"| A["Alert school_admin"]
```

Eligibility conditions for a level above 1, any one is enough:

| Path | Condition | Who sets it | Depends on the replaced reviewer's data? |
|------|-----------|-------------|-------------------------------------------|
| Delegation | Previous level has a delegation covering today (FR-USR-006), or `deputy_head` or `head_teacher` declared them unavailable for a date | The reviewer in advance, or leadership | No. Set by the reviewer or by leadership, never by a record the reviewer owes. |
| Timeout | Item pending longer than the SLA for its level | `system` clock | No |
| Exclusion | Previous-level holder is the author or the teacher concerned | `system` from the data | No |
| Vacancy | No active assignment for the previous-level role | `system` | No |

Defaults: attendance level 2 after 3 school hours, level 3 after 1 school day, level 4 after 2 school days. Lessons and documents: level 2 after 1 school day, level 3 after 2 school days. The "school day" calendar excludes holidays. Defaults are school settings.

Anti-patterns removed from the source:
- **Absence derived from staff attendance entered by the replaced approver.** Attendance of the discipline masters is now entered by the other discipline master, or by `deputy_head`, and is informational only.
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
| Not taught | Haikufundishwa | Approved, outcome `not_taught`, follow-up is `Recorded`, `ExplanationReceived`, `Promised` or `Waived` | No | Yes, with the follow-up state |
| Not taught, overdue | Haikufundishwa, imechelewa | Follow-up is `Promised` and the promised time has passed | No | Yes, red |
| Not taught, compensated | Haikufundishwa, imefidiwa | Follow-up is `Compensated` or `Closed` after compensation | No on the original day. Yes in the "delivered including make-up" measure | No |
| Holiday or no school | Likizo | Calendar says no school | Not applicable | No |

Rules:
1. **Not entered is not Not taught.** The first is a gap in the record. The second is a fact that was recorded and approved. Reports never merge them (BR-014).
2. **Compensated does not rewrite history.** On its original day the period stays "not taught", with a green "compensated on <date>" badge. The teacher's delivered-lesson measure counts the make-up on the day it occurred. Two measures are shown side by side: "taught on schedule" and "delivered including make-up".
3. **Pending is not Taught.** Head and leadership figures use approved records only (FR-RPT-008).
4. The evening report (FR-RPT-001) lists Not entered, Draft, Returned, long-Pending, Not taught (open) and Overdue items, grouped by teacher.

The same pattern applies to attendance: a stream with no record for a school day is "Not entered" (Haijajazwa), never "zero absent".
