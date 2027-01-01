# Retention and archive

How the 50 tables age. The policy is [ADR-0011](../decisions/0011-retention-and-archive.md) and the privacy reasoning is in [privacy-and-data-protection.md](../03-architecture/privacy-and-data-protection.md) section 5. All periods are **provisional defaults** until a lawyer answers OQ-006. They are school and platform settings (`school_settings.live_window_years`, `audit_retention_years`), so the answer changes a value, not code.

What exists in the draft SQL and what does not:

| Piece | Status |
|-------|--------|
| `private.archive_attendance_before(school, cutoff, dry_run)` | In the schema and tested (T16.3 to T16.8) |
| `private.pseudonymise_student(school, student)` | In the schema and tested (T16.9, T21.85, T21.86). Also removes guardians, dismissals and the free text of events |
| `schools.legal_hold` | In the schema, honoured by the archive function (T16.4) |
| `private.ensure_audit_partition(month)` | In the schema. Creates 15 partitions at migration time |
| Clearing notes of old lesson records, follow-ups and review reasons | Designed below, **not yet written** |
| Partition drop, receipt, token and outbox cleanup | Designed below, **not yet written** |
| Scheduler that calls all of the above | **Not built** (decision: see section 5) |
| File removal in the `teaching` bucket | **Not built** (storage API, not SQL) |

## 1. Tiers per table

Live means full detail for the current and previous `live_window_years` academic years (default 2). Archive means summaries only, no names, notes cleared. "Forever" means for the life of the school contract, not beyond it.

| Table | Live | After the live window | Deleted |
|-------|------|-----------------------|---------|
| `schools`, `school_settings`, `academic_years`, `terms`, `levels`, `streams`, `subjects`, `class_subjects`, `topics`, `subtopics`, `periods`, `holidays`, `review_chains` | Forever | Unchanged. No personal data | At school exit |
| `timetable_slots`, `duty_roster` | Live window | Kept as structure. The teacher is a membership id, a label in history | At school exit |
| `profiles`, `memberships` | While employed | Name stays as a label because history points to it (ADR-0011 item 4) | At school exit or on a verified request |
| `profile_contacts` | While employed | Phone and email cleared after the retention period after deactivation | Cleared, row removed |
| `role_assignments`, `delegations` | Live window | Kept closed (no personal data beyond the membership id) | At school exit |
| `platform_admins`, `recovery_codes` | While the role lasts | Codes removed when used or replaced | On removal of the role |
| `support_grants` | 7 days at most | Kept with the audit trail for the audit period | With the audit period |
| `students` | While enrolled, plus the live window after the last enrolment ended | **Pseudonymised**: `first_name` becomes `Student`, `middle_name` is removed, `last_name` becomes a code (so `full_name` becomes `Student <code>`), admission number becomes a hash, date of birth removed. A school can choose to keep a former-student register, which needs its own legal basis (OQ-006) | Only by a verified deletion request, or at school exit |
| `student_status_events` | Live window | Kept as kind, dates and states for counts of transfers, graduations and discontinuations. **`reason` and `other_school_name` are cleared** when the student is pseudonymised (T21.86) | At school exit |
| `guardians`, `student_guardians` | While the student is on roll, plus the live window | **Deleted** when the student is pseudonymised: the links go, and a guardian linked to no other student goes too (T21.85). The paper consent form is the school's own record and outside the system | At school exit, or on a verified request by the guardian |
| `student_flag_dismissals` | Live window | **Deleted** when the student is pseudonymised (the reason is free text) | At school exit |
| `student_measure_settings` | Forever | Unchanged. Thresholds only, no personal data | At school exit |
| `enrolments` | Live window | Kept (stream and dates, no name once the student is pseudonymised). Form and term are derived from them by the view `student_enrolment_terms` | At school exit |
| `attendance_sessions` | Live window | Kept. Holds state and dates, no names | At school exit |
| `attendance_marks` | Live window | **Deleted** after the archive function proves that `attendance_summaries` reproduces the counts. The per-student derived measures are computed from these marks, so they exist for the live window only and cannot be recomputed for an archived year ([derived-student-measures.md](derived-student-measures.md) section 6) | Deleted |
| `attendance_summaries` | Forever | Kept. Counts per stream, day, sex and status. With very small classes a row can point at one person, so the policy does not show it to subject teachers or the storekeeper | At school exit |
| `absentee_followups` | Live window | Kept as contact kind, outcome and dates. `note` is cleared when the student is pseudonymised (test T16.9a). Rows follow the student: they are not shown once the student is pseudonymised and the marks behind them are archived | At school exit |
| `staff_attendance` | Live window | Kept as counts by reason category. Rows of people who left are reduced to counts | At school exit |
| `lesson_records`, `exercises` | Live window | Kept. **`note` cleared.** `pending_revision` and `revision_reason` cleared | At school exit |
| `lesson_followups`, `followup_events` | Live window | Kept. `note`, `waiver_reason` and `head_comment` cleared, state and dates stay for counts | At school exit |
| `review_events` | Live window | **`reason` cleared** (it may hold a name by accident). Level, basis and decision stay | At school exit |
| `documents`, `document_versions` | Live window | Metadata stays (title, subject, stream, term, status). **The file is removed** from storage and `storage_path` is kept as a tombstone | At school exit |
| `announcements`, `duty_reports` | Current year plus one | Deleted | Deleted |
| `notifications` | 90 days | Deleted | Deleted |
| `notification_outbox` | 30 days after the last status change | Deleted | Deleted |
| `device_tokens` | Until sign-out or 60 days idle | Deleted | Deleted |
| `client_requests` | 30 days | Deleted | Deleted |
| `evening_reports` | Current term | Deleted, the counts live in the summaries | Deleted |
| `audit_log` | `audit_retention_years` (default 5) | Partition dropped | Dropped by month |

## 2. The attendance archive job

`private.archive_attendance_before(p_school, p_cutoff, p_dry_run)` implements steps (a) to (d) of ADR-0011 item 2 for attendance.

1. Skip the school when `schools.legal_hold` is true. It returns zeros (T16.4).
2. For each session before the cutoff with status `approved`, compare per sex the count of marks of the approved revision and the count of `present` with the stored summary row. Any difference or a missing summary row excludes the session. It stays untouched and is counted as checked but not archived (T16.5).
3. With `p_dry_run = false`, delete all marks of the archived sessions (every revision) and write one audit row `retention.attendance_archived` with the count only (T16.6 to T16.8).
4. The function is a definer owned by the migration role. Users cannot execute it (T16.1). The scheduled job role will be granted execute on it when that role exists.

Order of work at the start of each academic year: dry run and review of the printed counts, then the real run per school, then `pseudonymise_student` for students whose last enrolment ended before the window, then clearing of notes (below). A restore drill is required before the first real run (`docs/08-operations/backup-and-restore.md` will hold the procedure, later pass).

## 3. Designed, not yet written

The statements below are the intended content of further `private.archive_*` functions. They are sketches to be turned into tested functions, not part of the validated schema.

```sql
-- notes of lesson records, follow-ups and review reasons outside the live window
update public.lesson_records set note = null, revision_reason = null, pending_revision = null
 where school_id = :school and occurrence_date < :cutoff and status in ('approved');
update public.lesson_followups set waiver_reason = null, head_comment = null
 where school_id = :school and closed_at < :cutoff;          -- constraints need relaxing: see note
update public.followup_events set note = null where school_id = :school and at < :cutoff;
update public.review_events set reason = null where school_id = :school and at < :cutoff;

-- operational rows
delete from public.client_requests    where created_at < now() - interval '30 days';
delete from public.device_tokens      where last_seen_at < now() - interval '60 days';
delete from public.notification_outbox where created_at < now() - interval '30 days' and status <> 'pending';
delete from public.notifications      where created_at < now() - interval '90 days';

-- audit: drop whole partitions older than the retention period
alter table public.audit_log detach partition public.audit_log_2021_12;   -- then drop table
```

Notes for whoever writes them:

- `lesson_followups.waiver_reason` and `head_comment` have length checks (10 to 500). Clearing needs the checks to allow null together with the state checks already there (`waived` requires a reason, `closed` requires a comment). The clean solution is a `notes_cleared_at` column and relaxing the two checks when it is set.
- `review_events.reason` is required for returns and overrides by a check. The same `notes_cleared_at` approach applies.
- Deleting from protected tables needs a definer function, because users have no privilege and the delete guard trigger blocks the `authenticated` role. The job role calls functions, it never deletes directly.
- Detach before drop keeps the partition available for a last export. The default partition `audit_log_default` must stay empty. A check that it is empty belongs in monitoring.

## 4. Students, people and requests

| Case | Procedure |
|------|-----------|
| Student leaves the school (transfer out, discontinuation, graduation) | The event ends the enrolment. The record stays readable by the same roles for the live window, the derived flags stop (active students only). Guardian contact is not used after the student leaves, and the school may remove it earlier on request |
| Student leaves the live window | `pseudonymise_student`: name, admission number, date of birth, guardians, dismissals and event free text go. Marks are already gone. Summaries keep counts |
| Data subject (guardian for a child) asks for access or correction (FR-PRV-003) | Access: `school_admin` reads the student, guardians, events, enrolments and marks, and the derived measures are computed at that moment and handed over with the data. Correction of name parts, guardians and enrolments by `school_admin`. A wrong event is undone by a later event (append only), a typo in its reason has no function yet. Procedure in `docs/08-operations/data-subject-requests.md`, later pass |
| Data subject asks for deletion | `pseudonymise_student` (which now also removes the guardians) plus removal of the name from `announcements` and `duty_reports` text if present. Audit row with the request id, no name. A lawyer decides when the school must refuse (OQ-006) |
| Staff member leaves | Deactivate the membership (assignments close, audit row). After the retention period clear `profile_contacts`. The name stays in history |
| School exit (FR-SCH-004) | Export all tables of the school as CSV and PDF to the `exports` bucket, a `school_admin` downloads through a signed link, then delete the rows of the school in foreign-key order and the files of the school. Backups age out in 35 days at most ([file-storage.md](../03-architecture/file-storage.md) section 9). A confirmation letter is issued |
| Legal hold | `platform_admin` sets `schools.legal_hold` on written request of the school. Logged |

## 5. Scheduling

The schedule is not decided. Candidates: a database scheduler extension (for example `pg_cron`, availability on the chosen plan to be verified before use), a scheduled server function calling the definer functions with the service role, or an external scheduler. Whatever is chosen, the job must run as a dedicated role, log counts to the audit log, and alert on failure. The decision belongs to `docs/06-delivery/environments-and-ci.md` (later pass) and is recorded as a dependency here.

## 6. Tests

| Test | Proves |
|------|--------|
| T16.3 | The dry run counts every approved session as provable from its summary and deletes nothing |
| T16.4 | A legal hold stops the job |
| T16.5 | A session whose summary does not reproduce the marks is not archived |
| T16.6, T16.7 | The real run deletes marks of approved sessions and keeps every summary row |
| T16.8 | The audit row holds a count only |
| T16.9 | Pseudonymisation removes the name and the admission number |
| T21.85, T21.86 | Pseudonymisation removes the guardian link and the orphaned guardian, and clears reason and other school name of the events |
| T13.14 | The audit log contains no student name and no reason text |
| Missing | Reports for an archived year still run from the summaries (needs the report functions), clearing of notes, partition drop, the restore drill |
