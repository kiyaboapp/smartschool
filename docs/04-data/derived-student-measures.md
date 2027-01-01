# Derived student measures

Every per-student number that the system shows is computed from the approved attendance marks and the enrolments. Nothing on this page is stored in a column. The decision is [ADR-0018](../decisions/0018-student-as-central-entity.md) point 4. The SQL is in section 19 of [schema.draft.sql](schema.draft.sql), the thresholds are in the table `student_measure_settings`, and the checks are T21.49 to T21.86 in [rls-tests.sql](rls-tests.sql).

A flag on this page is a **prompt to staff, never a record of fact about a child**. A teacher or master can dismiss it with a written reason.

## 1. What is computed and what is stored

| Item | Kind | Where |
|------|------|-------|
| Marked days, rate per term | View `student_term_attendance` | Computed when read |
| Current absence streak, unexcused days in a window, weekday pattern, recent and previous rate | View `student_attendance_signals` | Computed when read |
| At-risk list with reasons | View `student_at_risk` | Computed when read |
| Enrolment by term and form | View `student_enrolment_terms` | Computed when read |
| Base rows (one per student and marked day) | View `student_attendance_days` | Computed when read |
| Thresholds | Table `student_measure_settings` | **Stored**, one row per school, changed by `school_admin` |
| Dismissal of a flag, with a reason | Table `student_flag_dismissals` | **Stored**, because it is a human decision |

No materialized view exists. Nothing needs a refresh job, and a corrected or revised mark is visible in the next read. Test T21.6 fails if a materialized view or a measure column appears in a base table. The cost is a scan of the student's marks at each read (about 190 rows per student per year at 5 days a week, see [ADR-0010](../decisions/0010-student-and-enrolment-model.md)), served by the index `attendance_marks_student_idx`. If a class list proves slow in the load test, the answer is a function that computes one stream at a time. A materialized view is not an option as it is, because PostgreSQL applies no row level security to a materialized view, so it would break the role rules of section 5.

## 2. Inputs and what counts

- **Input rows:** marks of sessions whose status is `approved` or `revising`, taking the marks of `approved_revision_no`. Draft, submitted and returned sessions do not count, so no number depends on data a reviewer has not approved. While a revision waits, the old approved figures stay in force (BR-009).
- **Marked day:** a day on which the student has a mark in an approved session. Every mark exists because the student was on the roll of that stream that day ([BR-006](../02-requirements/business-rules.md)), so a student who joined mid-term or transferred out mid-term is judged only on the days on their roll. A day with no approved session (not entered, not yet approved, holiday, weekend) is not in any count and is never a penalty.
- **Statuses:** `present`. `truant` is **unexcused**. `permitted` and `sick` are **excused**. The word "sick" is a category only, no diagnosis is stored (BR-012).
- **Term of a day:** the term whose dates contain the day. Terms do not overlap.
- **Windows** count the student's own marked days, newest first, not calendar days. The newest marked day of the student is "now", so the result does not change with the clock and a student with no marks for two weeks is judged on the last marks they have.

## 3. Measures

| Measure | Formula | Output columns | Counted statuses | Setting keys |
|---------|---------|----------------|------------------|--------------|
| Attendance rate per term | `100 x present days / marked days`, rounded to one decimal. With `rate_excludes_excused` true, excused days are removed from the denominator: `100 x present / (marked - excused)` | `student_term_attendance.attendance_rate_pct`, with `marked_days`, `present_days`, `unexcused_days`, `excused_days` | Absent = truant, permitted, sick (default) | `rate_excludes_excused` |
| Consecutive absence | Number of marked days in a row, counted back from the newest marked day, with any status other than `present` | `current_absence_streak_days`, flag `consecutive_flag` when streak >= the key | Truant, permitted and sick all extend a streak (the child is not at school) | `consecutive_absence_days` |
| Repeated absence in a window | Unexcused days among the newest N marked days | `window_unexcused_days`, flag `repeated_flag` when count >= the key | Truant only | `repeated_absence_window_days`, `repeated_absence_count` |
| Truancy pattern | Among unexcused days in the newest N marked days, the weekday with the most of them, and its share of those days | `pattern_unexcused_days`, `top_weekday` (ISO, 1 = Monday), `top_weekday_share_pct`, flag `pattern_flag` when the unexcused days >= the minimum and the share >= the key | Truant only | `pattern_window_days`, `pattern_min_absences`, `pattern_share_pct` |
| Trend | Rate of the newest N marked days minus the rate of the N marked days before them, in percentage points. Each rate uses the rule of the attendance rate. Both windows must be full, otherwise the values are null and no flag is raised | `recent_rate_pct`, `previous_rate_pct`, `rate_drop_points`, flag `trend_flag` when the drop >= the key | As the attendance rate | `trend_window_days`, `trend_drop_points`, `rate_excludes_excused` |
| Low rate | The rate of the term that contains the newest marked day, compared with the floor. Only when the term has at least the minimum number of marked days | `student_at_risk.term_rate_pct`, `low_rate_flag` when rate < the key | As the attendance rate | `rate_floor_pct`, `min_days_for_rate`, `rate_excludes_excused` |
| At risk | At least one of the five flags is true and the student is `active` | One row in `student_at_risk` with `reasons` (`low_rate`, `consecutive_absence`, `repeated_absence`, `truancy_pattern`, `declining_trend`) and `is_dismissed` | See above | All of the above |

Comparisons: "below" is strict for the rate floor (a rate equal to the floor is not flagged), "at least" for every count, share and drop. The rate is rounded to one decimal **before** it is compared and before the drop is computed. The share of the weekday pattern is compared unrounded and shown rounded to whole percent. On a tie between weekdays the lower weekday number is reported.

## 4. Thresholds and their settings keys

The keys are the column names of `student_measure_settings`. A school gets the defaults when it is created. A value outside the range is rejected by a check constraint (T21.72). The count keys cannot exceed their window (T21.73).

| Key | Default | Allowed range | Meaning |
|-----|---------|---------------|---------|
| `consecutive_absence_days` | 3 | 2 to 30 | Streak length that raises the consecutive flag |
| `repeated_absence_window_days` | 20 | 5 to 90 | Window of marked days for repeated unexcused absence |
| `repeated_absence_count` | 5 | 2 to 40 (not above the window) | Unexcused days in that window that raise the repeated flag |
| `pattern_window_days` | 40 | 10 to 120 | Window of marked days for the weekday pattern |
| `pattern_min_absences` | 4 | 3 to 20 (not above the window) | Unexcused days needed before a pattern is reported |
| `pattern_share_pct` | 60 | 40 to 100 | Share of those days on one weekday |
| `trend_window_days` | 20 | 5 to 60 | Size of each of the two windows |
| `trend_drop_points` | 10 | 1 to 50 | Drop in percentage points that raises the trend flag |
| `rate_floor_pct` | 80 | 50 to 99 | Term rate below which the low-rate flag is raised |
| `min_days_for_rate` | 10 | 1 to 60 | Marked days a term needs before the low-rate flag can fire |
| `rate_excludes_excused` | false | true or false | Excused days leave the denominator of every rate |

The defaults are starting points, not findings. They are **not tuned on real Tanzanian school data**, and the correct values need the pilot. Each school sets its own. Only `school_admin` changes them, every change is audited by field name (T21.75), and a change in one school leaves the others untouched (T21.64 to T21.66, T21.74). No number is written in a view: test T21.7 checks that the view definitions name the settings columns.

## 5. Who may read them

The views run as the caller (`security_invoker`), so a reader gets exactly the rows that the marks policy and the student policy allow, and nothing more. There is no separate grant for derived data: a derived result is personal data of the child and follows the marks it comes from ([ADR-0018](../decisions/0018-student-as-central-entity.md) point 4).

| Role | Reads the measures of | Evidence |
|------|------------------------|----------|
| `deputy_head`, `senior_discipline`, `assistant_discipline` | All students of the school | T21.55 |
| `head_teacher` | All students, from approved marks only | T21.56 |
| `class_teacher` | Students with marks in the stream where they are class teacher | T21.57, T21.58 |
| `subject_teacher`, `chief_academic`, `assistant_academic`, `storekeeper`, `duty_teacher` without another role | None | T21.59, T21.60 |
| `school_admin` | None, unless the same person also holds one of the roles above. The role manages records and settings, it is not a marks reader | see the marks policy |
| Another school | None | T21.61, T21.62, T21.81, T21.82 |
| Platform staff | None. Support grants cannot name these views or the marks | see the support grant list |

Two consequences of "the caller's rows":

- A student whose marks lie in two streams (moved or promoted) is measured by each class teacher on the marks of that teacher's own stream only. Leadership sees all marks, so leadership numbers are complete. The screen must say "from the marks you can see". A per-student function for the class teacher over the whole history is not written, and is a possible later decision.
- The list of flagged students shows `student_id` only. Names come from `students`, which each role reads by its own rule.

## 6. Edge cases

| Case | Behaviour |
|------|-----------|
| Transfer in or out mid-term | Only days on the roll have marks, so the rate covers those days. A student who left is no longer `active` and is dropped from the at-risk list (T21.84). Their marks and rates stay readable for the live window |
| Readmission | The student is `active` again and the streak and windows continue from the marks that exist. The gap has no marks and counts as nothing |
| Day with no session | Not counted. It does not break a streak and does not add to one, because a streak counts marked days |
| School holidays and weekends | Not marked days, so a streak can run over a holiday. Example: absent Thursday and Friday before a break and Monday after is a streak of 3 |
| Fewer marked days than a window | The window holds what exists. The repeated and pattern counts then use fewer days. The trend is null, no trend flag |
| Fewer than `min_days_for_rate` days in the term | No low-rate flag, the rate is still shown |
| Every day in the term excused and `rate_excludes_excused` true | The denominator is zero and the rate is null, no low-rate flag |
| Marks corrected after approval | A revision changes the numbers when it is approved, and not before (BR-009) |
| Marks archived after the live window | The marks are deleted by the archive job ([retention-and-archive.md](retention-and-archive.md) section 2), so the per-student measures of an archived year cannot be recomputed. Only the sex and stream counts in `attendance_summaries` remain. Reports for old years use the summaries |
| Pseudonymised student | The measures still compute from the marks while they exist, but the flagged student has no name. After the marks are archived there is nothing left to compute |
| Dismissed flag | `is_dismissed` is true when a dismissal is dated on or after the newest absent day. The comparison is by calendar day, not by approval time: a later absence day brings the flag back (T21.78, T21.79, T21.96), but an absence on the dismissal day itself, or an older day approved late, does not. A class teacher of a former stream sees the signals but not the dismissals, so a flag the head dismissed can show again for that teacher. The dismissal is kept with its reason |
| Two rules fire | One row, several entries in `reasons` |

## 7. Punctuality: not measured

**Decision: punctuality is not a measure in this version.** The student attendance status has four values, `present`, `truant`, `permitted` and `sick`, and no `late` value (test T21.5). Lateness of a student is not recorded anywhere, so a punctuality rate would have no input. The value `late` in `staff_presence` is for staff only and must not be reused. To add it later, the attendance status would get a fifth value, BR-006 (totals equal the sum of the statuses), the summaries table, the counts view and the marking screens would change, and a setting for how many late arrivals equal an absence would be needed. That is a scope change for a school to ask for, and it is not planned.

## 8. Examples that the tests check

Fixtures of T21: 40 approved school days for students D-01 to D-05, default thresholds.

| Student | Marks | Result |
|---------|-------|--------|
| D-01 | Truant on the 4 newest days, present before | Streak 4, flag `consecutive_absence`. Recent rate 80.0 against 100.0 before, drop 20, flag `declining_trend`. Repeated count 4 of 5, no flag (T21.49, T21.51) |
| D-02 | Always present | Streak 0, rate 100.0, no flag (T21.52) |
| D-03 | Truant on every Monday, 8 in 40 days | Pattern: 8 unexcused, weekday 1, share 100, flag `truancy_pattern`. Term rate 80.0 is not below 80, so no low-rate flag (T21.53) |
| D-04 | Permitted on the 10 oldest days | Rate 75.0, flag `low_rate`. With `rate_excludes_excused` true the rate is 100.0 and the flag goes (T21.50, T21.69) |
| D-05 | Sick on 6 of the newest 18 days | Recent rate 70.0, previous 100.0, drop 30.0, flag `declining_trend`. Term rate 85.0 (T21.54) |

With `consecutive_absence_days` raised to 5 in school A, D-01 keeps only `declining_trend` while school B, with the default, still flags its own student for a streak of 4 (T21.65, T21.66).

## 9. Not decided

- Whether the class teacher needs the measures over the full history of a student who changed stream. It needs a function with an explicit check, see section 5.
- The default values, until real data exist.
- Whether a flag should notify anyone. Today it is a list that staff open. Notifications to staff or guardians are not part of this version, and parent SMS stays off by default (ADR-0013, OQ-015).
