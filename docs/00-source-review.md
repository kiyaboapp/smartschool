# Source review: SRS v7.0 (Swahili)

This is a critical review of the source document "Smart School: Mfumo wa Usimamizi wa Shule, Mahitaji ya Mfumo (SRS), Toleo 7.0, Desemba 2026". The source is treated as **untrusted input**: a list of ideas and intentions, not a specification. The SRS text is not redistributed in this repository. Locations below use the source's own requirement IDs (A1 to F5), section topics, and SQL object names.

## How to read this review

| Field | Meaning |
|-------|---------|
| ID | `SR-NNN`. Stable. Other documents may cite it. |
| Type | `contradiction` (two parts of the source disagree), `gap` (something needed is missing), `ambiguity` (two readings are possible), `risk` (legal, security, delivery or operational danger) |
| Sev | `High` (would cause wrong data, a legal problem or a blocked workflow), `Med` (causes rework or confusion), `Low` (cosmetic or cheap to fix) |
| Decision | What this repository does instead, with a link to the requirement, rule, ADR or open question |

Sources of evidence: the digest of the SRS taken during planning, the SQL appendix as described in the digest, and the user's instruction not to trust the source logic. Findings about SQL behaviour that were not re-run against the source file (it is not in this repository) are marked **(reasoned)**. Everything in the replacement schema is validated on a real PostgreSQL instance in the data phase (see [docs/README.md](README.md), section 04-data).

Summary: 57 findings (SR-001 to SR-057). They cover every problem noticed during the first reading of the source (schema naming and ordering, key mismatches, ID disorder, missing entities, role contradictions, fallback deadlock, offline, multi-country law, accounts and 2FA, textbooks, sex field, document date, plan size, free tier, teacher-role coupling, display semantics, compensation history, evening report time) plus further issues found by reasoning through the flows, the SQL structure and the legal setting.

## A. Database and SQL appendix

| ID | Source location | Type | Sev | Finding | Decision | Why |
|----|-----------------|------|-----|---------|----------|-----|
| SR-001 | SQL appendix, files `nundu_schema_v5.sql` and `02_ufidiaji.sql` | ambiguity | High | Two schema files with different names. The appendix mixes "v5" with later fixes. Nobody can say which is canonical, and the tables list in the body does not say which file it follows. | One canonical schema source built by ordered migrations. No patch files that redefine objects ([NFR-MNT-001](02-requirements/non-functional.md), [NFR-MNT-002](02-requirements/non-functional.md)). | A reader who applies both files in the wrong order gets a different database. Version drift is a defect. |
| SR-002 | SQL appendix, order of creation | contradiction | High | `lesson_followups` is created late, after objects that use it. The audit trigger is attached in a separate later step. The appendix is not shown to run on an empty project **(reasoned)**. | The draft schema is one ordered file that is executed end to end on a real PostgreSQL before it is committed. Tables first, then functions, then triggers, then policies. | A setup guide whose SQL fails half way leaves a school with a broken database. |
| SR-003 | SQL appendix, policies `i` and `u` | risk | Med | Policies are dropped and recreated in a loop, which hides which policy is current and can open a window with no policy (or with none applied) **(reasoned)**. | Policies are declared once, by name, per table. Migrations never loop over `drop policy`. Tenant tests check every table ([NFR-SEC-002](02-requirements/non-functional.md)). | Security rules must be readable and reviewable as data, not produced by a loop. |
| SR-004 | SQL appendix, `staff_attendance` insert | risk | Med | Rows are inserted positionally (no column list). Any later column breaks or silently misaligns the insert **(reasoned)**. | Every insert names its columns. Enforced in review ([NFR-MNT-001](02-requirements/non-functional.md)). | Positional inserts are a classic source of silent data corruption after a schema change. |
| SR-005 | Tables `attendance` and `absent_students` | contradiction | High | `attendance` has primary key (stream_id, day). The child table references (school_id, stream_id, day). A foreign key must match a unique key, so either the parent needs a unique (school_id, stream_id, day) or the child needs a different reference **(reasoned)**. | One surrogate `id` primary key per attendance record plus a unique (stream, date) constraint. Children reference the `id`. School ownership is checked by a composite key or trigger in the data design ([BR-010](02-requirements/business-rules.md), [BR-001](02-requirements/business-rules.md)). | Keys that do not line up mean the constraint either fails or does not protect the tenant boundary. |
| SR-006 | Policy on `absent_students` | contradiction | High | Inserts are allowed only while `follow_up` is null. Later flows update follow-up fields. The two rules conflict, so a follow-up could never be saved or the insert rule is bypassed **(reasoned)**. | Absentee marks and discipline follow-up are separate concepts and separate tables. Marks are written once per submission. Follow-up is its own entity with its own permissions ([FR-ATT-006](02-requirements/functional.md), [FR-ATT-007](02-requirements/functional.md)). | One table with mixed lifecycles needs contradictory policies. |
| SR-007 | Database tables list | gap | High | Tables listed: schools, profiles, user_roles, streams, duty_roster, subjects, topics, subtopics, timetable, holidays, attendance, absent_students, staff_attendance, staff_absences, lesson_records, lesson_followups, teaching_documents, announcements, audit_log. Missing: academic year, term, class, student, enrolment, period grid, delegation, notification, settings. | The new data model adds them ([FR-ORG-001](02-requirements/functional.md), [FR-STU-001](02-requirements/functional.md), [FR-STU-002](02-requirements/functional.md), [FR-USR-006](02-requirements/functional.md)). Mapped in section H below. | Without year, term and students there is no honest history, no promotion and no proper "enrolled" number. |
| SR-008 | Trigger `set_enrolment` | risk | High | Enrolment is copied onto the stream record when attendance is inserted, so a later change to the roll is invisible and the figure cannot be reproduced. Counts are typed, not derived **(reasoned)**. | Enrolment is derived from enrolment rows active on the date. Attendance totals are derived from per-student marks ([BR-006](02-requirements/business-rules.md), [BR-017](02-requirements/business-rules.md)). | A report that cannot be reproduced is not evidence. |
| SR-009 | SECURITY DEFINER helpers (`my_school`, `has_role`, `is_senior`, `on_duty`, `role_absent`, `can_review_*`, `school_today`) | risk | High | Functions that run with the owner's rights are used inside policies. If the search path is not pinned or a function trusts a caller argument, a user can read or act across schools. The source does not state search path, ownership or grants **(reasoned)**. | [NFR-SEC-003](02-requirements/non-functional.md): fixed search path, schema-qualified names, no caller-supplied tenant, minimal grants, tests that try to abuse each function. | A privileged helper is the most common place for a tenant leak. |
| SR-010 | RPCs `review_attendance`, `review_lesson`, `review_document`, `add_follow_up`, `save_staff_attendance`, `save_followup`, `confirm_compensation`, `head_comment` | risk | Med | State changes are RPCs that also enforce rules. Two reviewers acting at once is not addressed, and names such as `add_follow_up` and `save_followup` suggest duplicate or overlapping entry points. | Review is compare-and-set, first valid review wins ([BR-029](02-requirements/business-rules.md)). One function per transition, listed in the state machines ([state-machines.md](02-requirements/state-machines.md)). | Concurrent reviewers and duplicate endpoints produce double approvals. |
| SR-011 | Storage bucket `teaching`, path `school_id/teacher_id/filename` | risk | Med | A file name in the path allows overwrite and collision, leaks a teacher's own file names into paths, and a path scheme alone is not access control. Type and size are not restricted. | Path `school_id/teacher_id/document_id` with storage policies that check membership, type and size, and signed links that expire ([FR-DOC-004](02-requirements/functional.md), [NFR-SEC-007](02-requirements/non-functional.md), [FR-DOC-007](02-requirements/functional.md)). | A private bucket is only private if its policies are tested. |
| SR-012 | Table `audit_log` | risk | Med | The audit trigger is generic. A generic row trigger normally copies old and new rows into the log, including names and reasons, so the log becomes a second uncontrolled copy of personal data **(reasoned)**. | Append-only log of identifiers and event types only ([FR-AUD-001](02-requirements/functional.md), [NFR-PRI-006](02-requirements/non-functional.md), [BR-019](02-requirements/business-rules.md)). | An audit log must not widen the privacy exposure it is meant to control. |
| SR-013 | Report functions (`absent_names`, `missed_lessons`, `teaching_report`, `topic_coverage`, `attendance_report`, `missed_report`) | ambiguity | Low | Two similar names (`missed_lessons`, `missed_report`). Unknown whether they filter by approval state, so pending data could reach the Head. | Reports use approved data, with pending and returned counted separately ([BR-032](02-requirements/business-rules.md), [FR-RPT-007](02-requirements/functional.md)). | See SR-031. |

## B. Requirements list and numbering

| ID | Source location | Type | Sev | Finding | Decision | Why |
|----|-----------------|------|-----|---------|----------|-----|
| SR-014 | Requirement IDs C4, D5, D6 | contradiction | Low | IDs appear out of order (C4 after C7, D5 and D6 after D10). Readers and testers cannot tell if they are later additions or moves. | New scheme `FR-<AREA>-NNN`, IDs never reused or renumbered ([README of requirements](02-requirements/README.md)). Out-of-order source IDs are mapped in section H. | Stable, meaningful IDs make traceability possible. |
| SR-015 | Missing C8, D11 | gap | Low | There is no C8 or D11 while the later IDs imply one. It is unknown whether requirements were deleted. | Recorded as "no requirement existed". No invented content. The gaps that matter (Head follow-up of attendance) are replaced by new requirements, see SR-016. | Guessing what a missing ID meant would be false traceability. |
| SR-016 | C-series, Head role | gap | Med | No requirement lets the Head act on attendance follow-up. The Head "approves nothing" yet is the last step of every flow. | The Head sees approved attendance and comments on missed-lesson cases and closes them ([FR-ATT-009](02-requirements/functional.md), [FR-FUP-006](02-requirements/functional.md), [BR-026](02-requirements/business-rules.md)). An emergency override exists but is explicit and logged ([BR-030](02-requirements/business-rules.md)). | Each role needs a defined effect. |
| SR-017 | Source IDs in general | gap | Med | Requirements mix "shall" statements, descriptions and implementation notes (table names, functions). No priority, release or test for any requirement. | Each FR has MoSCoW priority and a release. Each Must has an acceptance test ([NFR-MNT-003](02-requirements/non-functional.md), [acceptance-criteria.md](02-requirements/acceptance-criteria.md)). | Unprioritised requirements cannot be planned. |
| SR-018 | Acceptance tests (6) | gap | Med | Only six tests exist for a system with dozens of behaviours. None for offline, reset, fallback, reports or the missed-lesson flow. | Tests expanded to Given/When/Then for every Must ([acceptance-criteria.md](02-requirements/acceptance-criteria.md)). The six source tests are AT-001 to AT-006. | Untested requirements are wishes. |

## C. Domain model and calendar

| ID | Source location | Type | Sev | Finding | Decision | Why |
|----|-----------------|------|-----|---------|----------|-----|
| SR-019 | B1, tables `streams`, `absent_students` | gap | High | No academic year, term, class (form) or student entity. Students exist only as free-text names among absentees. No enrolment history, promotion or transfer. | Year, term, class, stream, student and enrolment entities ([FR-ORG-001](02-requirements/functional.md), [FR-ORG-002](02-requirements/functional.md), [FR-STU-001](02-requirements/functional.md) to [FR-STU-004](02-requirements/functional.md), [BR-017](02-requirements/business-rules.md)). | Free-text names cannot be counted, corrected, deduplicated or archived. |
| SR-020 | B1, Tanzania calendar | gap | Med | Two terms, Form I to VI, O-level and A-level, NECTA exam cycle not modelled. | Modelled as data: terms per year (default two), forms I to VI, levels ([FR-ORG-001](02-requirements/functional.md), [FR-SCH-002](02-requirements/functional.md), [OQ-011](01-vision-and-scope/open-questions.md), [tanzania-context.md](01-vision-and-scope/tanzania-context.md)). | Rules that assume a calendar must not hard-code it. |
| SR-021 | B2, timetable | gap | Med | No period grid, no effective dates, no clash detection, no substitute or cancelled period, no versioning per term. The `timetable` table is a flat list. | [FR-ORG-005](02-requirements/functional.md), [FR-ORG-009](02-requirements/functional.md). A lesson record is per timetable occurrence. | Without cover and cancellations, every substitution looks like a missed lesson. |
| SR-022 | Attendance definition | ambiguity | Med | Attendance is "a count per stream plus names of absentees", once per day. Boarding, Saturday classes and multiple marks per day are not mentioned. | Once per day per stream, Monday to Friday, day schools in R1. Other patterns are out of scope ([AS-08](01-vision-and-scope/assumptions.md), [AS-09](01-vision-and-scope/assumptions.md), [OQ-018](01-vision-and-scope/open-questions.md), [OQ-019](01-vision-and-scope/open-questions.md)). | Stating the model prevents a silent wrong fit. |
| SR-023 | Reports, sex M/F | ambiguity | Low | Sex stored as M or F only and all reports split M and F. | M and F only in R1 to R3, because official returns use them. Recorded as a deliberate limitation ([BR-016](02-requirements/business-rules.md), [OQ-005](01-vision-and-scope/open-questions.md)). | Matches the official forms. Revisit if the law or forms change. |
| SR-024 | Business rule "enrolled = present + truant + permitted + sick" | ambiguity | Med | The rule needs four statuses by sex. It is unclear who is "enrolled" on a given day (transfers, new joiners mid-term) and what "truant" means in the statuses. | Enrolled is derived from active enrolments on that date. Status set defined in [glossary](01-vision-and-scope/glossary.md). A mismatch is impossible by construction ([FR-ATT-002](02-requirements/functional.md), [BR-006](02-requirements/business-rules.md)). | Validation after the fact is weaker than a model with no mismatch. |

## D. Roles, approval, authority

| ID | Source location | Type | Sev | Finding | Decision | Why |
|----|-----------------|------|-----|---------|----------|-----|
| SR-025 | Roles, Chief Academic Master, D-series | contradiction | High | Chief Academic "enters all teaching info" and also "confirms what the Assistant enters". The approval flow says the Assistant enters and the Chief approves. If the Chief enters, the record is auto-approved, which removes review. | Entry and review are separate duties. The author never reviews their own record. A Chief entry goes to the fallback reviewer ([ADR-0002](decisions/0002-canonical-role-model.md), [BR-004](02-requirements/business-rules.md), [state-machines.md](02-requirements/state-machines.md)). | Auto-approval defeats the purpose of review. |
| SR-026 | Role `academic` in SQL | risk | High | One `academic` role has a `for all` policy on timetable and can edit teacher profiles. The Chief and the Assistant are collapsed into it, so the Assistant (who "approves nothing") can change the timetable and profile data **(reasoned)**. | Twelve canonical roles with least privilege, permission matrix role by entity by action ([roles-and-permissions.md](02-requirements/roles-and-permissions.md), [ADR-0002](decisions/0002-canonical-role-model.md)). Only `school_admin` and `chief_academic` edit the timetable, and profile edits belong to `school_admin`. | A broad `for all` policy is a privilege escalation path. |
| SR-027 | Roles list | contradiction | Med | "Head teacher / IT admin ("Admin Mkuu")" merges a leadership job with an administrative function. Head "approves nothing" yet is the final step in both flows. | `school_admin` (account and setup) is separate from `head_teacher` (oversight, comment, override). One person may hold both ([ADR-0002](decisions/0002-canonical-role-model.md)). | A head who is locked out by being the only admin is a support problem. |
| SR-028 | Roles, subject teacher | contradiction | Low | The subject teacher "enters nothing" but the source has a "My information" page and teachers need to confirm make-ups. | Every staff membership has baseline read capabilities ([FR-LES-009](02-requirements/functional.md)). The subject teacher records lessons when mode allows (`teacher_self` or `both`, [FR-LES-007](02-requirements/functional.md), [OQ-009](01-vision-and-scope/open-questions.md)) and acknowledges make-ups ([FR-FUP-004](02-requirements/functional.md)). | A read-only teacher cannot fulfil the missed-lesson flow. |
| SR-029 | C3, fallback approvers; `role_absent` helper | contradiction | High | "Absence" of the approver is derived from that day's staff attendance, which is entered by the discipline master, who is the reviewer being replaced. If the reviewer is absent, nobody entered the record, so the fallback never activates: deadlock **(reasoned)**. | Fallback by delegation, timeout, exclusion and vacancy, never by the replaced reviewer's own data ([ADR-0003](decisions/0003-fallback-approver-design.md), [state-machines.md section 5](02-requirements/state-machines.md#5-fallback-approver-design), [BR-028](02-requirements/business-rules.md), [FR-STF-005](02-requirements/functional.md)). | A mechanism must not depend on information that only the absent person can supply. |
| SR-030 | Requirement "every teacher must have the teacher role" | risk | Med | Staff attendance counts only people with the role "teacher", so non-teaching or leadership staff are excluded and forgetting the role removes someone from the count. | The staff attendance population is every active staff membership, independent of role ([FR-STF-004](02-requirements/functional.md), [ADR-0002](decisions/0002-canonical-role-model.md)). | Coupling a report population to a permission role creates silent gaps. |
| SR-031 | Head and Deputy visibility; acceptance test 4 | ambiguity | Med | "Attendance not approved by Discipline is invisible to the Head" conflicts with the Head's need to see problems, and with the Deputy who sees everything. | Head sees approved figures and counts of pending and returned by status. Deputy sees all states ([FR-ATT-009](02-requirements/functional.md), [OQ-021](01-vision-and-scope/open-questions.md)). | Visibility of the existence of a gap is not the same as seeing unapproved numbers. |
| SR-032 | Editing an approved teaching record "sends it back to pending" | contradiction | Med | While the record is pending again, reports lose a fact that was already approved, and the approver could be the same person. | Editing creates a revision. The last approved version stays effective until the revision is approved ([BR-009](02-requirements/business-rules.md), [FR-LES-008](02-requirements/functional.md), [FR-ATT-010](02-requirements/functional.md)). | Data must not vanish from reports because someone fixed a typo. |
| SR-033 | Approval, "approver cannot change figures" | gap | Low | No minimum content for the return reason, and no rule for who may return what. | Reason is mandatory, at least 10 characters ([BR-005](02-requirements/business-rules.md)). | A return without a reason teaches nothing. |
| SR-034 | D-series, `confirm_compensation` | gap | Med | Compensation can be confirmed by the academic office. It is not stated whether the same person who recorded the promise may confirm it. Open question in the source: may the Assistant confirm alone, must the teacher confirm? | The confirmer is never the teacher. `assistant_academic` confirms only under the second-party rule ([BR-020](02-requirements/business-rules.md), [FR-FUP-004](02-requirements/functional.md), [FR-FUP-005](02-requirements/functional.md), [OQ-017](01-vision-and-scope/open-questions.md)). | Four-eyes control on a record that may affect a teacher's standing. |

## E. Display semantics and missed-lesson flow

| ID | Source location | Type | Sev | Finding | Decision | Why |
|----|-----------------|------|-----|---------|----------|-----|
| SR-035 | Business rule "not entered or not approved must display differently from not taught" | ambiguity | High | The rule names three conditions but gives no definition or colour or count rules. The source test 6 says a missing period appears as "not entered" in the evening report. | "Not entered", "Not taught", "Pending" and "Compensated" are separate, derived display states ([ADR-0004](decisions/0004-not-entered-semantics.md), [BR-013](02-requirements/business-rules.md), [BR-014](02-requirements/business-rules.md), [state-machines.md section 6](02-requirements/state-machines.md#6-what-the-user-sees-for-a-timetable-period-display-semantics)). | A blank must never read as "not taught" or as zero. |
| SR-036 | Missed-lesson flow, "compensated lesson stays as not taught" | contradiction | Med | Compensation is confirmed, yet the original period stays "not taught". Without a rule the report shows a lesson as both missed and made up, and teaching hours are double counted. | The original period keeps "Not taught" with a "compensated on DATE" badge. The make-up is its own lesson record in a free slot ([BR-022](02-requirements/business-rules.md), [BR-023](02-requirements/business-rules.md), [FR-FUP-010](02-requirements/functional.md)). | History stays honest, and coverage counts the make-up once. |
| SR-037 | Missed-lesson flow, "Promised / Overdue" | gap | Med | No rule for a promised time in the past, for rescheduling, waiver (public holiday, strike, force majeure) or what happens if the teacher has left. | [BR-021](02-requirements/business-rules.md), [BR-024](02-requirements/business-rules.md), [BR-025](02-requirements/business-rules.md), [FR-FUP-008](02-requirements/functional.md), [FR-FUP-009](02-requirements/functional.md). | Real schools reschedule and waive lessons. The flow must not block them. |
| SR-038 | Flow step "Head comments (Closed)" | ambiguity | Low | Closing by a comment means a case can be closed before confirmation or without comment being required, and the Head cannot see which case is waiting. | Closed only after Compensated or Waived, read-only afterwards ([BR-026](02-requirements/business-rules.md)). | A terminal state needs explicit guards. |
| SR-039 | Every period needs an academic record, a plan and an exercise | risk | Med | Three "every" rules applied to every period will generate mass non-compliance on day one (no plans exist), and push teachers to fill fields with filler. | Outcome record is mandatory. Plan and exercise are compliance indicators that do not block submission ([BR-013](02-requirements/business-rules.md), [BR-015](02-requirements/business-rules.md), [FR-LES-003](02-requirements/functional.md)). | A rule that cannot be met is ignored. |
| SR-040 | D3, lesson plan flags "file is optional" | ambiguity | Low | A flag without a file lets anyone claim "plan exists" with no evidence. | "Paper only" flag can be set only by `chief_academic` ([FR-DOC-003](02-requirements/functional.md)). | The person who checks the paper should be the person who marks it. |
| SR-041 | F1 evening report; open question "what time" | ambiguity | Low | Time left open. | 16:30 local time, configurable per school ([FR-RPT-001](02-requirements/functional.md), [OQ-008](01-vision-and-scope/open-questions.md)). | Many Tanzanian secondary schools finish lessons by mid-afternoon (Low confidence, to be confirmed in the pilot). |

## F. Time, offline, sync

| ID | Source location | Type | Sev | Finding | Decision | Why |
|----|-----------------|------|-----|---------|----------|-----|
| SR-042 | `school_today` helper, per-school timezone | ambiguity | Low | A per-school timezone is stated for a one-country product that has a single timezone (East Africa Time, UTC+3). | Keep the timezone as a school setting with default Africa/Dar_es_Salaam, so date logic is in one place ([FR-SCH-002](02-requirements/functional.md)). | Cheap to keep, and avoids server-clock bugs. |
| SR-043 | NFR, offline-first forms | gap | High | Save on phone, send later, with approval states and unique constraints, but no conflict rule, no idempotency, no handling of an already-submitted key or a stale roll. | Client-generated IDs, server wins for submitted records, nothing merged silently ([FR-SYN-001](02-requirements/functional.md) to [FR-SYN-004](02-requirements/functional.md), [NFR-OFF-001](02-requirements/non-functional.md) to [NFR-OFF-003](02-requirements/non-functional.md)). Offline moves to R2 so R1 is online only. | "Offline-first" without conflict rules produces duplicates and lost edits. |
| SR-044 | NFR, "under 3 s on 3G" | risk | Med | A target without a device, network profile, route or method cannot be tested. 3G coverage varies by place and operator. | Measurable budget on a throttled profile and a named low-end device, with real measurement in week 1 of the pilot ([NFR-PER-001](02-requirements/non-functional.md) to [NFR-PER-005](02-requirements/non-functional.md), [OQ-010](01-vision-and-scope/open-questions.md)). | An untestable promise becomes an argument. |

## G. Accounts, privacy, law, operations

| ID | Source location | Type | Sev | Finding | Decision | Why |
|----|-----------------|------|-----|---------|----------|-----|
| SR-045 | A4 login; Edge Function creating accounts | gap | High | Username and password login with no reset flow, no email or phone identifiers, and no first-login change. The first admin is created by hand in Auth and by insert. | Phone or email identifier, reset by code, forced first change, temporary password expiry ([FR-AUT-001](02-requirements/functional.md) to [FR-AUT-004](02-requirements/functional.md), [BR-037](02-requirements/business-rules.md), [BR-038](02-requirements/business-rules.md)). First admin by an invitation flow from `platform_admin` ([FR-SCH-001](02-requirements/functional.md)). | Accounts that cannot be recovered end in shared passwords. |
| SR-046 | NFR, two-factor for leadership | gap | Med | Two-factor is named but not designed: no method, no recovery, no enforcement point, and "leadership" is undefined. | Mandatory for `platform_admin` and `school_admin` in R1, and for `head_teacher`, `deputy_head`, `chief_academic` in R2. Authenticator app, SMS as fallback ([FR-AUT-005](02-requirements/functional.md), [FR-AUT-006](02-requirements/functional.md)). | SMS-only codes on shared phones are weak, but no code is worse. |
| SR-047 | Purpose, "inside and outside Tanzania" versus PDPA 2022, PDPC | contradiction | High | The product is meant for schools in several countries, yet the legal obligations cited are Tanzanian only. Hosting location and cross-border transfer rules are not addressed. | Tanzania only for R1 to R3 ([OQ-003](01-vision-and-scope/open-questions.md), [tanzania-context.md section 7](01-vision-and-scope/tanzania-context.md)). Hosting decision and any transfer permit are open until a lawyer answers ([OQ-002](01-vision-and-scope/open-questions.md), [NFR-PRI-003](02-requirements/non-functional.md)). | Selling abroad with Tanzanian law claims is unsound. |
| SR-048 | NFR, "register with PDPC before use" | risk | High | Registration is stated as a goal but is not tied to a date, a legal entity, or a role (controller versus processor). Use at the pilot school is planned before the registration is done. | Registration is an exit criterion of the documentation phase and a gate for the pilot ([NFR-PRI-001](02-requirements/non-functional.md), [OQ-001](01-vision-and-scope/open-questions.md), [OQ-004](01-vision-and-scope/open-questions.md), [AS-11](01-vision-and-scope/assumptions.md)). | Processing children's data without registration can be an offence. Verify with a lawyer. |
| SR-049 | Privacy rules, storing absentee names | risk | Med | Names of absent students are stored and shown to several roles. Minimisation and child data are not discussed, and free-text reasons can hold health detail. | Reasons are categories. No diagnosis, no guardian contact, no photos ([FR-PRV-002](02-requirements/functional.md), [NFR-PRI-002](02-requirements/non-functional.md), [NFR-PRI-008](02-requirements/non-functional.md), [BR-012](02-requirements/business-rules.md)). | Children's data needs a stricter standard than staff data. |
| SR-050 | F3, retention to end of academic year then archive | risk | Med | One rule for all data, and "archive" is undefined. Legal retention for school records may be longer, and PDPA storage limitation may require a limit. | Default of current plus two previous years, archive read-only, aggregates kept, exact periods by legal advice ([BR-018](02-requirements/business-rules.md), [FR-RPT-006](02-requirements/functional.md), [OQ-006](01-vision-and-scope/open-questions.md)). | The lawful period is a legal question, not an engineering one. |
| SR-051 | Tech stack, free tier versus Supabase Pro, Cloudflare Pages | risk | Med | Free tiers for testing are fine. Production on a plan needs backups, support, a location and a cost model. The source does not say where the database runs or what a restore takes. | Free tier for dev only, production plan, daily backups, restore test each term ([NFR-AVA-002](02-requirements/non-functional.md), [NFR-AVA-003](02-requirements/non-functional.md), [NFR-AVA-005](02-requirements/non-functional.md), [NFR-COS-001](02-requirements/non-functional.md)). | A backup not restored is a hope. |
| SR-052 | Deployment steps; first admin; anon key in client | risk | Med | A manual sequence of Auth, inserts and SQL runs by a developer. Public sign-up must be disabled by hand. The service role key is used in an Edge Function with no stated guard. | Scripted, reproducible setup ([NFR-OPS-002](02-requirements/non-functional.md), [NFR-SEC-004](02-requirements/non-functional.md), [FR-AUT-008](02-requirements/functional.md)). | A checklist a human can skip is a weak control. |

## H. Plan, scope, business

| ID | Source location | Type | Sev | Finding | Decision | Why |
|------|-----------------|------|-----|---------|----------|-----|
| SR-053 | Plan of 20 weeks, one developer | risk | High | Six phases, 20 weeks for database, attendance, lessons, reports, Android, offline, notifications, pilot and training, with no rework, legal work, review or holidays. | Re-estimated per release, with a plan for capacity and rework ([OQ-022](01-vision-and-scope/open-questions.md), [AS-10](01-vision-and-scope/assumptions.md)). The roadmap documents the estimate in the delivery phase. | Optimistic schedules push teams to cut tests and security. |
| SR-054 | Version date "December 2026" | ambiguity | Low | A document dated "Desemba 2026" carries version 7.0. The sandbox clock shows 2027 and cannot be used as evidence. The date cannot be verified from the source alone. | Treated as the source version label only. Recorded in [AS-15](01-vision-and-scope/assumptions.md). All dates in this repository use the sandbox date as "retrieved" and are marked. | A date that cannot be checked should not drive decisions. |
| SR-055 | V7 addendum, textbook module | gap | Low | A storekeeper role, stock, ratio and shortfall. The shortfall formula is ambiguous: the source writes "ceil(students / target) minus books" without saying whether negative values are floored, whether damaged books count, or whether the ratio is per subject and form. | Defined as max(0, ceil(enrolled / target) minus usable books) per subject and form. Release R3 ([FR-BOK-001](02-requirements/functional.md), [FR-BOK-002](02-requirements/functional.md), [BR-036](02-requirements/business-rules.md)). Inputs, rounding and examples: [textbooks.md](09-roadmap/textbooks.md). | An ambiguous formula gives different numbers in code and in the store. |
| SR-056 | V7 addendum, later ideas and revenue | risk | Low | Student register and parent SMS, exams and NECTA analysis, book lending, fees by mobile money. Revenue ideas with no numbers. Parent SMS needs guardian phone numbers (see SR-049). | Out of scope for R1 and R2. Tracked as goals and non-goals and open questions ([goals-and-non-goals.md](01-vision-and-scope/goals-and-non-goals.md), [OQ-013](01-vision-and-scope/open-questions.md), [OQ-014](01-vision-and-scope/open-questions.md), [OQ-015](01-vision-and-scope/open-questions.md)). | Unpriced ideas are not a plan, and child contact data carries legal weight. |
| SR-057 | "Before selling: pilot, data contract, PDPC, security review" | risk | Med | The four gates are listed after the build plan, with no owner or date. | Made explicit release gates ([NFR-SEC-009](02-requirements/non-functional.md), [NFR-PRI-001](02-requirements/non-functional.md), [NFR-PRI-004](02-requirements/non-functional.md)). | Gates without owners are skipped under time pressure. |

## Traceability: source requirement IDs to new IDs

The source requirement list was read in the order given in the digest, and the source numbers were assigned by topic. The mapping inferred in [functional.md](02-requirements/functional.md) is **confirmed against the digest text** with these corrections and notes:

- C4 is placed after C7 in the source. In the digest it concerns absentee names, and it is mapped to [FR-ATT-006](02-requirements/functional.md). This fits with C5 (discipline follow-up, FR-ATT-007) and C7 (streams not submitted, FR-ATT-008).
- D5 and D6 appear after D10. D5 is the creation of a follow-up and D6 the explanation and promise. Both are mapped to [FR-FUP-001](02-requirements/functional.md) to [FR-FUP-003](02-requirements/functional.md).
- D4 covers both approval and the taught and not-taught view, so one source ID maps to two areas (LES and DOC).
- The SRS text was not available in this repository. The mapping is based on the digest, not on the text of each line, so the confidence is **Medium**. Review the mapping against the original once, and record any change here.

| Source ID | Topic | New IDs | Findings |
|-----------|-------|---------|----------|
| A1 | School registration | [FR-SCH-001](02-requirements/functional.md), [FR-SCH-002](02-requirements/functional.md) | SR-045, SR-047 |
| A2 | Teacher accounts | [FR-USR-001](02-requirements/functional.md), [FR-AUT-008](02-requirements/functional.md) | SR-045, SR-052 |
| A3 | Role, class and subject assignment | [FR-USR-003](02-requirements/functional.md), [FR-USR-004](02-requirements/functional.md) | SR-026, SR-027 |
| A4 | Login and suspension | [FR-AUT-001](02-requirements/functional.md), [FR-AUT-003](02-requirements/functional.md) | SR-045, SR-046 |
| B1 | Classes, streams, enrolment, subjects, topics | FR-ORG-001 to FR-ORG-004, [FR-STU-002](02-requirements/functional.md) | SR-008, SR-019, SR-020 |
| B2 | Timetable, duty roster, holidays | FR-ORG-005 to FR-ORG-007 | SR-021 |
| C1 | Attendance entry | [FR-ATT-001](02-requirements/functional.md), [FR-ATT-002](02-requirements/functional.md) | SR-005, SR-006, SR-024 |
| C2 | Aggregation | [FR-ATT-005](02-requirements/functional.md) | SR-013 |
| C3 | Ordered approval with fallback | FR-ATT-003, FR-ATT-004, FR-ATT-009, FR-STF-005 | SR-016, SR-029, SR-031, SR-033 |
| C4 (out of order) | Absentee names | [FR-ATT-006](02-requirements/functional.md) | SR-006, SR-049 |
| C5 | Discipline follow-up | [FR-ATT-007](02-requirements/functional.md) | SR-006 |
| C6 | Teacher attendance | FR-STF-001 to FR-STF-004 | SR-030 |
| C7 | Discipline sees unsubmitted streams | [FR-ATT-008](02-requirements/functional.md), [FR-ATT-013](02-requirements/functional.md) | SR-035 |
| D1 | Lesson recording | [FR-LES-001](02-requirements/functional.md), [FR-LES-002](02-requirements/functional.md), [FR-LES-007](02-requirements/functional.md) | SR-025, SR-028, SR-039 |
| D2 | Exercises | [FR-LES-003](02-requirements/functional.md) | SR-039 |
| D3 | Plan and scheme of work flags | FR-LES-004, FR-DOC-001, FR-DOC-003, FR-DOC-005 | SR-011, SR-039, SR-040 |
| D4 | Approve or return, taught view | FR-LES-005, FR-LES-006, FR-LES-008, FR-DOC-002 | SR-025, SR-032, SR-033, SR-035 |
| D5 (out of order) | Follow-up created | [FR-FUP-001](02-requirements/functional.md) | SR-036 |
| D6 (out of order) | Explanation and promise | [FR-FUP-002](02-requirements/functional.md), [FR-FUP-003](02-requirements/functional.md) | SR-037 |
| D7 | Teacher reports, academic office confirms | FR-FUP-004, FR-FUP-005, FR-FUP-010 | SR-034, SR-036 |
| D8 | Head comment | [FR-FUP-006](02-requirements/functional.md) | SR-038 |
| D9 | Topic coverage | [FR-LES-012](02-requirements/functional.md) | SR-013 |
| D10 | Subject teacher read-only | [FR-LES-009](02-requirements/functional.md) | SR-028 |
| E1 | Announcements, conduct report | [FR-ANN-001](02-requirements/functional.md), [FR-ANN-002](02-requirements/functional.md) | SR-049 |
| F1 | Evening report | [FR-RPT-001](02-requirements/functional.md) | SR-035, SR-041 |
| F2 | Periodic reports, PDF | FR-RPT-002 to FR-RPT-005, FR-RPT-007 | SR-013, SR-031 |
| F3 | Retention and archive | [FR-RPT-006](02-requirements/functional.md) | SR-050 |
| F4 | Audit log | [FR-AUD-001](02-requirements/functional.md), [FR-AUD-002](02-requirements/functional.md) | SR-012 |
| F5 | Push notifications | [FR-NTF-001](02-requirements/functional.md), [FR-NTF-002](02-requirements/functional.md) | SR-043 |
| (gap) C8, D11, Head follow-up | Not present in source | [FR-ATT-009](02-requirements/functional.md), [FR-FUP-006](02-requirements/functional.md) | SR-015, SR-016 |

Requirements with no source ID (marked **new** in [functional.md](02-requirements/functional.md)) come from findings in this review. Examples: FR-AUT-002 (SR-045), FR-USR-006 (SR-029), FR-STU-001 (SR-019), FR-ORG-009 (SR-021), FR-SYN-002 and FR-SYN-003 (SR-043), FR-PRV-001 and FR-PRV-003 (SR-048).

### Non-functional items in the source

| Source item | New IDs | Findings |
|-------------|---------|----------|
| HTTPS | [NFR-SEC-001](02-requirements/non-functional.md) | SR-052 |
| Row Level Security | [NFR-SEC-002](02-requirements/non-functional.md), [NFR-SEC-003](02-requirements/non-functional.md) | SR-003, SR-009 |
| Two-factor for leadership | [FR-AUT-005](02-requirements/functional.md), [FR-AUT-006](02-requirements/functional.md) | SR-046 |
| Offline-first | NFR-OFF-001 to NFR-OFF-003, FR-SYN-001 to FR-SYN-004 | SR-043 |
| Swahili and English, Android 8+ | [NFR-USE-001](02-requirements/non-functional.md), [NFR-USE-002](02-requirements/non-functional.md) | none |
| Under 3 s on 3G | NFR-PER-001 to NFR-PER-005 | SR-044 |
| Backups and a restore test each term | NFR-AVA-002, NFR-AVA-003 | SR-051 |
| Privacy (no illness details) | [FR-PRV-002](02-requirements/functional.md), [NFR-PRI-002](02-requirements/non-functional.md) | SR-049 |
| PDPA 2022 and PDPC registration | NFR-PRI-001 to NFR-PRI-004 | SR-047, SR-048 |

### Acceptance tests in the source

| Source test | New ID | Requirement |
|-------------|--------|-------------|
| 1. School A cannot see school B | AT-001 | FR-SCH-003 |
| 2. Class teacher cannot enter another stream | AT-002 | FR-USR-004 |
| 3. Totals not matching enrolment rejected | AT-003 | FR-ATT-002 |
| 4. Unapproved attendance invisible to Head | AT-004 | FR-ATT-009 |
| 5. Subject teacher cannot enter or edit | AT-005 | FR-LES-007, FR-LES-009 |
| 6. Missing period in evening report as "not entered" | AT-006 | FR-RPT-001, FR-LES-006 |

### SQL objects to new design

Final table and function names are set in the data model (04-data). The concept is what is traced here.

| Source object | Kind | New concept | Requirement or rule | Findings |
|---------------|------|-------------|---------------------|----------|
| `schools` | table | School (tenant) with settings | FR-SCH-001, FR-SCH-002 | SR-047 |
| `profiles` | table | User account plus staff membership per school | FR-USR-001, FR-USR-005, FR-USR-009 | SR-026 |
| `user_roles` | table | Role assignment with scope and valid dates | FR-USR-003, BR-003 | SR-026 |
| `streams` | table | Class (form), stream per year | FR-ORG-002 | SR-008, SR-019 |
| `duty_roster` | table | Duty roster | FR-ORG-006 | none |
| `subjects`, `topics`, `subtopics` | tables | Subject and ordered syllabus | FR-ORG-003, FR-ORG-004 | none |
| `timetable` | table | Period grid and timetable entries plus cover | FR-ORG-005, FR-ORG-009 | SR-021 |
| `holidays` | table | School calendar | FR-ORG-007 | SR-020 |
| `attendance` | table | Attendance record per stream per school day | FR-ATT-001, BR-010 | SR-005 |
| `absent_students` | table | Per-student attendance marks plus separate follow-up | FR-ATT-006, FR-ATT-007 | SR-006, SR-019 |
| `staff_attendance`, `staff_absences` | tables | Staff attendance | FR-STF-001 to FR-STF-005 | SR-004, SR-029 |
| `lesson_records` | table | Lesson record per timetable occurrence, with revisions | FR-LES-002, FR-LES-008, BR-009 | SR-032 |
| `lesson_followups` | table | Missed-lesson case with explanation, promises, confirmation | FR-FUP-001 to FR-FUP-010 | SR-002, SR-036 |
| `teaching_documents` | table | Document with review | FR-DOC-001 to FR-DOC-004 | SR-011 |
| `announcements` | table | Announcement and conduct report | FR-ANN-001, FR-ANN-002 | none |
| `audit_log` | table | Append-only audit events | FR-AUD-001, BR-019 | SR-012 |
| `set_enrolment` | trigger | Removed. Enrolment derived from enrolment rows | FR-STU-002, BR-017 | SR-008 |
| audit trigger | trigger | Event-specific audit writes, identifiers only | NFR-PRI-006 | SR-012 |
| `my_school`, `has_role`, `is_senior`, `on_duty` | functions | Tenant and role helpers with fixed search path | NFR-SEC-002, NFR-SEC-003 | SR-009 |
| `role_absent` | function | Removed. Replaced by delegation, timeout, exclusion, vacancy | ADR-0003, BR-028 | SR-029 |
| `can_review_attendance`, `can_review_teaching` | functions | Reviewer eligibility by chain level | BR-027, BR-029, BR-030 | SR-010, SR-029 |
| `school_today` | function | School-local date helper | FR-SCH-002, BR-011 | SR-042 |
| `review_attendance`, `review_lesson`, `review_document` | RPCs | One transition function per record type | BR-005, BR-029 | SR-010 |
| `add_follow_up`, `save_followup`, `confirm_compensation`, `head_comment` | RPCs | Follow-up transitions (explain, promise, report, confirm, close) | FR-FUP-001 to FR-FUP-006 | SR-010, SR-034, SR-038 |
| `save_staff_attendance` | RPC | Staff attendance save | FR-STF-001, FR-STF-002 | SR-004 |
| `absent_names`, `attendance_report`, `teaching_report`, `topic_coverage`, `missed_lessons`, `missed_report` | report functions | Report queries over approved data | FR-RPT-002 to FR-RPT-004, BR-032 to BR-035 | SR-013 |
| bucket `teaching` | storage | Private document bucket with signed links | FR-DOC-004, NFR-SEC-007 | SR-011 |
| `nundu_schema_v5.sql`, `02_ufidiaji.sql` | files | One ordered migration set | NFR-MNT-001, NFR-MNT-002 | SR-001, SR-002 |

## Follow-up

- Open questions raised by this review are in [open-questions.md](01-vision-and-scope/open-questions.md). The most important for the next phase: OQ-001, OQ-002, OQ-004, OQ-006, OQ-010.
- When the SRS text becomes available, check each "inferred" note once and update the traceability table.
