-- =============================================================================
-- SmartSchool draft schema (PostgreSQL, Supabase flavour)
-- File: docs/04-data/schema.draft.sql. One ordered migration, run top to bottom, no forward references.
-- =============================================================================
-- STATUS: DRAFT. Not a deployed migration. No application code exists yet.
--
-- WHAT WAS VALIDATED (honest statement, see docs/04-data/README.md section 3)
--   * Executed without error, as one script, on a real PostgreSQL server:
--       PostgreSQL 19.0 (npm package "embedded-postgres", x86_64 Linux), empty cluster, superuser session.
--   * Supabase is NOT present in the validation environment. A small stub stood in for it:
--       roles anon, authenticated, service_role (nologin); schemas auth and storage;
--       auth.users(id, email, created_at); auth.uid() and auth.role() reading the settings
--       request.jwt.claim.sub and request.jwt.claim.role; storage.buckets(id, name, public);
--       storage.objects(id, bucket_id, name, owner, created_at) with RLS enabled.
--     The stub is kept outside this file on purpose (the docs schema contains no stub code).
--   * docs/04-data/rls-tests.sql was run after this file on the same server. It switches to role
--     authenticated and sets request.jwt.claim.sub (and request.jwt.claim.aal) per person, with two
--     schools seeded. Its last line reports the number of passed checks and any failure raises an
--     exception that aborts the run. Result of the last run is recorded in docs/04-data/README.md.
--
-- WHAT WAS NOT VALIDATED
--   * Real Supabase: GoTrue user rows, the real storage schema (columns, storage.foldername, bucket
--     limits), PostgREST exposure of schemas, the JWT claim format of hosted projects (this draft reads
--     both request.jwt.claim.aal and request.jwt.claims), and the extensions schema.
--   * Performance, index choice under load, and partition maintenance over time.
--   * Roles owning definer functions: the run used the superuser. On Supabase the owner is postgres
--     (BYPASSRLS). A dedicated non-login owner role (authorization-and-tenancy.md section 6 rule 8) is
--     still to be designed.
--   * Anything that needs the calendar of a real school: school-time SLA counting (private.school_deadline)
--     is tested against a generated calendar only, and the back-date rule is a hard limit with no
--     deputy_head approval path yet (OQ-025).
--
-- CONVENTIONS
--   * Every school-owned table has school_id, every parent has unique (school_id, id), every child uses
--     a composite foreign key (school_id, parent_id). Person-scoped tables (profiles, profile_contacts,
--     platform_admins, recovery_codes, device_tokens) and reference data (review_chains) have no school_id.
--   * Schema private holds helpers and internal functions. Nothing in private is callable by users except
--     the helpers named in section 20 that policies need. Workflow functions live in public and are the
--     only way to change a status column.
--   * Idempotency: schemas and extensions use IF NOT EXISTS. Tables, types and policies do not, on
--     purpose: a half-applied migration should fail loudly. The migration tool makes the file run once
--     (docs/04-data/migration-strategy.md).
--   * Time: timestamptz for instants, date for school days judged in the school time zone (ADR-0014).
-- =============================================================================

-- =============================================================================
-- 0. Extensions, schemas, privileges baseline
-- =============================================================================
-- btree_gist: exclusion constraints that combine equality (uuid, enum) with range overlap.
-- Supabase: create it with `with schema extensions` and add `extensions` to the search_path
-- of the migration role. The plain form below is what the validation environment used.
create extension if not exists btree_gist;

create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated, service_role;

-- Supabase creates tables with ALL privileges for anon and authenticated by default.
-- Remove that default here, then grant only what each table needs (section 12).
alter default privileges in schema public revoke all on tables from anon, authenticated;
-- New functions must not be executable by PUBLIC (the PostgreSQL default). The built-in PUBLIC default is
-- global, so it can only be removed with the global form. Supabase adds schema-scoped defaults that grant
-- execute on functions in public to anon and authenticated, and a global REVOKE does not cancel those. Each
-- needs its own schema-scoped REVOKE, run here as the migration role that creates the functions.
-- Defaults belong to the role that runs the ALTER, so every later migration must run as the same role and
-- the self-check in section 22 fails the migration if any function ends up executable by anon, PUBLIC, or
-- (in schema private) by authenticated outside the allow-list of section 20. That check is the CI lint.
alter default privileges revoke execute on functions from public;
alter default privileges revoke execute on functions from anon;
alter default privileges in schema public revoke execute on functions from anon, authenticated;
alter default privileges in schema private revoke execute on functions from anon, authenticated;

-- =============================================================================
-- 1. Enumerated types
-- =============================================================================
-- The 11 school-scoped roles of docs/02-requirements/roles-and-permissions.md.
-- platform_admin is NOT here: it is a row in platform_admins, never a membership role.
create type public.app_role as enum (
  'school_admin','head_teacher','deputy_head','chief_academic','assistant_academic',
  'senior_discipline','assistant_discipline','duty_teacher','class_teacher','subject_teacher','storekeeper');
create type public.school_status      as enum ('pilot','active','suspended','archived');
create type public.membership_status  as enum ('active','suspended','deactivated');
create type public.scope_kind         as enum ('school','stream','subject_in_stream','date_range');
create type public.sex_code           as enum ('M','F');                    -- BR-016, OQ-005
create type public.student_status     as enum ('active','transferred','withdrawn','graduated','deceased');
create type public.enrol_reason       as enum ('admission','promotion','repeat','transfer_in','readmission','stream_change','correction');
-- ADR-0018: what happened to a student. The state machine is private.student_next_status.
create type public.student_event_kind as enum ('admission','transfer_in','transfer_out','promoted','repeated','graduated','discontinued','readmitted','deceased');
create type public.guardian_relationship as enum ('mother','father','grandparent','sibling','aunt_uncle','guardian','other');
create type public.level_stage        as enum ('O','A');                    -- ordinary and advanced level
create type public.holiday_kind       as enum ('public','school','exam');
create type public.attendance_status  as enum ('present','truant','permitted','sick'); -- no diagnosis field, BR-012
-- One workflow enum for every record under review. Tables restrict the values they accept with checks.
create type public.review_status     as enum ('draft','submitted','returned','approved','revising','superseded');
create type public.review_record_type as enum ('attendance','lesson','document','staff_attendance');
create type public.review_decision   as enum ('approve','return');
create type public.review_basis      as enum ('normal','delegation','timeout','exclusion','vacant','override');
create type public.staff_presence    as enum ('present','late','absent');
create type public.staff_absence_reason as enum ('sick','permitted','official_duty','unexcused');
create type public.lesson_outcome    as enum ('taught','not_taught');
create type public.missed_reason     as enum ('teacher_absent','teacher_late','students_absent','event','exam','no_room','public_holiday','other');
create type public.doc_kind          as enum ('lesson_plan','scheme_of_work');
create type public.followup_state    as enum ('recorded','explanation_received','promised','makeup_reported','compensated','waived','closed'); -- Overdue is derived
create type public.lesson_entry_mode as enum ('teacher_self','academic_office','both');
create type public.announcement_audience as enum ('all_staff','role','class_teachers_of_level');
create type public.notification_channel  as enum ('push','sms');
create type public.outbox_status     as enum ('pending','sent','failed','skipped_quiet_hours','cancelled');

-- =============================================================================
-- 2. Functions that tables depend on (built-ins only, no table reads)
-- =============================================================================
create function private.touch_updated_at() returns trigger
language plpgsql set search_path = '' as $$
begin new.updated_at := pg_catalog.now(); return new; end $$;

-- Reject an unknown time zone name. A bad value would break every "school today" calculation.
create function private.check_timezone() returns trigger
language plpgsql set search_path = '' as $$
begin
  perform pg_catalog.now() at time zone new.timezone;   -- raises on an unknown zone
  return new;
end $$;

-- Audit detail is an allow-listed object. Names, free text, phones and emails have no key here (NFR-PRI-006).
create function private.audit_detail_ok(d jsonb) returns boolean
language sql immutable set search_path = '' as $$
  select d is null or (
    pg_catalog.jsonb_typeof(d) = 'object'
    and not exists (
      select 1 from pg_catalog.jsonb_object_keys(d) k
      where k <> all (array['from','to','level','basis','fields','count','decision','revision','role','reason_code','kind'])));
$$;

-- Fixed list of audit events. A new event needs a migration and review.
create function private.audit_event_ok(e text) returns boolean
language sql immutable set search_path = '' as $$
  select e = any (array[
    'school.created','school.settings_changed','account.password_changed',
    'membership.deactivated','membership.reactivated','role.assigned','role.revoked',
    'delegation.created','delegation.ended',
    'attendance.submitted','attendance.approved','attendance.returned','attendance.revision_requested',
    'attendance.revision_withdrawn','attendance.revision_approved','attendance.revision_rejected',
    'lesson.submitted','lesson.approved','lesson.returned','lesson.revision_requested',
    'lesson.revision_withdrawn','lesson.revision_approved','lesson.revision_rejected',
    'document.submitted','document.approved','document.returned','document.paper_only_marked',
    'staff_attendance.submitted','staff_attendance.approved','staff_attendance.returned',
    'followup.created','followup.explanation','followup.promised','followup.rescheduled',
    'followup.makeup_reported','followup.confirmed','followup.report_rejected',
    'followup.waiver_requested','followup.waived','followup.closed',
    'review.override','export.created','support.granted','support.confirmed','support.revoked','support.used',
    'retention.attendance_archived','retention.student_pseudonymised','student.status_changed']);
$$;

-- =============================================================================
-- 3. Tenancy and identity
-- =============================================================================
create table public.schools (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (char_length(name) between 2 and 120),
  short_code  text not null unique check (short_code ~ '^[a-z0-9-]{2,30}$'),
  country     char(2) not null default 'TZ' check (country = 'TZ'),   -- ADR-0007: widening is a migration of this check
  timezone    text not null default 'Africa/Dar_es_Salaam',            -- ADR-0014
  locale      text not null default 'sw-TZ' check (locale in ('sw-TZ','en-TZ')),
  status      public.school_status not null default 'pilot',
  legal_hold  boolean not null default false,                          -- ADR-0011 item 8: suspends the archive job
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create trigger schools_timezone before insert or update of timezone on public.schools
  for each row execute function private.check_timezone();

create table public.school_settings (
  school_id            uuid primary key references public.schools(id),
  lesson_entry_mode    public.lesson_entry_mode not null default 'both',   -- FR-LES-007
  backdate_days        smallint not null default 2 check (backdate_days between 0 and 30),
  reschedule_limit     smallint not null default 2 check (reschedule_limit between 0 and 10),  -- BR-024
  quiet_hours_start    time not null default '21:00',
  quiet_hours_end      time not null default '06:00',
  live_window_years    smallint not null default 2 check (live_window_years between 1 and 10), -- ADR-0011
  audit_retention_years smallint not null default 5 check (audit_retention_years between 1 and 15), -- BR-019
  mfa_roles            public.app_role[] not null default array['school_admin']::public.app_role[], -- FR-AUT-005, FR-AUT-006
  -- Calendar facts are data (OQ-018). working_days are ISO weekdays (1 = Monday). The opening hours define a
  -- "school hour" for review deadlines (ADR-0003). 1 school day = day_end - day_start = 8 school hours by default.
  working_days         smallint[] not null default array[1,2,3,4,5]::smallint[]
                         check (cardinality(working_days) between 1 and 7 and working_days <@ array[1,2,3,4,5,6,7]::smallint[]),
  day_start            time not null default '07:30',
  day_end              time not null default '15:30',
  -- Review deadlines in school hours: {"attendance": {"2": 3, "3": 8, "4": 16}, "lesson": {"2": 8}}. Overrides default_sla_hours.
  sla_hours_override   jsonb not null default '{}'::jsonb check (jsonb_typeof(sla_hours_override) = 'object'),
  updated_at           timestamptz not null default now(),
  check (day_end > day_start)
);

-- A person. One account, many schools. Contact data lives in profile_contacts.
create table public.profiles (
  id                   uuid primary key references auth.users(id),
  full_name            text not null check (char_length(btrim(full_name)) between 2 and 120),
  locale               text not null default 'sw-TZ' check (locale in ('sw-TZ','en-TZ')),
  mfa_required         boolean not null default false,
  must_change_password boolean not null default false,
  temp_expires_at      timestamptz,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),
  check (temp_expires_at is null or must_change_password)
);

create table public.profile_contacts (
  profile_id  uuid primary key references public.profiles(id),
  phone_e164  text unique check (phone_e164 ~ '^\+[1-9][0-9]{7,14}$'),      -- BR-037
  email       text unique check (email = lower(email) and position('@' in email) > 1),
  updated_at  timestamptz not null default now(),
  check (phone_e164 is not null or email is not null)
);

create table public.platform_admins (
  profile_id  uuid primary key references public.profiles(id),
  created_at  timestamptz not null default now()
);

create table public.memberships (
  id              uuid primary key default gen_random_uuid(),
  school_id       uuid not null references public.schools(id),
  profile_id      uuid not null references public.profiles(id),
  job_title       text check (char_length(job_title) <= 80),               -- a label only, grants nothing (BR-002)
  status          public.membership_status not null default 'active',
  created_at      timestamptz not null default now(),
  deactivated_at  timestamptz,
  unique (school_id, id),
  unique (school_id, profile_id),
  check ((status = 'deactivated') = (deactivated_at is not null))          -- BR-039
);

-- =============================================================================
-- 4. Academic structure
-- =============================================================================
create table public.academic_years (
  id         uuid primary key default gen_random_uuid(),
  school_id  uuid not null references public.schools(id),
  name       text not null check (char_length(name) between 4 and 20),
  starts_on  date not null,
  ends_on    date not null,
  created_at timestamptz not null default now(),
  unique (school_id, id),
  unique (school_id, name),
  check (ends_on > starts_on),
  exclude using gist (school_id with =, daterange(starts_on, ends_on, '[]') with &&)
);

create table public.terms (
  id               uuid primary key default gen_random_uuid(),
  school_id        uuid not null references public.schools(id),
  academic_year_id uuid not null,
  term_no          smallint not null check (term_no between 1 and 3),     -- FR-ORG-001
  starts_on        date not null,
  ends_on          date not null,
  unique (school_id, id),
  unique (school_id, academic_year_id, term_no),
  foreign key (school_id, academic_year_id) references public.academic_years (school_id, id),
  check (ends_on > starts_on),
  exclude using gist (school_id with =, daterange(starts_on, ends_on, '[]') with &&)
);

-- "Class" in the requirements: Form I to Form VI.
create table public.levels (
  id         uuid primary key default gen_random_uuid(),
  school_id  uuid not null references public.schools(id),
  code       text not null check (code ~ '^F[1-6]$'),
  name       text not null check (char_length(name) between 2 and 40),
  ordinal    smallint not null check (ordinal between 1 and 6),
  stage      public.level_stage not null,
  unique (school_id, id),
  unique (school_id, code),
  unique (school_id, ordinal),
  check ((stage = 'O' and ordinal <= 4) or (stage = 'A' and ordinal >= 5))
);

create table public.streams (
  id               uuid primary key default gen_random_uuid(),
  school_id        uuid not null references public.schools(id),
  level_id         uuid not null,
  academic_year_id uuid not null,
  name             text not null check (char_length(name) between 1 and 20),
  is_active        boolean not null default true,
  deleted_at       timestamptz,
  created_at       timestamptz not null default now(),
  unique (school_id, id),
  unique (school_id, id, academic_year_id),                                  -- lets enrolments prove stream and year agree
  unique (school_id, level_id, academic_year_id, name),
  foreign key (school_id, level_id) references public.levels (school_id, id),
  foreign key (school_id, academic_year_id) references public.academic_years (school_id, id)
);

create table public.subjects (
  id         uuid primary key default gen_random_uuid(),
  school_id  uuid not null references public.schools(id),
  name       text not null check (char_length(name) between 2 and 80),
  code       text check (char_length(code) between 1 and 12),
  deleted_at timestamptz,
  unique (school_id, id),
  unique (school_id, name),
  unique (school_id, code)
);

create table public.class_subjects (
  id         uuid primary key default gen_random_uuid(),
  school_id  uuid not null references public.schools(id),
  level_id   uuid not null,
  subject_id uuid not null,
  unique (school_id, id),
  unique (school_id, level_id, subject_id),
  foreign key (school_id, level_id) references public.levels (school_id, id),
  foreign key (school_id, subject_id) references public.subjects (school_id, id)
);

create table public.topics (
  id               uuid primary key default gen_random_uuid(),
  school_id        uuid not null references public.schools(id),
  class_subject_id uuid not null,
  title            text not null check (char_length(title) between 2 and 200),
  position         integer not null check (position > 0),
  deleted_at       timestamptz,
  unique (school_id, id),
  unique (school_id, class_subject_id, position),
  foreign key (school_id, class_subject_id) references public.class_subjects (school_id, id)
);

create table public.subtopics (
  id         uuid primary key default gen_random_uuid(),
  school_id  uuid not null references public.schools(id),
  topic_id   uuid not null,
  title      text not null check (char_length(title) between 2 and 200),
  position   integer not null check (position > 0),
  deleted_at timestamptz,
  unique (school_id, id),
  unique (school_id, topic_id, position),
  foreign key (school_id, topic_id) references public.topics (school_id, id)
);

create table public.periods (
  id         uuid primary key default gen_random_uuid(),
  school_id  uuid not null references public.schools(id),
  period_no  smallint not null check (period_no between 1 and 20),
  label      text not null check (char_length(label) between 1 and 30),
  starts_at  time not null,
  ends_at    time not null,
  unique (school_id, id),
  unique (school_id, period_no),
  check (ends_at > starts_at)
);

create table public.timetable_slots (
  id                    uuid primary key default gen_random_uuid(),
  school_id             uuid not null references public.schools(id),
  term_id               uuid not null,
  stream_id             uuid not null,
  subject_id            uuid not null,
  teacher_membership_id uuid not null,
  period_id             uuid not null,
  weekday               smallint not null check (weekday between 1 and 7),  -- ISO, 1 = Monday
  room                  text check (char_length(room) <= 30),
  valid_from            date not null,
  valid_to              date,
  created_at            timestamptz not null default now(),
  unique (school_id, id),
  foreign key (school_id, term_id) references public.terms (school_id, id),
  foreign key (school_id, stream_id) references public.streams (school_id, id),
  foreign key (school_id, subject_id) references public.subjects (school_id, id),
  foreign key (school_id, teacher_membership_id) references public.memberships (school_id, id),
  foreign key (school_id, period_id) references public.periods (school_id, id),
  check (valid_to is null or valid_to >= valid_from),
  -- clash detection (FR-ORG-005): a teacher, a stream and a room cannot be in two places
  exclude using gist (school_id with =, teacher_membership_id with =, weekday with =, period_id with =,
                      daterange(valid_from, valid_to, '[]') with &&),
  exclude using gist (school_id with =, stream_id with =, weekday with =, period_id with =,
                      daterange(valid_from, valid_to, '[]') with &&),
  exclude using gist (school_id with =, room with =, weekday with =, period_id with =,
                      daterange(valid_from, valid_to, '[]') with &&) where (room is not null)
);

create table public.holidays (
  id         uuid primary key default gen_random_uuid(),
  school_id  uuid not null references public.schools(id),
  on_date    date not null,
  name       text not null check (char_length(name) between 2 and 80),
  kind       public.holiday_kind not null default 'school',
  unique (school_id, id),
  unique (school_id, on_date)
);

create table public.duty_roster (
  id            uuid primary key default gen_random_uuid(),
  school_id     uuid not null references public.schools(id),
  membership_id uuid not null,
  starts_on     date not null,
  ends_on       date not null,
  unique (school_id, id),
  foreign key (school_id, membership_id) references public.memberships (school_id, id),
  check (ends_on >= starts_on),
  exclude using gist (school_id with =, membership_id with =, daterange(starts_on, ends_on, '[]') with &&)
);

-- =============================================================================
-- 5. Roles, delegations, platform support
-- =============================================================================
create table public.role_assignments (
  id            uuid primary key default gen_random_uuid(),
  school_id     uuid not null references public.schools(id),
  membership_id uuid not null,
  role          public.app_role not null check (role <> 'duty_teacher'),     -- duty_teacher comes only from duty_roster
  scope_kind    public.scope_kind not null,
  stream_id     uuid,
  subject_id    uuid,
  valid_from    date not null default current_date,
  valid_to      date,
  created_at    timestamptz not null default now(),
  unique (school_id, id),
  foreign key (school_id, membership_id) references public.memberships (school_id, id),
  foreign key (school_id, stream_id) references public.streams (school_id, id),
  foreign key (school_id, subject_id) references public.subjects (school_id, id),
  check (valid_to is null or valid_to >= valid_from),                        -- FR-USR-007
  check ((scope_kind = 'school'            and stream_id is null     and subject_id is null)
      or (scope_kind = 'stream'            and stream_id is not null and subject_id is null)
      or (scope_kind = 'subject_in_stream' and stream_id is not null and subject_id is not null)
      or (scope_kind = 'date_range'        and stream_id is null     and subject_id is null and valid_to is not null)),
  check ((role = 'class_teacher'   and scope_kind = 'stream')
      or (role = 'subject_teacher' and scope_kind = 'subject_in_stream')
      or (role not in ('class_teacher','subject_teacher') and scope_kind in ('school','date_range'))),
  -- BR-003: overlapping identical assignments are rejected (merge by extending valid_to)
  exclude using gist (membership_id with =, role with =,
                      coalesce(stream_id,  '00000000-0000-0000-0000-000000000000'::uuid) with =,
                      coalesce(subject_id, '00000000-0000-0000-0000-000000000000'::uuid) with =,
                      daterange(valid_from, valid_to, '[]') with &&)
);

-- A delegation moves reviewer powers for named record types, for a limited time (BR-031).
-- delegate_membership_id null means "declared unavailable", with no delegate (ADR-0003).
create table public.delegations (
  id                        uuid primary key default gen_random_uuid(),
  school_id                 uuid not null references public.schools(id),
  delegator_membership_id   uuid not null,
  delegate_membership_id    uuid,
  declared_by_membership_id uuid not null,
  record_types              public.review_record_type[] not null check (cardinality(record_types) > 0),
  valid_from                date not null,
  valid_to                  date not null,
  created_at                timestamptz not null default now(),
  unique (school_id, id),
  foreign key (school_id, delegator_membership_id) references public.memberships (school_id, id),
  foreign key (school_id, delegate_membership_id) references public.memberships (school_id, id),
  foreign key (school_id, declared_by_membership_id) references public.memberships (school_id, id),
  check (valid_to >= valid_from and valid_to - valid_from <= 90),
  check (delegate_membership_id is null or delegate_membership_id <> delegator_membership_id)
);

-- Time-boxed read-only support access granted by the school (FR-SCH-005). Three locks: the grantee must be
-- platform staff (trigger, and again at read time), the grant covers only the named tables (no student,
-- mark, staff or lesson table can be named), and it has no effect until head_teacher or deputy_head confirms.
create table public.support_grants (
  id                        uuid primary key default gen_random_uuid(),
  school_id                 uuid not null references public.schools(id),
  grantee_profile_id        uuid not null references public.profiles(id),
  granted_by_membership_id  uuid not null,
  read_only                 boolean not null default true check (read_only),
  scopes                    text[] not null check (cardinality(scopes) > 0 and scopes <@ array[
                              'school_settings','academic_years','terms','levels','streams','subjects','class_subjects',
                              'periods','timetable_slots','holidays','attendance_summaries']),
  confirmed_by_membership_id uuid,
  confirmed_at              timestamptz,
  starts_at                 timestamptz not null default now(),
  expires_at                timestamptz not null,
  revoked_at                timestamptz,
  unique (school_id, id),
  foreign key (school_id, granted_by_membership_id) references public.memberships (school_id, id),
  foreign key (school_id, confirmed_by_membership_id) references public.memberships (school_id, id),
  check (expires_at > starts_at and expires_at <= starts_at + interval '7 days'),
  check ((confirmed_at is null) = (confirmed_by_membership_id is null)),
  check (confirmed_by_membership_id is null or confirmed_by_membership_id <> granted_by_membership_id)   -- second person
);

create table public.recovery_codes (
  id         uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles(id),
  code_hash  text not null,
  created_at timestamptz not null default now(),
  used_at    timestamptz
);

-- =============================================================================
-- 6. Students and enrolment
-- =============================================================================
create table public.students (
  id               uuid primary key default gen_random_uuid(),
  school_id        uuid not null references public.schools(id),
  admission_no     text not null check (char_length(btrim(admission_no)) between 1 and 64),
  -- ADR-0018 decision: structured name parts are the source, full_name is a generated column so the two cannot drift.
  -- Middle name is optional (many Tanzanian students have two names). No other name fields (no nickname, no maiden name).
  first_name       text not null check (char_length(btrim(first_name)) between 1 and 60),
  middle_name      text check (middle_name is null or char_length(btrim(middle_name)) between 1 and 60),
  last_name        text not null check (char_length(btrim(last_name)) between 1 and 60),
  full_name        text generated always as (
                     btrim(first_name) || case when middle_name is null then '' else ' ' || btrim(middle_name) end || ' ' || btrim(last_name)
                   ) stored not null,
  sex              public.sex_code not null,
  date_of_birth    date,                                                      -- optional, off by default
  -- The current state. Users cannot write it (no column privilege): the trigger on student_status_events does,
  -- so the state and the history cannot disagree (ADR-0018 point 2).
  status           public.student_status not null default 'active',
  pseudonymised_at timestamptz,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  unique (school_id, id),
  unique (school_id, admission_no)
);

create table public.enrolments (
  id               uuid primary key default gen_random_uuid(),
  school_id        uuid not null references public.schools(id),
  student_id       uuid not null,
  stream_id        uuid not null,
  academic_year_id uuid not null,
  valid_from       date not null,
  valid_to         date,                                                      -- exclusive end, null = still enrolled
  reason           public.enrol_reason not null default 'admission',
  created_at       timestamptz not null default now(),
  unique (school_id, id),
  foreign key (school_id, student_id) references public.students (school_id, id),
  foreign key (school_id, stream_id, academic_year_id) references public.streams (school_id, id, academic_year_id),
  check (valid_to is null or valid_to > valid_from),
  exclude using gist (school_id with =, student_id with =, daterange(valid_from, valid_to, '[)') with &&)  -- BR-017
);
-- Term and form (level) are NOT columns here. The stream names the form (streams.level_id) and the dates name the
-- term (terms overlap test), so the view student_enrolment_terms derives them and they cannot be out of step (ADR-0018).

-- History of what happened to a student: admission, transfers, promotion, repeat, graduation, discontinuation (ADR-0018).
-- Append only (no update or delete for users). The trigger validates the transition, fills from_status and to_status,
-- moves students.status, and closes the open enrolment when the student leaves. No illness detail (BR-012).
create table public.student_status_events (
  id                       uuid primary key default gen_random_uuid(),
  school_id                uuid not null references public.schools(id),
  student_id               uuid not null,
  kind                     public.student_event_kind not null,
  effective_on             date not null,                      -- first day of the new state; a leaving event ends the roll on this day
  from_status              public.student_status,              -- set by the trigger, null for the first event
  to_status                public.student_status not null,     -- set by the trigger
  other_school_name        text check (char_length(btrim(other_school_name)) between 2 and 120),   -- free name only, no link across schools (ADR-0010 point 7)
  reason                   text check (char_length(btrim(reason)) between 3 and 300),              -- no medical detail (BR-012), cleared on pseudonymisation
  recorded_by_membership_id uuid not null,
  created_at               timestamptz not null default now(),
  unique (school_id, id),
  foreign key (school_id, student_id) references public.students (school_id, id),
  foreign key (school_id, recorded_by_membership_id) references public.memberships (school_id, id),
  check (other_school_name is null or kind in ('transfer_in','transfer_out'))
);

-- A parent or guardian. Minimal contact: a name and one phone number (ADR-0018 point 5). Role restricted (section 18.5).
create table public.guardians (
  id          uuid primary key default gen_random_uuid(),
  school_id   uuid not null references public.schools(id),
  full_name   text not null check (char_length(btrim(full_name)) between 2 and 120),
  phone_e164  text check (phone_e164 ~ '^\+[1-9][0-9]{7,14}$'),                    -- BR-037
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  unique (school_id, id)
);

-- Link between a student and a guardian. Several students can share a guardian (siblings in the same school only).
-- consent_ref is the reference of the paper form the school holds (form number or register line), not a scan.
create table public.student_guardians (
  school_id    uuid not null,
  student_id   uuid not null,
  guardian_id  uuid not null,
  relationship public.guardian_relationship not null,
  is_primary   boolean not null default false,
  consent_ref  text check (char_length(btrim(consent_ref)) between 1 and 60),
  consent_on   date,
  ended_on     date,                                                            -- the link is ended, not deleted, while the student is on roll
  created_at   timestamptz not null default now(),
  primary key (school_id, student_id, guardian_id),
  foreign key (school_id, student_id) references public.students (school_id, id),
  foreign key (school_id, guardian_id) references public.guardians (school_id, id),
  check ((consent_ref is null) = (consent_on is null)),
  check (not (is_primary and ended_on is not null))
);
create unique index student_guardians_one_primary on public.student_guardians (school_id, student_id)
  where is_primary and ended_on is null;

-- A teacher or master dismisses an at-risk flag with a reason (ADR-0018 consequences). Not a record of fact about the child.
-- The flag returns when a later absence is approved (see derived-student-measures.md). No medical detail (BR-012).
create table public.student_flag_dismissals (
  id                        uuid primary key default gen_random_uuid(),
  school_id                 uuid not null references public.schools(id),
  student_id                uuid not null,
  dismissed_on              date not null,                                      -- set by the trigger to the school's today
  reason                    text not null check (char_length(btrim(reason)) between 10 and 300),
  dismissed_by_membership_id uuid not null,
  created_at                timestamptz not null default now(),
  unique (school_id, id),
  foreign key (school_id, student_id) references public.students (school_id, id),
  foreign key (school_id, dismissed_by_membership_id) references public.memberships (school_id, id)
);

-- Thresholds of the derived student measures, one row per school (ADR-0018 point 4). Views read these columns,
-- no number is written in a view. Defaults are the column defaults. The column names are the settings keys of
-- docs/04-data/derived-student-measures.md. The row is created with the school (trigger schools_after_insert).
create table public.student_measure_settings (
  school_id                uuid primary key references public.schools(id),
  consecutive_absence_days smallint not null default 3  check (consecutive_absence_days between 2 and 30),
  repeated_absence_window_days smallint not null default 20 check (repeated_absence_window_days between 5 and 90),
  repeated_absence_count   smallint not null default 5  check (repeated_absence_count between 2 and 40),
  pattern_window_days      smallint not null default 40 check (pattern_window_days between 10 and 120),
  pattern_min_absences     smallint not null default 4  check (pattern_min_absences between 3 and 20),
  pattern_share_pct        smallint not null default 60 check (pattern_share_pct between 40 and 100),
  trend_window_days        smallint not null default 20 check (trend_window_days between 5 and 60),
  trend_drop_points        smallint not null default 10 check (trend_drop_points between 1 and 50),
  rate_floor_pct           smallint not null default 80 check (rate_floor_pct between 50 and 99),
  min_days_for_rate        smallint not null default 10 check (min_days_for_rate between 1 and 60),
  rate_excludes_excused    boolean  not null default false,
  updated_at               timestamptz not null default now(),
  check (repeated_absence_count <= repeated_absence_window_days),
  check (pattern_min_absences <= pattern_window_days)
);

-- =============================================================================
-- 7. Attendance
-- =============================================================================
create table public.attendance_sessions (
  id                      uuid primary key default gen_random_uuid(),
  school_id               uuid not null references public.schools(id),
  stream_id               uuid not null,
  day                     date not null,
  status                  public.review_status not null default 'draft'
                            check (status in ('draft','submitted','returned','approved','revising')),
  revision_no             integer not null default 1 check (revision_no >= 1),   -- newest marks set
  approved_revision_no    integer,                                                -- the set that reports use (BR-009)
  submission_no           integer not null default 0,                             -- compare-and-set token (BR-029)
  revision_reason         text check (char_length(revision_reason) between 10 and 500),
  entered_by_membership_id uuid not null,
  submitted_by_membership_id uuid,
  submitted_at            timestamptz,
  approved_at             timestamptz,
  created_at              timestamptz not null default now(),
  updated_at              timestamptz not null default now(),
  unique (school_id, id),
  unique (school_id, stream_id, day),                                             -- BR-010
  foreign key (school_id, stream_id) references public.streams (school_id, id),
  foreign key (school_id, entered_by_membership_id) references public.memberships (school_id, id),
  foreign key (school_id, submitted_by_membership_id) references public.memberships (school_id, id),
  check (approved_revision_no is null or approved_revision_no <= revision_no),
  check (status not in ('approved','revising') or approved_revision_no is not null),
  check (status not in ('submitted','revising') or submitted_at is not null)
);

-- One row per student on the roll. Totals are never typed, they are counted from these rows (BR-006).
create table public.attendance_marks (
  school_id   uuid not null,
  session_id  uuid not null,
  revision_no integer not null check (revision_no >= 1),
  student_id  uuid not null,
  status      public.attendance_status not null default 'present',
  marked_at   timestamptz not null default now(),
  primary key (school_id, session_id, revision_no, student_id),
  foreign key (school_id, session_id) references public.attendance_sessions (school_id, id),
  foreign key (school_id, student_id) references public.students (school_id, id)
);

-- Approved figures per session and sex. Written only by the review function, from the marks.
-- It is the archive tier (ADR-0011) and the count-only view for roles that may not see names.
create table public.attendance_summaries (
  school_id   uuid not null,
  session_id  uuid not null,
  sex         public.sex_code not null,
  stream_id   uuid not null,
  day         date not null,
  revision_no integer not null,
  enrolled    integer not null check (enrolled >= 0),
  present     integer not null check (present >= 0),
  truant      integer not null check (truant >= 0),
  permitted   integer not null check (permitted >= 0),
  sick        integer not null check (sick >= 0),
  approved_at timestamptz not null default now(),
  primary key (school_id, session_id, sex),
  foreign key (school_id, session_id) references public.attendance_sessions (school_id, id),
  foreign key (school_id, stream_id) references public.streams (school_id, id),
  check (enrolled = present + truant + permitted + sick)                            -- BR-006, per sex
);

create table public.staff_attendance (
  id                       uuid primary key default gen_random_uuid(),
  school_id                uuid not null references public.schools(id),
  membership_id            uuid not null,
  day                      date not null,
  presence                 public.staff_presence not null,
  absence_reason           public.staff_absence_reason,
  status                   public.review_status not null default 'draft'
                             check (status in ('draft','submitted','returned','approved')),
  submission_no            integer not null default 0,
  entered_by_membership_id uuid not null,
  submitted_at             timestamptz,
  approved_at              timestamptz,
  created_at               timestamptz not null default now(),
  unique (school_id, id),
  unique (school_id, membership_id, day),
  foreign key (school_id, membership_id) references public.memberships (school_id, id),
  foreign key (school_id, entered_by_membership_id) references public.memberships (school_id, id),
  check (entered_by_membership_id <> membership_id),                               -- FR-STF-002
  check ((presence = 'absent') = (absence_reason is not null))
);

-- Discipline follow-up of an absent student (FR-ATT-007, Should, R2): contact made, outcome, next action date.
-- Only for a student who is absent in the APPROVED marks of the session, so the head sees approved data only.
-- No medical detail (BR-012). The free note is cleared when the student is pseudonymised (ADR-0011).
create table public.absentee_followups (
  id                       uuid primary key default gen_random_uuid(),
  school_id                uuid not null references public.schools(id),
  session_id               uuid not null,
  student_id               uuid not null,
  contact_kind             text not null check (contact_kind in ('phone','visit','letter','none')),
  contacted_on             date,
  outcome                  text not null check (outcome in ('pending','reached_guardian','not_reached','returned_to_school','transferred','other')),
  next_action_on           date,
  note                     text check (char_length(note) <= 500),
  entered_by_membership_id uuid not null,
  created_at               timestamptz not null default now(),
  updated_at               timestamptz not null default now(),
  unique (school_id, id),
  foreign key (school_id, session_id) references public.attendance_sessions (school_id, id),
  foreign key (school_id, student_id) references public.students (school_id, id),
  foreign key (school_id, entered_by_membership_id) references public.memberships (school_id, id),
  check (contact_kind = 'none' or contacted_on is not null),
  check (next_action_on is null or contacted_on is null or next_action_on >= contacted_on)
);

-- =============================================================================
-- 8. Documents (lesson plans and schemes of work) and lesson records
-- =============================================================================
create table public.documents (
  id                       uuid primary key default gen_random_uuid(),
  school_id                uuid not null references public.schools(id),
  kind                     public.doc_kind not null,
  title                    text not null check (char_length(btrim(title)) between 2 and 120),
  subject_id               uuid not null,
  stream_id                uuid,
  term_id                  uuid not null,
  owner_membership_id      uuid not null,
  entered_by_membership_id uuid not null,
  removed_at               timestamptz,
  created_at               timestamptz not null default now(),
  updated_at               timestamptz not null default now(),
  unique (school_id, id),
  foreign key (school_id, subject_id) references public.subjects (school_id, id),
  foreign key (school_id, stream_id) references public.streams (school_id, id),
  foreign key (school_id, term_id) references public.terms (school_id, id),
  foreign key (school_id, owner_membership_id) references public.memberships (school_id, id),
  foreign key (school_id, entered_by_membership_id) references public.memberships (school_id, id)
);

create table public.document_versions (
  id                       uuid primary key default gen_random_uuid(),
  school_id                uuid not null references public.schools(id),
  document_id              uuid not null,
  version_no               integer not null check (version_no >= 1),
  status                   public.review_status not null default 'draft'
                             check (status in ('draft','submitted','returned','approved','superseded')),
  paper_only               boolean not null default false,                         -- FR-DOC-003, shown as "Paper only"
  storage_path             text unique,                                           -- generated by the database, never by the client
  file_label               text check (char_length(file_label) <= 100),
  mime_type                text check (mime_type in ('application/pdf','application/msword',
                              'application/vnd.openxmlformats-officedocument.wordprocessingml.document','image/jpeg','image/png')),
  size_bytes               bigint check (size_bytes between 1 and 10485760),       -- 10 MB, OQ-020
  sha256                   text check (sha256 ~ '^[0-9a-f]{64}$'),
  attached_at              timestamptz,
  submission_no            integer not null default 0,
  entered_by_membership_id uuid not null,
  submitted_at             timestamptz,
  approved_at              timestamptz,
  created_at               timestamptz not null default now(),
  unique (school_id, id),
  unique (school_id, document_id, version_no),
  foreign key (school_id, document_id) references public.documents (school_id, id),
  foreign key (school_id, entered_by_membership_id) references public.memberships (school_id, id),
  check (not paper_only or storage_path is null),
  check (status in ('draft','returned') or paper_only or attached_at is not null)
);
-- at most one version in progress and at most one effective version per document
create unique index document_versions_one_working on public.document_versions (school_id, document_id)
  where status in ('draft','submitted','returned');
create unique index document_versions_one_approved on public.document_versions (school_id, document_id)
  where status = 'approved';

create table public.lesson_records (
  id                       uuid primary key default gen_random_uuid(),
  school_id                uuid not null references public.schools(id),
  slot_id                  uuid not null,
  occurrence_date          date not null,
  status                   public.review_status not null default 'draft'
                             check (status in ('draft','submitted','returned','approved','revising')),
  outcome                  public.lesson_outcome,
  topic_id                 uuid,
  subtopic_id              uuid,
  missed_reason            public.missed_reason,
  note                     text check (char_length(note) <= 500),
  document_id              uuid,                                                   -- the plan that covers it (FR-LES-004)
  teacher_membership_id    uuid not null,                                          -- who taught
  entered_by_membership_id uuid not null,                                          -- who keyed it (FR-LES-007)
  pending_revision         jsonb check (pending_revision is null or jsonb_typeof(pending_revision) = 'object'),
  revision_reason          text check (char_length(revision_reason) between 10 and 500),
  submission_no            integer not null default 0,
  submitted_at             timestamptz,
  approved_at              timestamptz,
  created_at               timestamptz not null default now(),
  updated_at               timestamptz not null default now(),
  unique (school_id, id),
  unique (school_id, slot_id, occurrence_date),                                    -- BR-010
  foreign key (school_id, slot_id) references public.timetable_slots (school_id, id),
  foreign key (school_id, topic_id) references public.topics (school_id, id),
  foreign key (school_id, subtopic_id) references public.subtopics (school_id, id),
  foreign key (school_id, document_id) references public.documents (school_id, id),
  foreign key (school_id, teacher_membership_id) references public.memberships (school_id, id),
  foreign key (school_id, entered_by_membership_id) references public.memberships (school_id, id),
  check (outcome is null
         or (outcome = 'taught' and missed_reason is null)
         or (outcome = 'not_taught' and missed_reason is not null)),
  check (status in ('draft','returned') or outcome is not null),
  check ((status = 'revising') = (pending_revision is not null)),
  check (status in ('draft','returned') or submitted_at is not null)
);

create table public.exercises (
  id               uuid primary key default gen_random_uuid(),
  school_id        uuid not null references public.schools(id),
  lesson_record_id uuid not null,
  given            boolean not null,
  exercise_count   smallint not null default 0 check (exercise_count between 0 and 50),
  marked           boolean not null default false,
  feedback_given   boolean not null default false,
  updated_at       timestamptz not null default now(),
  unique (school_id, id),
  unique (school_id, lesson_record_id),
  foreign key (school_id, lesson_record_id) references public.lesson_records (school_id, id),
  check (given or (exercise_count = 0 and not marked and not feedback_given))
);

-- =============================================================================
-- 9. Missed-lesson follow-up
-- =============================================================================
create table public.lesson_followups (
  id                              uuid primary key default gen_random_uuid(),
  school_id                       uuid not null references public.schools(id),
  lesson_record_id                uuid not null,
  state                           public.followup_state not null default 'recorded',
  explanation_kind                text check (explanation_kind in ('verbal','letter')),
  promised_at                     timestamptz,
  reschedule_count                smallint not null default 0 check (reschedule_count >= 0),
  makeup_lesson_record_id         uuid,
  makeup_reported_at              timestamptz,
  confirmed_by_membership_id      uuid,
  confirmed_without_teacher_report boolean not null default false,               -- BR-020 flag
  waiver_reason                   text check (char_length(waiver_reason) between 10 and 500),
  waiver_requested_by_membership_id uuid,
  waiver_requested_role           public.app_role check (waiver_requested_role in ('chief_academic','deputy_head')),
  head_comment                    text check (char_length(head_comment) between 10 and 500),
  closed_at                       timestamptz,
  created_at                      timestamptz not null default now(),
  updated_at                      timestamptz not null default now(),
  unique (school_id, id),
  unique (school_id, lesson_record_id),                                            -- one follow-up per missed period
  foreign key (school_id, lesson_record_id) references public.lesson_records (school_id, id),
  foreign key (school_id, makeup_lesson_record_id) references public.lesson_records (school_id, id),
  foreign key (school_id, confirmed_by_membership_id) references public.memberships (school_id, id),
  foreign key (school_id, waiver_requested_by_membership_id) references public.memberships (school_id, id),
  check (state <> 'promised' or promised_at is not null),
  check (state not in ('makeup_reported','compensated') or makeup_lesson_record_id is not null),
  check (state <> 'waived' or waiver_reason is not null),
  check (state <> 'closed' or (closed_at is not null and head_comment is not null))
);

create table public.followup_events (
  id                   uuid primary key default gen_random_uuid(),
  school_id            uuid not null references public.schools(id),
  followup_id          uuid not null,
  kind                 text not null check (kind in ('created','explanation','promise','reschedule','makeup_reported',
                         'confirmed','report_rejected','waiver_requested','waived','closed')),
  from_state           public.followup_state,
  to_state             public.followup_state not null,
  actor_membership_id  uuid,                                                        -- null = system
  promised_at          timestamptz,                                                 -- every promise stays (BR-024)
  note                 text check (char_length(note) <= 500),
  at                   timestamptz not null default now(),
  unique (school_id, id),
  foreign key (school_id, followup_id) references public.lesson_followups (school_id, id),
  foreign key (school_id, actor_membership_id) references public.memberships (school_id, id)
);

-- =============================================================================
-- 10. Communications
-- =============================================================================
create table public.announcements (
  id                   uuid primary key default gen_random_uuid(),
  school_id            uuid not null references public.schools(id),
  author_membership_id uuid not null,
  title                text not null check (char_length(btrim(title)) between 2 and 120),
  body                 text not null check (char_length(body) between 1 and 2000),
  audience             public.announcement_audience not null default 'all_staff',
  audience_role        public.app_role,
  audience_level_id    uuid,
  pinned               boolean not null default false,
  expires_at           timestamptz,
  created_at           timestamptz not null default now(),
  unique (school_id, id),
  foreign key (school_id, author_membership_id) references public.memberships (school_id, id),
  foreign key (school_id, audience_level_id) references public.levels (school_id, id),
  check ((audience = 'all_staff' and audience_role is null and audience_level_id is null)
      or (audience = 'role' and audience_role is not null and audience_level_id is null)
      or (audience = 'class_teachers_of_level' and audience_role is null and audience_level_id is not null))
);

create table public.duty_reports (
  id                   uuid primary key default gen_random_uuid(),
  school_id            uuid not null references public.schools(id),
  duty_date            date not null,
  author_membership_id uuid not null,
  categories           text[] not null check (cardinality(categories) > 0 and
                         categories <@ array['discipline','cleanliness','punctuality','safety','facilities','general','other']),
  body                 text check (char_length(body) <= 1000),                    -- no medical detail (FR-ANN-002)
  created_at           timestamptz not null default now(),
  unique (school_id, id),
  unique (school_id, duty_date, author_membership_id),
  foreign key (school_id, author_membership_id) references public.memberships (school_id, id)
);

create table public.notifications (
  id                     uuid primary key default gen_random_uuid(),
  school_id              uuid not null references public.schools(id),
  recipient_membership_id uuid not null,
  kind                   text not null check (kind ~ '^[a-z_.]{3,50}$'),           -- a code, the text is built by the client
  entity_type            text not null check (entity_type ~ '^[a-z_]{3,40}$'),
  entity_id              uuid not null,
  created_at             timestamptz not null default now(),
  read_at                timestamptz,
  unique (school_id, id),
  foreign key (school_id, recipient_membership_id) references public.memberships (school_id, id)
);

create table public.notification_outbox (
  id              uuid primary key default gen_random_uuid(),
  school_id       uuid not null references public.schools(id),
  notification_id uuid not null,
  channel         public.notification_channel not null,
  status          public.outbox_status not null default 'pending',
  attempts        smallint not null default 0,
  send_after      timestamptz not null default now(),
  sent_at         timestamptz,
  created_at      timestamptz not null default now(),
  unique (school_id, id),
  foreign key (school_id, notification_id) references public.notifications (school_id, id)
);

-- Belongs to a person, not to a school (a phone is used for every school the person works at).
create table public.device_tokens (
  id           uuid primary key default gen_random_uuid(),
  profile_id   uuid not null references public.profiles(id),
  platform     text not null check (platform in ('android','web')),
  token        text not null check (char_length(token) between 20 and 4096),
  created_at   timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  unique (profile_id, token)
);

-- =============================================================================
-- 11. Review control, idempotency, reports, audit
-- =============================================================================
-- Reference data: who reviews what, in which order (docs/02-requirements section 6). No school data.
create table public.review_chains (
  record_type       public.review_record_type not null,
  level             smallint not null check (level between 1 and 4),
  role              public.app_role not null,
  is_override       boolean not null default false,
  default_sla_hours integer check (default_sla_hours > 0),        -- SCHOOL hours after submission before this level may act (1 school day = 8)
  primary key (record_type, level),
  check ((level = 1) = (default_sla_hours is null))
);

create table public.review_events (
  id                    uuid primary key default gen_random_uuid(),
  school_id             uuid not null references public.schools(id),
  record_type           public.review_record_type not null,
  record_id             uuid not null,                              -- polymorphic, so no FK. school_id still carries the tenant
  submission_no         integer not null,
  is_revision           boolean not null default false,
  decision              public.review_decision not null,
  reviewer_membership_id uuid not null,
  subject_membership_id uuid,                                       -- the author, so they can read the outcome of their own record
  level                 smallint not null check (level between 1 and 4),
  basis                 public.review_basis not null,
  reason                text check (char_length(reason) between 10 and 500),
  at                    timestamptz not null default now(),
  unique (school_id, id),
  foreign key (school_id, reviewer_membership_id) references public.memberships (school_id, id),
  foreign key (school_id, subject_membership_id) references public.memberships (school_id, id),
  check (decision = 'approve' or reason is not null),               -- BR-005
  check (basis <> 'override' or reason is not null)                 -- BR-030
);

-- Receipts for safe retries (ADR-0009). Kept 30 days.
create table public.client_requests (
  school_id    uuid not null references public.schools(id),
  request_id   uuid not null,
  profile_id   uuid not null,
  fn           text not null,
  request_hash text not null,
  response     jsonb,
  created_at   timestamptz not null default now(),
  primary key (school_id, request_id)
);

create table public.evening_reports (
  id           uuid primary key default gen_random_uuid(),
  school_id    uuid not null references public.schools(id),
  report_date  date not null,
  generated_at timestamptz not null default now(),
  payload      jsonb not null default '{}'::jsonb check (jsonb_typeof(payload) = 'object'),  -- ids and counts only
  unique (school_id, id),
  unique (school_id, report_date)
);

-- Append-only, partitioned by month (ADR-0015). Identifiers only.
create table public.audit_log (
  id               bigint generated always as identity,
  school_id        uuid references public.schools(id),                 -- null only for platform events
  at               timestamptz not null default now(),
  actor_profile_id uuid,
  actor_kind       text not null default 'user' check (actor_kind in ('user','system','platform_admin','support_grant')),
  event            text not null check (private.audit_event_ok(event)),
  entity_type      text not null check (entity_type ~ '^[a-z_]{3,40}$'),
  entity_id        uuid,
  detail           jsonb check (private.audit_detail_ok(detail)),
  request_id       uuid,
  primary key (id, at)
) partition by range (at);

create function private.ensure_audit_partition(p_month date) returns text
language plpgsql set search_path = '' as $$
declare v_start date := pg_catalog.date_trunc('month', p_month)::date;
        v_name text := 'audit_log_' || pg_catalog.to_char(p_month, 'YYYY_MM');
begin
  if pg_catalog.to_regclass('public.' || pg_catalog.quote_ident(v_name)) is null then
    execute pg_catalog.format('create table public.%I partition of public.audit_log for values from (%L) to (%L)',
                              v_name, v_start, (v_start + interval '1 month')::date);
    -- A partition can be queried directly and then parent policies do not apply: lock it completely.
    execute pg_catalog.format('alter table public.%I enable row level security', v_name);
    execute pg_catalog.format('alter table public.%I force row level security', v_name);
    execute pg_catalog.format('revoke all on public.%I from anon, authenticated', v_name);
  end if;
  return v_name;
end $$;

create table public.audit_log_default partition of public.audit_log default;   -- safety net, should stay empty
do $$ declare i int; begin
  for i in -1..13 loop perform private.ensure_audit_partition((current_date + (i || ' month')::interval)::date); end loop;
end $$;

-- Indexes beyond the keys and exclusion constraints above. Chosen from the query shapes in the policies
-- and workflow functions. Not load tested (see docs/04-data/README.md, known gaps).
create index memberships_profile_idx        on public.memberships (profile_id);
create index role_assignments_member_idx    on public.role_assignments (school_id, membership_id);
create index delegations_delegator_idx      on public.delegations (school_id, delegator_membership_id, valid_to);
create index support_grants_grantee_idx     on public.support_grants (grantee_profile_id) where revoked_at is null;
create index enrolments_stream_idx          on public.enrolments (school_id, stream_id, valid_from);
create index attendance_sessions_day_idx    on public.attendance_sessions (school_id, day, status);
create index attendance_marks_student_idx   on public.attendance_marks (school_id, student_id);
create index student_status_events_student_idx on public.student_status_events (school_id, student_id, effective_on);
create index student_guardians_guardian_idx on public.student_guardians (school_id, guardian_id);
create index student_flag_dismissals_student_idx on public.student_flag_dismissals (school_id, student_id, dismissed_on);
create index absentee_followups_session_idx on public.absentee_followups (school_id, session_id, student_id);
create index staff_attendance_day_idx       on public.staff_attendance (school_id, day, status);
create index lesson_records_teacher_idx     on public.lesson_records (school_id, teacher_membership_id, occurrence_date);
create index lesson_records_status_idx      on public.lesson_records (school_id, status);
create index lesson_followups_state_idx     on public.lesson_followups (school_id, state);
create index documents_owner_idx            on public.documents (school_id, owner_membership_id);
create index review_events_record_idx       on public.review_events (school_id, record_id);
create index notifications_inbox_idx        on public.notifications (recipient_membership_id, created_at desc) where read_at is null;
create index notification_outbox_due_idx    on public.notification_outbox (send_after) where status = 'pending';
create index client_requests_age_idx        on public.client_requests (created_at);
create index audit_log_school_at_idx        on public.audit_log (school_id, at desc);

-- Updated-at maintenance on every table that has the column.
do $$ declare t text; begin
  for t in select c.table_name from information_schema.columns c
           join information_schema.tables tb on tb.table_schema = c.table_schema and tb.table_name = c.table_name
           where c.table_schema = 'public' and c.column_name = 'updated_at' and tb.table_type = 'BASE TABLE'
  loop
    execute format('create trigger %I before update on public.%I for each row execute function private.touch_updated_at()',
                   t || '_touch', t);
  end loop;
end $$;

-- Reference rows: the review chains. Levels above 1 become eligible after the SLA, or earlier by
-- delegation, exclusion or vacancy (ADR-0003). Staff attendance is never an input (BR-028).
-- SLA values are SCHOOL hours counted from submission (one school day = 8 school hours at the default opening hours):
--   attendance   level 2 after 3 school hours, level 3 after 1 school day (8), level 4 after 2 school days (16)
--   lesson, document   level 2 after 1 school day (8), level 3 after 2 school days (16)
--   staff attendance   level 2 after 1 school day (8)
insert into public.review_chains (record_type, level, role, is_override, default_sla_hours) values
  ('attendance','1','senior_discipline',   false, null),
  ('attendance','2','assistant_discipline',false, 3),
  ('attendance','3','deputy_head',         false, 8),
  ('attendance','4','head_teacher',        true,  16),
  ('lesson',    '1','chief_academic',      false, null),
  ('lesson',    '2','deputy_head',         false, 8),
  ('lesson',    '3','head_teacher',        true,  16),
  ('document',  '1','chief_academic',      false, null),
  ('document',  '2','deputy_head',         false, 8),
  ('document',  '3','head_teacher',        true,  16),
  ('staff_attendance','1','deputy_head',   false, null),
  ('staff_attendance','2','head_teacher',  false, 8);

-- =============================================================================
-- 12. Helper functions (schema private)
-- =============================================================================
-- Rules for every SECURITY DEFINER function below (authorization-and-tenancy.md section 6):
--   * set search_path = '' and every object schema-qualified
--   * identity is auth.uid(); no user id argument exists anywhere
--   * execute revoked from public and anon; granted only where a policy or the app needs it (section 15)
-- Ownership: the validation run used the superuser. In Supabase the functions are owned by the
-- migration role (postgres), which has BYPASSRLS. FORCE ROW LEVEL SECURITY is set on all tables so
-- that an owner without BYPASSRLS would be subject to the policies.

create function private.aal_is2() returns boolean
language sql stable set search_path = '' as $$
  select coalesce(
    nullif(pg_catalog.current_setting('request.jwt.claim.aal', true), ''),
    (nullif(pg_catalog.current_setting('request.jwt.claims', true), '')::jsonb) ->> 'aal') = 'aal2';
$$;

-- Schools where the caller is an active member. Empty while a temporary password is unchanged (BR-038).
create function private.my_school_ids() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select m.school_id
  from public.memberships m
  join public.schools s  on s.id = m.school_id
  join public.profiles p on p.id = m.profile_id
  where m.profile_id = auth.uid() and m.status = 'active'
    and s.status in ('pilot','active')
    and not p.must_change_password;
$$;

create function private.my_membership(p_school uuid) returns uuid
language sql stable security definer set search_path = '' as $$
  select m.id from public.memberships m
  where m.school_id = p_school and m.profile_id = auth.uid() and m.status = 'active'
    and p_school in (select private.my_school_ids());        -- school status and temporary password apply everywhere
$$;

-- Internal: takes any school id, so it is NOT granted to users (it would reveal the time zone of a foreign school).
-- Policies use my_school_today, which answers only for the caller's own schools.
create function private.school_today(p_school uuid) returns date
language sql stable security definer set search_path = '' as $$
  select (pg_catalog.now() at time zone s.timezone)::date from public.schools s where s.id = p_school;
$$;

create function private.my_school_today(p_school uuid) returns date
language sql stable security definer set search_path = '' as $$
  select private.school_today(p_school) where p_school in (select private.my_school_ids());
$$;

create function private.is_platform_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.platform_admins a
    join public.profiles p on p.id = a.profile_id
    where a.profile_id = auth.uid() and not p.must_change_password)
    and private.aal_is2();                                   -- FR-AUT-005: two-factor is mandatory
$$;

-- A support grant counts only when the school leadership confirmed it (a second person), the grantee is
-- platform staff with a two-factor session, and the table is inside the granted scope (FR-SCH-005).
-- p_table null asks "any valid grant for this school" (used by the tenant floor).
create function private.has_support_grant(p_school uuid, p_table text default null) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.support_grants g
    join public.schools s on s.id = g.school_id
    where g.school_id = p_school and g.grantee_profile_id = auth.uid()
      and g.confirmed_at is not null
      and g.revoked_at is null and pg_catalog.now() >= g.starts_at and pg_catalog.now() < g.expires_at
      and s.status <> 'archived'
      and (p_table is null or p_table = any (g.scopes)))
    and private.is_platform_admin();
$$;

-- Members plus valid support grants. Used only by the SELECT tenant floor.
create function private.readable_school_ids() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select private.my_school_ids()
  union
  select g.school_id from public.support_grants g
  where g.grantee_profile_id = auth.uid() and private.has_support_grant(g.school_id);
$$;

create function private.is_on_duty(p_school uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.duty_roster d
    join public.memberships m on m.school_id = d.school_id and m.id = d.membership_id
    where d.school_id = p_school and m.profile_id = auth.uid() and m.status = 'active'
      and p_school in (select private.my_school_ids())
      and private.school_today(p_school) between d.starts_on and d.ends_on);
$$;

-- The one place that turns role_assignments into a yes or no.
-- Dates are judged in the school's own "today". A role in the school's mfa_roles list only counts
-- when the session is aal2, if the person is flagged mfa_required (identity-and-auth.md section 6).
create function private.has_role(p_school uuid, p_role public.app_role) returns boolean
language plpgsql stable security definer set search_path = '' as $$
begin
  if p_role = 'duty_teacher' then
    return private.is_on_duty(p_school);
  end if;
  return exists (
    select 1
    from public.role_assignments ra
    join public.memberships m   on m.school_id = ra.school_id and m.id = ra.membership_id
    join public.profiles p      on p.id = m.profile_id
    join public.school_settings ss on ss.school_id = ra.school_id
    where ra.school_id = p_school and ra.role = p_role
      and m.profile_id = auth.uid() and m.status = 'active'
      and p_school in (select private.my_school_ids())
      and private.school_today(p_school) between ra.valid_from and coalesce(ra.valid_to, 'infinity'::date)
      and (not (p_role = any (ss.mfa_roles)) or not p.mfa_required or private.aal_is2()));
end $$;

create function private.has_any_role(p_school uuid, variadic p_roles text[]) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from pg_catalog.unnest(p_roles) r where private.has_role(p_school, r::public.app_role));
$$;

-- Streams where the caller holds a class_teacher or subject_teacher assignment today.
create function private.my_stream_ids(p_school uuid, p_role public.app_role default null) returns setof uuid
language sql stable security definer set search_path = '' as $$
  select ra.stream_id
  from public.role_assignments ra
  join public.memberships m on m.school_id = ra.school_id and m.id = ra.membership_id
  where ra.school_id = p_school and m.profile_id = auth.uid() and m.status = 'active'
    and ra.role in ('class_teacher','subject_teacher') and (p_role is null or ra.role = p_role)
    and ra.stream_id is not null and p_school in (select private.my_school_ids())
    and private.school_today(p_school) between ra.valid_from and coalesce(ra.valid_to, 'infinity'::date);
$$;

create function private.is_class_teacher_of(p_school uuid, p_stream uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_stream in (select private.my_stream_ids(p_school, 'class_teacher'));
$$;

-- Not roll-dated: any enrolment, past or present, in a stream the caller teaches. A teacher of a former stream keeps reading the student row
-- and the derived views (documented limit, roles-and-permissions section 7, test T21.34b).
create function private.student_in_my_streams(p_school uuid, p_student uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.enrolments e
    where e.school_id = p_school and e.student_id = p_student
      and e.stream_id in (select private.my_stream_ids(p_school)));
$$;

-- The student is on the roll today of a stream where the caller is class teacher. Guardian contact and status history
-- are read by this rule (not by the wider student_in_my_streams, which also admits subject teachers).
create function private.student_in_my_class(p_school uuid, p_student uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.enrolments e
    where e.school_id = p_school and e.student_id = p_student
      and e.stream_id in (select private.my_stream_ids(p_school, 'class_teacher'))
      and pg_catalog.daterange(e.valid_from, e.valid_to, '[)') @> private.school_today(p_school));
$$;

-- Internal helper, not granted to users (it takes a school id and does not compare it with the caller's schools).
-- The school's own working days decide (school_settings.working_days), so a Saturday school is a setting.
create function private.is_school_day(p_school uuid, p_day date) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.terms t where t.school_id = p_school and p_day between t.starts_on and t.ends_on)
     and not exists (select 1 from public.holidays h where h.school_id = p_school and h.on_date = p_day)
     and exists (select 1 from public.school_settings ss
                 where ss.school_id = p_school and pg_catalog.date_part('isodow', p_day)::smallint = any (ss.working_days));
$$;

-- The instant when p_minutes of SCHOOL time have passed after p_from: only minutes between day_start and
-- day_end of a school day count (ADR-0003, FR-ATT-004). A Friday 14:00 submission with a 3 hour deadline
-- ends Monday 09:00 at the default hours. Beyond the last term with a calendar the remaining minutes count
-- as elapsed time, so the function always terminates. Internal, not granted to users.
create function private.school_deadline(p_school uuid, p_from timestamptz, p_minutes integer) returns timestamptz
language plpgsql stable security definer set search_path = '' as $$
declare
  ss public.school_settings; tz text; v_local timestamp; v_d date; v_open timestamp; v_close timestamp;
  v_from timestamp; v_left integer := p_minutes; v_avail integer; v_last date; v_round integer := 0;
begin
  select * into ss from public.school_settings x where x.school_id = p_school;
  select s.timezone into tz from public.schools s where s.id = p_school;
  if ss.school_id is null or tz is null then return p_from + pg_catalog.make_interval(mins => p_minutes); end if;
  select pg_catalog.max(t.ends_on) into v_last from public.terms t where t.school_id = p_school;
  v_local := p_from at time zone tz;
  v_d := v_local::date;
  while v_d <= coalesce(v_last, v_d) and v_round < 800 loop
    v_round := v_round + 1;
    if private.is_school_day(p_school, v_d) then
      v_open := v_d + ss.day_start; v_close := v_d + ss.day_end;
      if v_local < v_close then
        v_from := greatest(v_local, v_open);
        v_avail := (pg_catalog.date_part('epoch', v_close - v_from) / 60)::integer;
        if v_avail >= v_left then return (v_from + pg_catalog.make_interval(mins => v_left)) at time zone tz; end if;
        v_left := v_left - v_avail;
      end if;
    end if;
    v_d := v_d + 1;
  end loop;
  -- past the end of the calendar: the rest counts as elapsed time after the last school minute
  return (greatest(v_local, (v_d + time '00:00')) + pg_catalog.make_interval(mins => v_left)) at time zone tz;
end $$;

-- School days in the range (p_from, p_to]. Used for the back-date limit (FR-ATT-011).
create function private.school_days_after(p_school uuid, p_from date, p_to date) returns integer
language sql stable security definer set search_path = '' as $$
  select pg_catalog.count(*)::integer
  from pg_catalog.generate_series(0, greatest(p_to - p_from - 1, -1)) g
  where private.is_school_day(p_school, p_from + 1 + g);
$$;

-- Students on the roll of a stream on a day (ADR-0010).
create function private.roll_on(p_school uuid, p_stream uuid, p_day date) returns setof uuid
language sql stable security definer set search_path = '' as $$
  select e.student_id from public.enrolments e
  where e.school_id = p_school and e.stream_id = p_stream
    and pg_catalog.daterange(e.valid_from, e.valid_to, '[)') @> p_day;
$$;

-- Lesson-entry rule (FR-LES-007). The caller keys a record or document for p_teacher.
create function private.mode_allows_entry(p_school uuid, p_teacher uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce((
    select (private.my_membership(p_school) = p_teacher
              and ss.lesson_entry_mode in ('teacher_self','both')
              and private.has_role(p_school, 'subject_teacher'))
        or (private.my_membership(p_school) <> p_teacher
              and ss.lesson_entry_mode in ('academic_office','both')
              and private.has_any_role(p_school, 'assistant_academic','chief_academic'))
    from public.school_settings ss where ss.school_id = p_school), false);
$$;

-- One rule decides document visibility. document_visible works on the row values (usable in the table
-- policy, also for INSERT ... RETURNING), can_read_document looks the row up (usable from storage and from
-- document_versions). Both call the same rule, so they cannot drift.
create function private.document_visible(p_school uuid, p_owner uuid, p_entered_by uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_school in (select private.my_school_ids())
     and (private.has_any_role(p_school, 'school_admin','head_teacher','deputy_head','chief_academic','assistant_academic')
          or p_owner = private.my_membership(p_school)
          or p_entered_by = private.my_membership(p_school));
$$;

create function private.can_read_document(p_school uuid, p_document uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.documents d
    where d.school_id = p_school and d.id = p_document and d.removed_at is null
      and private.document_visible(d.school_id, d.owner_membership_id, d.entered_by_membership_id));
$$;

create function private.role_holders(p_school uuid, p_role public.app_role) returns uuid[]
language sql stable security definer set search_path = '' as $$
  select coalesce(pg_catalog.array_agg(distinct ra.membership_id), '{}'::uuid[])
  from public.role_assignments ra
  join public.memberships m on m.school_id = ra.school_id and m.id = ra.membership_id
  where ra.school_id = p_school and ra.role = p_role and m.status = 'active'
    and private.school_today(p_school) between ra.valid_from and coalesce(ra.valid_to, 'infinity'::date);
$$;

-- =============================================================================
-- 13. Audit, idempotency, notifications (internal, never granted to users)
-- =============================================================================
create function private.audit_write(p_school uuid, p_event text, p_entity_type text, p_entity_id uuid,
                                    p_detail jsonb default null, p_request uuid default null) returns void
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.audit_log (school_id, actor_profile_id, actor_kind, event, entity_type, entity_id, detail, request_id)
  values (p_school, auth.uid(), case when auth.uid() is null then 'system' else 'user' end,
          p_event, p_entity_type, p_entity_id, p_detail, p_request);
end $$;

-- Returns the stored response when the same request id was already processed (ADR-0009).
-- Same id with different content is an error. Call after the caller is authorised for the school.
create function private.idem_begin(p_school uuid, p_request uuid, p_fn text, p_hash text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_n integer; v_hash text; v_resp jsonb;
begin
  if p_request is null then raise exception 'request_id_required' using errcode = '22023'; end if;
  insert into public.client_requests (school_id, request_id, profile_id, fn, request_hash)
  values (p_school, p_request, auth.uid(), p_fn, pg_catalog.md5(p_fn || ':' || p_hash))
  on conflict do nothing;
  get diagnostics v_n = row_count;
  if v_n = 1 then return null; end if;
  select c.request_hash, c.response into v_hash, v_resp
  from public.client_requests c where c.school_id = p_school and c.request_id = p_request;
  if v_hash is distinct from pg_catalog.md5(p_fn || ':' || p_hash) then
    raise exception 'idempotency_conflict' using errcode = '22023';
  end if;
  if v_resp is null then raise exception 'request_in_progress' using errcode = '55000'; end if;
  return v_resp;
end $$;

create function private.idem_end(p_school uuid, p_request uuid, p_response jsonb) returns jsonb
language sql security definer set search_path = '' as $$
  update public.client_requests set response = p_response
  where school_id = p_school and request_id = p_request
  returning p_response;
$$;

create function private.notify(p_school uuid, p_recipients uuid[], p_kind text, p_entity_type text, p_entity_id uuid)
returns void language sql security definer set search_path = '' as $$
  with n as (
    insert into public.notifications (school_id, recipient_membership_id, kind, entity_type, entity_id)
    select p_school, r, p_kind, p_entity_type, p_entity_id from pg_catalog.unnest(p_recipients) r
    returning id)
  insert into public.notification_outbox (school_id, notification_id, channel)
  select p_school, n.id, 'push' from n;
$$;

-- =============================================================================
-- 14. Review eligibility (ADR-0003): a pure function of stored data
-- =============================================================================
-- For each level of the chain: who may act now, and why this level is open.
-- Inputs are only delegations, the SLA since submission, exclusion of the author and the teacher
-- concerned, and vacancy. Staff attendance is not an input (BR-028).
create function private.review_eligibility(p_school uuid, p_type public.review_record_type,
    p_excluded uuid[], p_submitted_at timestamptz, p_at timestamptz)
returns table (lvl smallint, chain_role public.app_role, is_override boolean, eligible boolean,
               basis public.review_basis, holders uuid[], direct_holders uuid[])
language plpgsql stable security definer set search_path = '' as $$
declare
  c record;
  v_today date := private.school_today(p_school);
  v_excl uuid[] := pg_catalog.array_remove(coalesce(p_excluded, '{}'::uuid[]), null);
  v_ovr jsonb;
  v_total uuid[]; v_after uuid[]; v_hold uuid[]; v_deleg uuid[];
  v_prev_elig boolean := true; v_prev_total integer := 0; v_prev_after integer := 0; v_prev_hold integer := 0;
  v_sla integer; v_elig boolean; v_basis public.review_basis;
begin
  select ss.sla_hours_override into v_ovr from public.school_settings ss where ss.school_id = p_school;
  for c in select rc.* from public.review_chains rc where rc.record_type = p_type order by rc.level loop
    v_total := array(
      select distinct ra.membership_id from public.role_assignments ra
      join public.memberships m on m.school_id = ra.school_id and m.id = ra.membership_id
      where ra.school_id = p_school and ra.role = c.role and m.status = 'active'
        and v_today between ra.valid_from and coalesce(ra.valid_to, 'infinity'::date));
    v_after := array(select x from pg_catalog.unnest(v_total) x where x <> all (v_excl));   -- exclusion
    v_hold := array(                                                                     -- minus delegated away
      select x from pg_catalog.unnest(v_after) x
      where not exists (select 1 from public.delegations d
                        where d.school_id = p_school and d.delegator_membership_id = x
                          and p_type = any (d.record_types) and v_today between d.valid_from and d.valid_to));
    v_deleg := array(                                                                    -- plus delegates
      select d.delegate_membership_id from public.delegations d
      join public.memberships dm on dm.school_id = d.school_id and dm.id = d.delegate_membership_id
      where d.school_id = p_school and d.delegator_membership_id = any (v_after)
        and d.delegate_membership_id is not null and dm.status = 'active'
        and p_type = any (d.record_types) and v_today between d.valid_from and d.valid_to
        and d.delegate_membership_id <> all (v_excl));
    v_hold := array(select distinct u from pg_catalog.unnest(v_hold || v_deleg) u);

    if c.level = 1 then
      v_elig := true; v_basis := 'normal';
    else
      v_sla := coalesce((v_ovr -> p_type::text ->> c.level::text)::integer, c.default_sla_hours);
      if v_prev_elig and v_prev_hold = 0 then
        v_elig := true;
        v_basis := case when v_prev_total = 0 then 'vacant'::public.review_basis
                        when v_prev_after = 0 then 'exclusion'::public.review_basis
                        else 'delegation'::public.review_basis end;
      elsif p_at >= private.school_deadline(p_school, coalesce(p_submitted_at, p_at), v_sla * 60) then   -- school hours
        v_elig := true; v_basis := 'timeout';
      else
        v_elig := false; v_basis := null;
      end if;
    end if;

    lvl := c.level; chain_role := c.role; is_override := c.is_override; eligible := v_elig;
    basis := v_basis; holders := v_hold; direct_holders := v_total;
    return next;

    v_prev_elig := v_elig;
    v_prev_total := pg_catalog.cardinality(v_total);
    v_prev_after := pg_catalog.cardinality(v_after);
    v_prev_hold := pg_catalog.cardinality(v_hold);
  end loop;
end $$;

-- The gate every review function passes first. Raises, or returns who reviews, at which level, why.
create function private.review_gate(p_school uuid, p_type public.review_record_type, p_excluded uuid[],
    p_submitted_at timestamptz, p_decision public.review_decision, p_reason text,
    out o_membership uuid, out o_level smallint, out o_basis public.review_basis)
language plpgsql stable security definer set search_path = '' as $$
declare r record; v_any boolean;
begin
  o_membership := private.my_membership(p_school);
  if o_membership is null then raise exception 'not_allowed' using errcode = '42501'; end if;
  if o_membership = any (pg_catalog.array_remove(coalesce(p_excluded, '{}'::uuid[]), null)) then
    raise exception 'no_self_review' using errcode = '42501';                           -- BR-004
  end if;
  select bool_or(o_membership = any (e.holders)) into v_any
  from private.review_eligibility(p_school, p_type, p_excluded, p_submitted_at, pg_catalog.now()) e;
  if not coalesce(v_any, false) then
    -- holds no reviewing role for this record type, or holds one that is excluded or delegated away
    raise exception 'not_a_reviewer' using errcode = '42501';
  end if;
  select e.* into r
  from private.review_eligibility(p_school, p_type, p_excluded, p_submitted_at, pg_catalog.now()) e
  where e.eligible and o_membership = any (e.holders)
  order by e.lvl limit 1;
  if not found then raise exception 'not_yet_eligible' using errcode = '42501'; end if;
  if o_membership = any (r.direct_holders) and not private.has_role(p_school, r.chain_role) then
    raise exception 'mfa_required' using errcode = '42501';                             -- aal2 needed
  end if;
  if p_decision = 'return' and char_length(btrim(coalesce(p_reason, ''))) < 10 then
    raise exception 'reason_required' using errcode = '22023';                          -- BR-005
  end if;
  if r.is_override and char_length(btrim(coalesce(p_reason, ''))) < 10 then
    raise exception 'override_comment_required' using errcode = '22023';                -- BR-030
  end if;
  o_level := r.lvl;
  o_basis := case when r.is_override then 'override'::public.review_basis else r.basis end;
end $$;

-- Is the caller one of the people who may review this item right now (same inputs as review_gate)?
-- This lets the head teacher read an item at the moment it reaches the head's level, so the override is
-- informed, and not before (roles-and-permissions.md rule 4, AT-004). It answers only about the caller, so it is
-- safe to grant: a foreign school id gives false because my_membership is null there.
create function private.can_review_now(p_school uuid, p_type public.review_record_type, p_excluded uuid[], p_submitted_at timestamptz)
returns boolean language plpgsql stable security definer set search_path = '' as $$
declare v_me uuid := private.my_membership(p_school);
begin
  if v_me is null or v_me = any (pg_catalog.array_remove(coalesce(p_excluded, '{}'::uuid[]), null)) then return false; end if;
  return exists (select 1 from private.review_eligibility(p_school, p_type, p_excluded, p_submitted_at, pg_catalog.now()) e
                 where e.eligible and v_me = any (e.holders));
end $$;

-- Is p_membership a discipline master of the caller's school today? Used by the staff attendance policy so that
-- deputy_head may enter the attendance of a discipline master (state-machines.md section 5).
create function private.is_discipline_master(p_school uuid, p_membership uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_school in (select private.my_school_ids())
     and exists (select 1 from public.role_assignments ra
                 where ra.school_id = p_school and ra.membership_id = p_membership
                   and ra.role in ('senior_discipline','assistant_discipline')
                   and private.school_today(p_school) between ra.valid_from and coalesce(ra.valid_to, 'infinity'::date));
$$;

-- Write the review record, the audit row and the notification for the author. One place, so no review skips any.
create function private.finish_review(p_school uuid, p_type public.review_record_type, p_record uuid,
    p_submission integer, p_is_revision boolean, p_decision public.review_decision,
    p_reviewer uuid, p_author uuid, p_level smallint, p_basis public.review_basis,
    p_reason text, p_audit_event text, p_request uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.review_events (school_id, record_type, record_id, submission_no, is_revision, decision,
                                    reviewer_membership_id, subject_membership_id, level, basis, reason)
  values (p_school, p_type, p_record, p_submission, p_is_revision, p_decision, p_reviewer, p_author,
          p_level, p_basis, nullif(btrim(p_reason), ''));
  perform private.audit_write(p_school, p_audit_event, p_type::text, p_record,
          pg_catalog.jsonb_build_object('level', p_level, 'basis', p_basis::text, 'decision', p_decision::text), p_request);
  if p_basis = 'override' then
    perform private.audit_write(p_school, 'review.override', p_type::text, p_record,
            pg_catalog.jsonb_build_object('level', p_level), p_request);
  end if;
  if p_author is not null then
    perform private.notify(p_school, array[p_author], 'review.' || p_decision::text, p_type::text, p_record);
  end if;
end $$;

-- Tell everyone who may review now that an item is waiting.
create function private.notify_reviewers(p_school uuid, p_type public.review_record_type, p_record uuid,
    p_excluded uuid[], p_submitted_at timestamptz) returns void
language plpgsql security definer set search_path = '' as $$
declare v_to uuid[];
begin
  v_to := array(select distinct h from private.review_eligibility(p_school, p_type, p_excluded, p_submitted_at, pg_catalog.now()) e,
                pg_catalog.unnest(e.holders) h where e.eligible and not e.is_override);
  if pg_catalog.cardinality(v_to) > 0 then
    perform private.notify(p_school, v_to, 'review.needed', p_type::text, p_record);
  end if;
end $$;

-- =============================================================================
-- 15. Triggers that keep invariants
-- =============================================================================
-- Authenticated and anon have no DELETE privilege anywhere. This trigger is the second lock (ADR-0015).
create function private.block_user_delete() returns trigger
language plpgsql set search_path = '' as $$
begin
  if current_user in ('authenticated','anon') then
    raise exception 'delete_not_allowed' using errcode = '42501';
  end if;
  return old;
end $$;

create function private.block_audit_change() returns trigger
language plpgsql set search_path = '' as $$
begin raise exception 'audit_log_is_append_only' using errcode = '42501'; end $$;

create function private.terms_validate() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.academic_years y where y.school_id = new.school_id and y.id = new.academic_year_id
                 and new.starts_on >= y.starts_on and new.ends_on <= y.ends_on) then
    raise exception 'term_outside_year' using errcode = '23514';
  end if;
  return new;
end $$;

create function private.sessions_validate() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.day > private.school_today(new.school_id) then raise exception 'future_day' using errcode = '23514'; end if;   -- FR-ATT-012
  if not private.is_school_day(new.school_id, new.day) then raise exception 'not_a_school_day' using errcode = '23514'; end if; -- BR-011
  return new;
end $$;

-- A mark must belong to a student on the roll that day, in a revision the session knows.
create function private.marks_validate() returns trigger
language plpgsql security definer set search_path = '' as $$
declare s public.attendance_sessions;
begin
  select * into s from public.attendance_sessions x where x.school_id = new.school_id and x.id = new.session_id;
  if not found or new.revision_no > s.revision_no then raise exception 'unknown_revision' using errcode = '23514'; end if;
  if not exists (select 1 from private.roll_on(s.school_id, s.stream_id, s.day) r where r = new.student_id) then
    raise exception 'student_not_on_roll' using errcode = '23514';                      -- BR-006: no name outside the roll
  end if;
  return new;
end $$;

create function private.lessons_validate() returns trigger
language plpgsql security definer set search_path = '' as $$
declare sl public.timetable_slots; v_limit integer; v_level uuid; v_subject uuid;
begin
  select * into sl from public.timetable_slots x where x.school_id = new.school_id and x.id = new.slot_id;
  if tg_op = 'INSERT' then
    if extract(isodow from new.occurrence_date)::integer <> sl.weekday
       or new.occurrence_date < sl.valid_from or (sl.valid_to is not null and new.occurrence_date > sl.valid_to) then
      raise exception 'date_not_in_slot' using errcode = '23514';
    end if;
    if new.occurrence_date > private.school_today(new.school_id) then raise exception 'future_day' using errcode = '23514'; end if;
    if not private.is_school_day(new.school_id, new.occurrence_date) then raise exception 'not_a_school_day' using errcode = '23514'; end if;
    select ss.backdate_days into v_limit from public.school_settings ss where ss.school_id = new.school_id;
    if private.school_days_after(new.school_id, new.occurrence_date, private.school_today(new.school_id)) > v_limit then
      raise exception 'backdate_limit' using errcode = '23514';                          -- FR-LES-010
    end if;
    if new.teacher_membership_id <> sl.teacher_membership_id then
      raise exception 'teacher_not_in_slot' using errcode = '23514';                     -- cover teachers: release R2
    end if;
  end if;
  if new.topic_id is not null then
    select st.level_id into v_level from public.streams st where st.school_id = sl.school_id and st.id = sl.stream_id;
    if not exists (select 1 from public.topics t join public.class_subjects cs on cs.school_id = t.school_id and cs.id = t.class_subject_id
                   where t.school_id = new.school_id and t.id = new.topic_id
                     and cs.subject_id = sl.subject_id and cs.level_id = v_level) then
      raise exception 'topic_not_in_subject' using errcode = '23514';
    end if;
  end if;
  if new.subtopic_id is not null and not exists (
       select 1 from public.subtopics s where s.school_id = new.school_id and s.id = new.subtopic_id and s.topic_id = new.topic_id) then
    raise exception 'subtopic_not_in_topic' using errcode = '23514';
  end if;
  return new;
end $$;

-- BR-008: the last school_admin cannot be removed or suspended.
create function private.assert_school_has_admin(p_school uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (
    select 1 from public.role_assignments ra
    join public.memberships m on m.school_id = ra.school_id and m.id = ra.membership_id
    where ra.school_id = p_school and ra.role = 'school_admin' and m.status = 'active'
      and private.school_today(p_school) between ra.valid_from and coalesce(ra.valid_to, 'infinity'::date)) then
    raise exception 'last_school_admin' using errcode = '23514';
  end if;
end $$;

create function private.memberships_before_update() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.status = 'deactivated' and old.status <> 'deactivated' then new.deactivated_at := pg_catalog.now(); end if;
  if new.status <> 'deactivated' and old.status = 'deactivated' then new.deactivated_at := null; end if;
  return new;
end $$;

create function private.memberships_after_update() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_today date := private.school_today(new.school_id);
begin
  if old.status = 'active' and new.status <> 'active' then
    -- FR-USR-009: all assignments end in the same transaction
    update public.role_assignments ra
       set valid_to = case when ra.valid_from > v_today then ra.valid_from else v_today end
     where ra.school_id = new.school_id and ra.membership_id = new.id
       and (ra.valid_to is null or ra.valid_to > v_today);
    perform private.assert_school_has_admin(new.school_id);
    perform private.audit_write(new.school_id, 'membership.deactivated', 'membership', new.id,
            pg_catalog.jsonb_build_object('to', new.status::text));
  elsif old.status <> 'active' and new.status = 'active' then
    perform private.audit_write(new.school_id, 'membership.reactivated', 'membership', new.id);
  end if;
  return new;
end $$;

-- A person cannot be given a reviewer role without the leadership hearing about it. The insert policy already
-- refuses a school_admin who grants a role to their own membership; this alert covers the remaining path, a
-- second person granting it (FR-USR-007). Users only: fixtures, jobs and create_school run without a caller.
create function private.role_assignments_after_insert() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_to uuid[];
begin
  update public.profiles p set mfa_required = true
   where p.id = (select m.profile_id from public.memberships m where m.school_id = new.school_id and m.id = new.membership_id)
     and exists (select 1 from public.school_settings ss where ss.school_id = new.school_id and new.role = any (ss.mfa_roles));
  perform private.audit_write(new.school_id, 'role.assigned', 'role_assignment', new.id,
          pg_catalog.jsonb_build_object('role', new.role::text));
  if auth.uid() is not null and new.role in ('head_teacher','deputy_head','chief_academic','assistant_academic','senior_discipline','assistant_discipline') then
    v_to := array(select distinct h from pg_catalog.unnest(
                    private.role_holders(new.school_id, 'head_teacher') || private.role_holders(new.school_id, 'deputy_head')
                    || private.role_holders(new.school_id, 'school_admin')) h
                  where h <> new.membership_id and h <> coalesce(private.my_membership(new.school_id), new.membership_id));
    if pg_catalog.cardinality(v_to) > 0 then
      perform private.notify(new.school_id, v_to, 'role.reviewer_granted', 'role_assignment', new.id);
    end if;
  end if;
  return new;
end $$;

create function private.role_assignments_after_update() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.valid_to is distinct from old.valid_to then
    perform private.audit_write(new.school_id, 'role.revoked', 'role_assignment', new.id,
            pg_catalog.jsonb_build_object('role', new.role::text));
  end if;
  if old.role = 'school_admin' then perform private.assert_school_has_admin(new.school_id); end if;
  return new;
end $$;

create function private.delegations_after_insert() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform private.audit_write(new.school_id, 'delegation.created', 'delegation', new.id);
  return new;
end $$;

create function private.support_grants_validate() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.platform_admins a where a.profile_id = new.grantee_profile_id) then
    raise exception 'grantee_not_platform_staff' using errcode = '23514';
  end if;
  return new;
end $$;

create function private.absentee_followups_validate() returns trigger
language plpgsql security definer set search_path = '' as $$
declare s public.attendance_sessions;
begin
  select * into s from public.attendance_sessions x where x.school_id = new.school_id and x.id = new.session_id;
  if not found or s.approved_revision_no is null then raise exception 'session_not_approved' using errcode = '23514'; end if;
  if not exists (select 1 from public.attendance_marks m
                 where m.school_id = new.school_id and m.session_id = new.session_id and m.revision_no = s.approved_revision_no
                   and m.student_id = new.student_id and m.status <> 'present') then
    raise exception 'student_not_absent' using errcode = '23514';                        -- only for a student marked absent in the approved set
  end if;
  return new;
end $$;

create function private.support_grants_audit() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'INSERT' then
    perform private.audit_write(new.school_id, 'support.granted', 'support_grant', new.id);
  elsif new.revoked_at is not null and old.revoked_at is null then
    perform private.audit_write(new.school_id, 'support.revoked', 'support_grant', new.id);
  end if;
  return new;
end $$;

-- Student state machine (ADR-0018). Returns the next status, or null when the event is illegal from p_from.
-- p_from null means the student has no event yet. Lifecycle: admitted or transferred in, then active until a leaving event.
create function private.student_next_status(p_from public.student_status, p_kind public.student_event_kind)
returns public.student_status
language sql immutable set search_path = '' as $$
  select case
    when p_from is null then case when p_kind in ('admission','transfer_in') then 'active' end
    when p_from = 'active' then case p_kind
      when 'promoted' then 'active' when 'repeated' then 'active' when 'transfer_out' then 'transferred'
      when 'discontinued' then 'withdrawn' when 'graduated' then 'graduated' when 'deceased' then 'deceased' end
    when p_from in ('transferred','withdrawn') then case p_kind when 'readmitted' then 'active' when 'deceased' then 'deceased' end
    when p_from = 'graduated' then case p_kind when 'deceased' then 'deceased' end
  end::public.student_status;
$$;

-- Validates a status event, fills from_status and to_status, moves students.status and ends the open enrolment
-- of a student who leaves (transfer_out, discontinued, graduated, deceased). One trigger, so the history and the state cannot disagree.
-- promoted, repeated and readmitted touch no enrolment, so the roll can lag the state: the school admin enrols a readmitted student in a separate step.
create function private.student_event_before_insert() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_cur public.student_status; v_n integer; v_last date; v_next public.student_status; v_bad integer;
begin
  select st.status into v_cur from public.students st where st.school_id = new.school_id and st.id = new.student_id for update;
  if not found then raise exception 'unknown_student' using errcode = '23503'; end if;
  select pg_catalog.count(*), pg_catalog.max(x.effective_on) into v_n, v_last
  from public.student_status_events x where x.school_id = new.school_id and x.student_id = new.student_id;
  if new.effective_on > private.school_today(new.school_id) then raise exception 'future_event' using errcode = '23514'; end if;
  if v_last is not null and new.effective_on < v_last then raise exception 'event_out_of_order' using errcode = '23514'; end if;
  v_next := private.student_next_status(case when v_n = 0 then null else v_cur end, new.kind);
  if v_next is null then raise exception 'illegal_transition' using errcode = '23514'; end if;
  if new.kind = 'discontinued' and new.reason is null then raise exception 'reason_required' using errcode = '23514'; end if;
  new.from_status := case when v_n = 0 then null else v_cur end;
  new.to_status := v_next;
  if new.kind in ('transfer_out','discontinued','graduated','deceased') then
    select pg_catalog.count(*) into v_bad from public.enrolments e
     where e.school_id = new.school_id and e.student_id = new.student_id
       and (e.valid_to is null or e.valid_to > new.effective_on) and e.valid_from >= new.effective_on;
    if v_bad > 0 then raise exception 'event_before_enrolment_start' using errcode = '23514'; end if;
    update public.enrolments e set valid_to = new.effective_on
     where e.school_id = new.school_id and e.student_id = new.student_id and (e.valid_to is null or e.valid_to > new.effective_on);
  end if;
  update public.students set status = v_next where school_id = new.school_id and id = new.student_id;
  perform private.audit_write(new.school_id, 'student.status_changed', 'student', new.student_id,
          pg_catalog.jsonb_build_object('kind', new.kind::text, 'from', new.from_status::text, 'to', v_next::text));
  return new;
end $$;

-- A new student starts active, and must get a first event (admission or transfer in) before the transaction ends.
create function private.students_before_insert() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.status <> 'active' then raise exception 'new_student_must_be_active' using errcode = '23514'; end if;
  return new;
end $$;

create function private.students_need_first_event() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.student_status_events x where x.school_id = new.school_id and x.student_id = new.id) then
    raise exception 'student_without_first_event' using errcode = '23514';
  end if;
  return null;
end $$;

create function private.dismissal_before_insert() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  new.dismissed_on := private.school_today(new.school_id);
  return new;
end $$;

create function private.schools_after_insert() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.student_measure_settings (school_id) values (new.id);   -- defaults are the column defaults
  return new;
end $$;

create function private.settings_after_update() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_fields jsonb;
begin
  select pg_catalog.jsonb_agg(n.key) into v_fields
  from pg_catalog.jsonb_each(pg_catalog.to_jsonb(new)) n
  join pg_catalog.jsonb_each(pg_catalog.to_jsonb(old)) o on o.key = n.key
  where n.value is distinct from o.value and n.key <> 'updated_at';
  if v_fields is not null then
    perform private.audit_write(new.school_id, 'school.settings_changed', 'school', new.school_id,
            pg_catalog.jsonb_build_object('fields', v_fields));
  end if;
  return new;
end $$;

create trigger terms_validate before insert or update on public.terms
  for each row execute function private.terms_validate();
create trigger attendance_sessions_validate before insert on public.attendance_sessions
  for each row execute function private.sessions_validate();
create trigger attendance_marks_validate before insert or update on public.attendance_marks
  for each row execute function private.marks_validate();
create trigger lesson_records_validate before insert or update on public.lesson_records
  for each row execute function private.lessons_validate();
create trigger memberships_before_update before update on public.memberships
  for each row execute function private.memberships_before_update();
create trigger memberships_after_update after update on public.memberships
  for each row execute function private.memberships_after_update();
create trigger role_assignments_after_insert after insert on public.role_assignments
  for each row execute function private.role_assignments_after_insert();
create trigger role_assignments_after_update after update on public.role_assignments
  for each row execute function private.role_assignments_after_update();
create trigger delegations_after_insert after insert on public.delegations
  for each row execute function private.delegations_after_insert();
create trigger support_grants_validate before insert on public.support_grants
  for each row execute function private.support_grants_validate();
create trigger support_grants_audit after insert or update on public.support_grants
  for each row execute function private.support_grants_audit();
create trigger absentee_followups_validate before insert on public.absentee_followups
  for each row execute function private.absentee_followups_validate();
create trigger school_settings_after_update after update on public.school_settings
  for each row execute function private.settings_after_update();
create trigger student_status_events_before_insert before insert on public.student_status_events
  for each row execute function private.student_event_before_insert();
create trigger students_before_insert before insert on public.students
  for each row execute function private.students_before_insert();
create constraint trigger students_need_first_event after insert on public.students
  deferrable initially deferred for each row execute function private.students_need_first_event();
create trigger student_flag_dismissals_before_insert before insert on public.student_flag_dismissals
  for each row execute function private.dismissal_before_insert();
create trigger schools_after_insert after insert on public.schools
  for each row execute function private.schools_after_insert();
create trigger student_measure_settings_after_update after update on public.student_measure_settings
  for each row execute function private.settings_after_update();
create trigger audit_log_no_update before update or delete on public.audit_log
  for each row execute function private.block_audit_change();

do $$ declare t text; begin
  foreach t in array array['schools','memberships','role_assignments','students','enrolments','attendance_sessions',
    'attendance_marks','attendance_summaries','staff_attendance','lesson_records','documents','document_versions',
    'lesson_followups','followup_events','review_events','exercises','timetable_slots','absentee_followups',
    'student_status_events','guardians','student_guardians','student_flag_dismissals'] loop
    execute format('create trigger %I before delete on public.%I for each row execute function private.block_user_delete()',
                   t || '_no_user_delete', t);
  end loop;
end $$;

-- =============================================================================
-- 16. Workflow functions (the only way to change status). Callable by authenticated.
-- =============================================================================
-- Shape of every function: find the record, check the caller belongs to its school, replay or
-- begin the idempotency receipt, check role and state, change data, write review and audit rows.
-- Errors are short codes (the app maps them to Swahili and English text).

-- 16.1 Attendance ------------------------------------------------------------

-- Open the form for a stream and day. Creates the session and one 'present' mark per student on the roll.
-- Calling it again on a draft or returned session adds students who joined the roll and drops those who left.
create function public.open_attendance(p_request_id uuid, p_stream_id uuid, p_day date) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_school uuid; v_me uuid; v_replay jsonb; s public.attendance_sessions; v_limit integer; v_n integer; v_resp jsonb; v_today date;
begin
  select st.school_id into v_school from public.streams st where st.id = p_stream_id;
  v_me := case when v_school is null then null else private.my_membership(v_school) end;
  if v_me is null or not private.is_class_teacher_of(v_school, p_stream_id) then          -- BR-007
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  v_replay := private.idem_begin(v_school, p_request_id, 'open_attendance', p_stream_id::text || p_day::text);
  if v_replay is not null then return v_replay; end if;

  v_today := private.school_today(v_school);
  if p_day > v_today then raise exception 'future_day' using errcode = '23514'; end if;
  if not private.is_school_day(v_school, p_day) then raise exception 'not_a_school_day' using errcode = '23514'; end if;
  select ss.backdate_days into v_limit from public.school_settings ss where ss.school_id = v_school;
  if private.school_days_after(v_school, p_day, v_today) > v_limit then
    raise exception 'backdate_limit' using errcode = '23514';          -- older days need deputy_head approval (not modelled yet)
  end if;

  insert into public.attendance_sessions (school_id, stream_id, day, entered_by_membership_id)
  values (v_school, p_stream_id, p_day, v_me)
  on conflict (school_id, stream_id, day) do nothing;
  select * into s from public.attendance_sessions x
   where x.school_id = v_school and x.stream_id = p_stream_id and x.day = p_day for update;
  if s.status not in ('draft','returned') then raise exception 'invalid_state' using errcode = '55000'; end if;

  delete from public.attendance_marks m
   where m.school_id = v_school and m.session_id = s.id and m.revision_no = s.revision_no
     and m.student_id not in (select private.roll_on(v_school, p_stream_id, p_day));
  insert into public.attendance_marks (school_id, session_id, revision_no, student_id)
  select v_school, s.id, s.revision_no, r from private.roll_on(v_school, p_stream_id, p_day) r
  on conflict do nothing;
  select pg_catalog.count(*) into v_n from public.attendance_marks m
   where m.school_id = v_school and m.session_id = s.id and m.revision_no = s.revision_no;
  if v_n = 0 then raise exception 'empty_roll' using errcode = '23514'; end if;

  v_resp := pg_catalog.jsonb_build_object('session_id', s.id, 'status', s.status, 'revision_no', s.revision_no, 'marks', v_n);
  return private.idem_end(v_school, p_request_id, v_resp);
end $$;

create function private.write_attendance_summary(p_school uuid, p_session uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare s public.attendance_sessions;
begin
  select * into s from public.attendance_sessions x where x.school_id = p_school and x.id = p_session;
  delete from public.attendance_summaries a where a.school_id = p_school and a.session_id = p_session;
  insert into public.attendance_summaries (school_id, session_id, sex, stream_id, day, revision_no,
                                           enrolled, present, truant, permitted, sick)
  select p_school, p_session, st.sex, s.stream_id, s.day, s.approved_revision_no,
         pg_catalog.count(*),
         pg_catalog.count(*) filter (where m.status = 'present'),
         pg_catalog.count(*) filter (where m.status = 'truant'),
         pg_catalog.count(*) filter (where m.status = 'permitted'),
         pg_catalog.count(*) filter (where m.status = 'sick')
  from public.attendance_marks m
  join public.students st on st.school_id = m.school_id and st.id = m.student_id
  where m.school_id = p_school and m.session_id = p_session and m.revision_no = s.approved_revision_no
  group by st.sex;
end $$;

create function public.submit_attendance(p_request_id uuid, p_session_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare s public.attendance_sessions; v_me uuid; v_replay jsonb; v_resp jsonb; v_roll integer; v_marks integer;
begin
  select * into s from public.attendance_sessions x where x.id = p_session_id for update;
  v_me := case when s.id is null then null else private.my_membership(s.school_id) end;
  if v_me is null or not private.is_class_teacher_of(s.school_id, s.stream_id) then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  v_replay := private.idem_begin(s.school_id, p_request_id, 'submit_attendance', p_session_id::text);
  if v_replay is not null then return v_replay; end if;
  if s.status not in ('draft','returned') then raise exception 'invalid_state' using errcode = '55000'; end if;

  -- Completeness (ADR-0010 item 4): the marks are exactly the roll of that day.
  select pg_catalog.count(*) into v_roll from private.roll_on(s.school_id, s.stream_id, s.day);
  select pg_catalog.count(*) into v_marks from public.attendance_marks m
   where m.school_id = s.school_id and m.session_id = s.id and m.revision_no = s.revision_no
     and m.student_id in (select private.roll_on(s.school_id, s.stream_id, s.day));
  if v_roll = 0 or v_marks <> v_roll or exists (
       select 1 from public.attendance_marks m where m.school_id = s.school_id and m.session_id = s.id
         and m.revision_no = s.revision_no and m.student_id not in (select private.roll_on(s.school_id, s.stream_id, s.day))) then
    raise exception 'marks_do_not_match_roll' using errcode = '23514';
  end if;

  update public.attendance_sessions set status = 'submitted', submission_no = submission_no + 1,
         submitted_at = pg_catalog.now(), submitted_by_membership_id = v_me
   where id = s.id returning * into s;
  perform private.audit_write(s.school_id, 'attendance.submitted', 'attendance', s.id,
          pg_catalog.jsonb_build_object('count', v_roll), p_request_id);
  perform private.notify_reviewers(s.school_id, 'attendance', s.id, array[s.entered_by_membership_id, s.submitted_by_membership_id], s.submitted_at);
  v_resp := pg_catalog.jsonb_build_object('session_id', s.id, 'status', s.status, 'submission_no', s.submission_no);
  return private.idem_end(s.school_id, p_request_id, v_resp);
end $$;

-- Approve or return. There is no parameter for marks or counts: a reviewer cannot change figures (BR-005).
create function public.review_attendance(p_request_id uuid, p_session_id uuid, p_decision public.review_decision,
                                         p_reason text, p_expected_submission integer) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare s public.attendance_sessions; v_replay jsonb; v_resp jsonb; g record; v_rev boolean; v_excl uuid[]; v_event text;
begin
  select * into s from public.attendance_sessions x where x.id = p_session_id for update;
  if s.id is null or private.my_membership(s.school_id) is null then raise exception 'not_allowed' using errcode = '42501'; end if;
  v_replay := private.idem_begin(s.school_id, p_request_id, 'review_attendance',
                                 p_session_id::text || p_decision::text || coalesce(p_reason, '') || p_expected_submission::text);
  if v_replay is not null then return v_replay; end if;
  if s.status not in ('submitted','revising') or s.submission_no <> p_expected_submission then
    raise exception 'already_reviewed' using errcode = '55000';                          -- BR-029
  end if;
  v_rev := s.status = 'revising';
  v_excl := array[s.entered_by_membership_id, s.submitted_by_membership_id];
  select * into g from private.review_gate(s.school_id, 'attendance', v_excl, s.submitted_at, p_decision, p_reason);

  if p_decision = 'approve' then
    update public.attendance_sessions set status = 'approved', approved_revision_no = revision_no, approved_at = pg_catalog.now()
     where id = s.id returning * into s;
    perform private.write_attendance_summary(s.school_id, s.id);
    v_event := case when v_rev then 'attendance.revision_approved' else 'attendance.approved' end;
  else
    update public.attendance_sessions set status = (case when v_rev then 'approved' else 'returned' end)::public.review_status
     where id = s.id returning * into s;                                                -- a rejected revision leaves the approved figures in force
    v_event := case when v_rev then 'attendance.revision_rejected' else 'attendance.returned' end;
  end if;
  perform private.finish_review(s.school_id, 'attendance', s.id, p_expected_submission, v_rev, p_decision,
          g.o_membership, s.submitted_by_membership_id, g.o_level, g.o_basis, p_reason, v_event, p_request_id);
  v_resp := pg_catalog.jsonb_build_object('session_id', s.id, 'status', s.status, 'level', g.o_level, 'basis', g.o_basis::text);
  return private.idem_end(s.school_id, p_request_id, v_resp);
end $$;

-- Correction of an approved day: a new marks set that waits for review. Reports keep the approved set meanwhile (BR-009).
create function public.request_attendance_revision(p_request_id uuid, p_session_id uuid, p_reason text, p_marks jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare s public.attendance_sessions; v_me uuid; v_replay jsonb; v_resp jsonb; v_roll integer; v_payload integer; v_distinct integer;
begin
  select * into s from public.attendance_sessions x where x.id = p_session_id for update;
  v_me := case when s.id is null then null else private.my_membership(s.school_id) end;
  if v_me is null or not private.is_class_teacher_of(s.school_id, s.stream_id) then raise exception 'not_allowed' using errcode = '42501'; end if;
  v_replay := private.idem_begin(s.school_id, p_request_id, 'request_attendance_revision',
                                 p_session_id::text || coalesce(p_reason, '') || coalesce(p_marks::text, ''));
  if v_replay is not null then return v_replay; end if;
  if s.status <> 'approved' then raise exception 'invalid_state' using errcode = '55000'; end if;
  if char_length(btrim(coalesce(p_reason, ''))) < 10 then raise exception 'reason_required' using errcode = '22023'; end if;
  if pg_catalog.jsonb_typeof(p_marks) is distinct from 'array' then raise exception 'marks_required' using errcode = '22023'; end if;

  select pg_catalog.count(*), pg_catalog.count(distinct e ->> 'student_id') into v_payload, v_distinct
    from pg_catalog.jsonb_array_elements(p_marks) e;
  select pg_catalog.count(*) into v_roll from private.roll_on(s.school_id, s.stream_id, s.day);
  if v_payload <> v_distinct or v_payload <> v_roll or exists (
       select 1 from pg_catalog.jsonb_array_elements(p_marks) e
       where (e ->> 'student_id')::uuid not in (select private.roll_on(s.school_id, s.stream_id, s.day))) then
    raise exception 'marks_do_not_match_roll' using errcode = '23514';
  end if;

  update public.attendance_sessions set status = 'revising', revision_no = revision_no + 1, revision_reason = btrim(p_reason),
         submission_no = submission_no + 1, submitted_at = pg_catalog.now(), submitted_by_membership_id = v_me
   where id = s.id returning * into s;
  insert into public.attendance_marks (school_id, session_id, revision_no, student_id, status)
  select s.school_id, s.id, s.revision_no, (e ->> 'student_id')::uuid, (e ->> 'status')::public.attendance_status
  from pg_catalog.jsonb_array_elements(p_marks) e;
  perform private.audit_write(s.school_id, 'attendance.revision_requested', 'attendance', s.id,
          pg_catalog.jsonb_build_object('revision', s.revision_no), p_request_id);
  perform private.notify_reviewers(s.school_id, 'attendance', s.id, array[s.entered_by_membership_id, v_me], s.submitted_at);
  v_resp := pg_catalog.jsonb_build_object('session_id', s.id, 'status', s.status, 'revision_no', s.revision_no, 'submission_no', s.submission_no);
  return private.idem_end(s.school_id, p_request_id, v_resp);
end $$;

create function public.withdraw_attendance_revision(p_request_id uuid, p_session_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare s public.attendance_sessions; v_replay jsonb; v_resp jsonb;
begin
  select * into s from public.attendance_sessions x where x.id = p_session_id for update;
  if s.id is null or private.my_membership(s.school_id) is null or not private.is_class_teacher_of(s.school_id, s.stream_id) then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  v_replay := private.idem_begin(s.school_id, p_request_id, 'withdraw_attendance_revision', p_session_id::text);
  if v_replay is not null then return v_replay; end if;
  if s.status <> 'revising' then raise exception 'invalid_state' using errcode = '55000'; end if;
  update public.attendance_sessions set status = 'approved' where id = s.id returning * into s;
  perform private.audit_write(s.school_id, 'attendance.revision_withdrawn', 'attendance', s.id, null, p_request_id);
  v_resp := pg_catalog.jsonb_build_object('session_id', s.id, 'status', s.status);
  return private.idem_end(s.school_id, p_request_id, v_resp);
end $$;

-- 16.2 Lesson records ------------------------------------------------------------

create function public.submit_lesson_record(p_request_id uuid, p_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare l public.lesson_records; v_me uuid; v_replay jsonb; v_resp jsonb;
begin
  select * into l from public.lesson_records x where x.id = p_id for update;
  v_me := case when l.id is null then null else private.my_membership(l.school_id) end;
  if v_me is null or l.entered_by_membership_id <> v_me then raise exception 'not_allowed' using errcode = '42501'; end if;
  v_replay := private.idem_begin(l.school_id, p_request_id, 'submit_lesson_record', p_id::text);
  if v_replay is not null then return v_replay; end if;
  if l.status not in ('draft','returned') then raise exception 'invalid_state' using errcode = '55000'; end if;
  if l.outcome is null then raise exception 'outcome_required' using errcode = '23514'; end if;
  if l.outcome = 'taught' and l.topic_id is null then raise exception 'topic_required' using errcode = '23514'; end if;
  if l.outcome = 'not_taught' and char_length(btrim(coalesce(l.note, ''))) = 0 then raise exception 'note_required' using errcode = '23514'; end if;
  update public.lesson_records set status = 'submitted', submission_no = submission_no + 1, submitted_at = pg_catalog.now()
   where id = l.id returning * into l;
  perform private.audit_write(l.school_id, 'lesson.submitted', 'lesson', l.id, null, p_request_id);
  perform private.notify_reviewers(l.school_id, 'lesson', l.id, array[l.entered_by_membership_id, l.teacher_membership_id], l.submitted_at);
  v_resp := pg_catalog.jsonb_build_object('id', l.id, 'status', l.status, 'submission_no', l.submission_no);
  return private.idem_end(l.school_id, p_request_id, v_resp);
end $$;

-- The missed-lesson case is opened by the system when a not_taught record is approved (FR-FUP-001).
create function private.open_followup(p_school uuid, p_lesson uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare f uuid;
begin
  insert into public.lesson_followups (school_id, lesson_record_id) values (p_school, p_lesson)
  on conflict (school_id, lesson_record_id) do nothing returning id into f;
  if f is not null then
    insert into public.followup_events (school_id, followup_id, kind, from_state, to_state)
    values (p_school, f, 'created', null, 'recorded');
    perform private.audit_write(p_school, 'followup.created', 'followup', f);
    perform private.notify(p_school, private.role_holders(p_school, 'assistant_academic') || private.role_holders(p_school, 'chief_academic'),
            'followup.created', 'followup', f);
  end if;
end $$;

create function public.review_lesson_record(p_request_id uuid, p_id uuid, p_decision public.review_decision,
                                            p_reason text, p_expected_submission integer) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare l public.lesson_records; v_replay jsonb; v_resp jsonb; g record; v_rev boolean; v_event text; c jsonb;
begin
  select * into l from public.lesson_records x where x.id = p_id for update;
  if l.id is null or private.my_membership(l.school_id) is null then raise exception 'not_allowed' using errcode = '42501'; end if;
  v_replay := private.idem_begin(l.school_id, p_request_id, 'review_lesson_record',
                                 p_id::text || p_decision::text || coalesce(p_reason, '') || p_expected_submission::text);
  if v_replay is not null then return v_replay; end if;
  if l.status not in ('submitted','revising') or l.submission_no <> p_expected_submission then
    raise exception 'already_reviewed' using errcode = '55000';
  end if;
  v_rev := l.status = 'revising';
  select * into g from private.review_gate(l.school_id, 'lesson', array[l.entered_by_membership_id, l.teacher_membership_id],
                                           l.submitted_at, p_decision, p_reason);
  if p_decision = 'approve' then
    if v_rev then
      c := l.pending_revision;
      if coalesce(c ->> 'outcome', l.outcome::text) = 'taught' and exists (
           select 1 from public.lesson_followups f where f.school_id = l.school_id and f.lesson_record_id = l.id) then
        raise exception 'outcome_change_blocked' using errcode = '55000';               -- a case exists, it cannot be undone silently
      end if;
      update public.lesson_records set
             outcome       = coalesce((c ->> 'outcome')::public.lesson_outcome, outcome),
             topic_id      = case when c ? 'topic_id' then (c ->> 'topic_id')::uuid else topic_id end,
             subtopic_id   = case when c ? 'subtopic_id' then (c ->> 'subtopic_id')::uuid else subtopic_id end,
             missed_reason = case when c ? 'missed_reason' then (c ->> 'missed_reason')::public.missed_reason else missed_reason end,
             note          = case when c ? 'note' then c ->> 'note' else note end,
             document_id   = case when c ? 'document_id' then (c ->> 'document_id')::uuid else document_id end,
             pending_revision = null, status = 'approved', approved_at = pg_catalog.now()
       where id = l.id returning * into l;
    else
      update public.lesson_records set status = 'approved', approved_at = pg_catalog.now() where id = l.id returning * into l;
    end if;
    if l.outcome = 'not_taught' then perform private.open_followup(l.school_id, l.id); end if;
    v_event := case when v_rev then 'lesson.revision_approved' else 'lesson.approved' end;
  else
    update public.lesson_records set status = (case when v_rev then 'approved' else 'returned' end)::public.review_status,
           pending_revision = null
     where id = l.id returning * into l;
    v_event := case when v_rev then 'lesson.revision_rejected' else 'lesson.returned' end;
  end if;
  perform private.finish_review(l.school_id, 'lesson', l.id, p_expected_submission, v_rev, p_decision,
          g.o_membership, l.entered_by_membership_id, g.o_level, g.o_basis, p_reason, v_event, p_request_id);
  v_resp := pg_catalog.jsonb_build_object('id', l.id, 'status', l.status, 'level', g.o_level, 'basis', g.o_basis::text);
  return private.idem_end(l.school_id, p_request_id, v_resp);
end $$;

create function public.request_lesson_revision(p_request_id uuid, p_id uuid, p_reason text, p_content jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare l public.lesson_records; v_me uuid; v_replay jsonb; v_resp jsonb;
begin
  select * into l from public.lesson_records x where x.id = p_id for update;
  v_me := case when l.id is null then null else private.my_membership(l.school_id) end;
  if v_me is null or v_me not in (l.entered_by_membership_id, l.teacher_membership_id) then raise exception 'not_allowed' using errcode = '42501'; end if;
  v_replay := private.idem_begin(l.school_id, p_request_id, 'request_lesson_revision', p_id::text || coalesce(p_reason, '') || coalesce(p_content::text, ''));
  if v_replay is not null then return v_replay; end if;
  if l.status <> 'approved' then raise exception 'invalid_state' using errcode = '55000'; end if;
  if char_length(btrim(coalesce(p_reason, ''))) < 10 then raise exception 'reason_required' using errcode = '22023'; end if;
  if pg_catalog.jsonb_typeof(p_content) is distinct from 'object' or exists (
       select 1 from pg_catalog.jsonb_object_keys(p_content) k
       where k <> all (array['outcome','topic_id','subtopic_id','missed_reason','note','document_id'])) then
    raise exception 'invalid_revision_content' using errcode = '22023';
  end if;
  update public.lesson_records set status = 'revising', pending_revision = p_content, revision_reason = btrim(p_reason),
         submission_no = submission_no + 1, submitted_at = pg_catalog.now()
   where id = l.id returning * into l;
  perform private.audit_write(l.school_id, 'lesson.revision_requested', 'lesson', l.id, null, p_request_id);
  perform private.notify_reviewers(l.school_id, 'lesson', l.id, array[l.entered_by_membership_id, l.teacher_membership_id], l.submitted_at);
  v_resp := pg_catalog.jsonb_build_object('id', l.id, 'status', l.status, 'submission_no', l.submission_no);
  return private.idem_end(l.school_id, p_request_id, v_resp);
end $$;

create function public.withdraw_lesson_revision(p_request_id uuid, p_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare l public.lesson_records; v_me uuid; v_replay jsonb; v_resp jsonb;
begin
  select * into l from public.lesson_records x where x.id = p_id for update;
  v_me := case when l.id is null then null else private.my_membership(l.school_id) end;
  if v_me is null or v_me not in (l.entered_by_membership_id, l.teacher_membership_id) then raise exception 'not_allowed' using errcode = '42501'; end if;
  v_replay := private.idem_begin(l.school_id, p_request_id, 'withdraw_lesson_revision', p_id::text);
  if v_replay is not null then return v_replay; end if;
  if l.status <> 'revising' then raise exception 'invalid_state' using errcode = '55000'; end if;
  update public.lesson_records set status = 'approved', pending_revision = null where id = l.id returning * into l;
  perform private.audit_write(l.school_id, 'lesson.revision_withdrawn', 'lesson', l.id, null, p_request_id);
  v_resp := pg_catalog.jsonb_build_object('id', l.id, 'status', l.status);
  return private.idem_end(l.school_id, p_request_id, v_resp);
end $$;

-- 16.3 Documents ------------------------------------------------------------

-- Creates the next version row with a database-generated storage path. The client never chooses a path.
create function public.create_document_version(p_request_id uuid, p_document_id uuid, p_ext text, p_paper_only boolean default false) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare d public.documents; v_me uuid; v_replay jsonb; v_resp jsonb; v_no integer; v_mime text; v_path text; v_id uuid; v_status public.review_status;
begin
  select * into d from public.documents x where x.id = p_document_id for update;
  v_me := case when d.id is null then null else private.my_membership(d.school_id) end;
  if v_me is null or d.removed_at is not null or not private.mode_allows_entry(d.school_id, d.owner_membership_id) then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  v_replay := private.idem_begin(d.school_id, p_request_id, 'create_document_version', p_document_id::text || p_ext || p_paper_only::text);
  if v_replay is not null then return v_replay; end if;
  v_mime := case lower(p_ext) when 'pdf' then 'application/pdf' when 'doc' then 'application/msword'
              when 'docx' then 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
              when 'jpg' then 'image/jpeg' when 'jpeg' then 'image/jpeg' when 'png' then 'image/png' end;
  if v_mime is null and not p_paper_only then raise exception 'file_type_not_allowed' using errcode = '22023'; end if;   -- no macro files (FR-DOC-007)
  if p_paper_only and not private.has_role(d.school_id, 'chief_academic') then raise exception 'not_allowed' using errcode = '42501'; end if;  -- FR-DOC-003
  if exists (select 1 from public.document_versions v where v.school_id = d.school_id and v.document_id = d.id
             and v.status in ('draft','submitted','returned')) then
    raise exception 'version_in_progress' using errcode = '55000';
  end if;
  select coalesce(max(v.version_no), 0) + 1 into v_no from public.document_versions v where v.school_id = d.school_id and v.document_id = d.id;
  v_id := gen_random_uuid();
  v_path := case when p_paper_only then null
            else d.school_id::text || '/' || d.owner_membership_id::text || '/' || d.id::text || '/' || v_no::text || '.' || lower(p_ext) end;
  if p_paper_only then
    update public.document_versions set status = 'superseded' where school_id = d.school_id and document_id = d.id and status = 'approved';
    v_status := 'approved';
  else v_status := 'draft'; end if;
  insert into public.document_versions (id, school_id, document_id, version_no, status, paper_only, storage_path, mime_type,
                                        entered_by_membership_id, submitted_at, approved_at, submission_no)
  values (v_id, d.school_id, d.id, v_no, v_status, p_paper_only, v_path, case when p_paper_only then null else v_mime end,
          v_me, case when p_paper_only then pg_catalog.now() end, case when p_paper_only then pg_catalog.now() end,
          case when p_paper_only then 1 else 0 end);
  if p_paper_only then
    -- An attestation by the reviewing role itself, not a review of content. Audited under its own event.
    perform private.audit_write(d.school_id, 'document.paper_only_marked', 'document', v_id, null, p_request_id);
  end if;
  v_resp := pg_catalog.jsonb_build_object('version_id', v_id, 'version_no', v_no, 'storage_path', v_path, 'status', v_status::text);
  return private.idem_end(d.school_id, p_request_id, v_resp);
end $$;

create function public.attach_document_file(p_request_id uuid, p_version_id uuid, p_size_bytes bigint, p_sha256 text, p_file_label text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v public.document_versions; v_me uuid; v_replay jsonb; v_resp jsonb;
begin
  select * into v from public.document_versions x where x.id = p_version_id for update;
  v_me := case when v.id is null then null else private.my_membership(v.school_id) end;
  if v_me is null or v.entered_by_membership_id <> v_me then raise exception 'not_allowed' using errcode = '42501'; end if;
  v_replay := private.idem_begin(v.school_id, p_request_id, 'attach_document_file', p_version_id::text || p_size_bytes::text || p_sha256);
  if v_replay is not null then return v_replay; end if;
  if v.status not in ('draft','returned') or v.paper_only then raise exception 'invalid_state' using errcode = '55000'; end if;
  if not exists (select 1 from storage.objects o where o.bucket_id = 'teaching' and o.name = v.storage_path) then
    raise exception 'object_missing' using errcode = '55000';                           -- the file must exist in the bucket first
  end if;
  update public.document_versions set size_bytes = p_size_bytes, sha256 = p_sha256, attached_at = pg_catalog.now(),
         file_label = left(regexp_replace(coalesce(p_file_label, ''), '[\\/[:cntrl:]]', '', 'g'), 100)
   where id = v.id returning * into v;
  v_resp := pg_catalog.jsonb_build_object('version_id', v.id, 'attached', true);
  return private.idem_end(v.school_id, p_request_id, v_resp);
end $$;

create function public.submit_document_version(p_request_id uuid, p_version_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v public.document_versions; d public.documents; v_me uuid; v_replay jsonb; v_resp jsonb;
begin
  select * into v from public.document_versions x where x.id = p_version_id for update;
  v_me := case when v.id is null then null else private.my_membership(v.school_id) end;
  if v_me is null or v.entered_by_membership_id <> v_me then raise exception 'not_allowed' using errcode = '42501'; end if;
  v_replay := private.idem_begin(v.school_id, p_request_id, 'submit_document_version', p_version_id::text);
  if v_replay is not null then return v_replay; end if;
  if v.status not in ('draft','returned') or v.paper_only then raise exception 'invalid_state' using errcode = '55000'; end if;
  if v.attached_at is null then raise exception 'file_required' using errcode = '23514'; end if;   -- FR-DOC-003
  select * into d from public.documents x where x.school_id = v.school_id and x.id = v.document_id;
  update public.document_versions set status = 'submitted', submission_no = submission_no + 1, submitted_at = pg_catalog.now()
   where id = v.id returning * into v;
  perform private.audit_write(v.school_id, 'document.submitted', 'document', v.id, null, p_request_id);
  perform private.notify_reviewers(v.school_id, 'document', v.id, array[v.entered_by_membership_id, d.owner_membership_id], v.submitted_at);
  v_resp := pg_catalog.jsonb_build_object('version_id', v.id, 'status', v.status, 'submission_no', v.submission_no);
  return private.idem_end(v.school_id, p_request_id, v_resp);
end $$;

create function public.review_document_version(p_request_id uuid, p_version_id uuid, p_decision public.review_decision,
                                               p_reason text, p_expected_submission integer) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v public.document_versions; d public.documents; v_replay jsonb; v_resp jsonb; g record; v_event text;
begin
  select * into v from public.document_versions x where x.id = p_version_id for update;
  if v.id is null or private.my_membership(v.school_id) is null then raise exception 'not_allowed' using errcode = '42501'; end if;
  v_replay := private.idem_begin(v.school_id, p_request_id, 'review_document_version',
                                 p_version_id::text || p_decision::text || coalesce(p_reason, '') || p_expected_submission::text);
  if v_replay is not null then return v_replay; end if;
  if v.status <> 'submitted' or v.submission_no <> p_expected_submission then raise exception 'already_reviewed' using errcode = '55000'; end if;
  select * into d from public.documents x where x.school_id = v.school_id and x.id = v.document_id;
  select * into g from private.review_gate(v.school_id, 'document', array[v.entered_by_membership_id, d.owner_membership_id],
                                           v.submitted_at, p_decision, p_reason);
  if p_decision = 'approve' then
    update public.document_versions set status = 'superseded' where school_id = v.school_id and document_id = v.document_id and status = 'approved';
    update public.document_versions set status = 'approved', approved_at = pg_catalog.now() where id = v.id returning * into v;
    v_event := 'document.approved';
  else
    update public.document_versions set status = 'returned' where id = v.id returning * into v;
    v_event := 'document.returned';
  end if;
  perform private.finish_review(v.school_id, 'document', v.id, p_expected_submission, false, p_decision,
          g.o_membership, v.entered_by_membership_id, g.o_level, g.o_basis, p_reason, v_event, p_request_id);
  v_resp := pg_catalog.jsonb_build_object('version_id', v.id, 'status', v.status, 'level', g.o_level, 'basis', g.o_basis::text);
  return private.idem_end(v.school_id, p_request_id, v_resp);
end $$;

-- 16.4 Staff attendance ------------------------------------------------------------

-- Submit every draft or returned row this caller entered for the day.
create function public.submit_staff_attendance(p_request_id uuid, p_school_id uuid, p_day date) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_me uuid; v_replay jsonb; v_resp jsonb; v_n integer;
begin
  v_me := private.my_membership(p_school_id);   -- p_school_id only selects which of the caller's schools is meant
  if v_me is null or not private.has_any_role(p_school_id, 'senior_discipline','assistant_discipline','deputy_head') then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  v_replay := private.idem_begin(p_school_id, p_request_id, 'submit_staff_attendance', p_day::text);
  if v_replay is not null then return v_replay; end if;
  update public.staff_attendance set status = 'submitted', submission_no = submission_no + 1, submitted_at = pg_catalog.now()
   where school_id = p_school_id and day = p_day and entered_by_membership_id = v_me and status in ('draft','returned');
  get diagnostics v_n = row_count;
  if v_n = 0 then raise exception 'nothing_to_submit' using errcode = '55000'; end if;
  perform private.audit_write(p_school_id, 'staff_attendance.submitted', 'staff_attendance', null,
          pg_catalog.jsonb_build_object('count', v_n), p_request_id);
  v_resp := pg_catalog.jsonb_build_object('submitted', v_n);
  return private.idem_end(p_school_id, p_request_id, v_resp);
end $$;

-- Counts by presence for approved rows only. school_admin, chief and assistant academic read numbers, not names
-- or absence reasons (matrix: "R (counts)"). Roles that may read the rows use the table.
create function public.staff_attendance_counts(p_school_id uuid, p_from date, p_to date)
returns table (day date, present bigint, late bigint, absent bigint)
language plpgsql stable security definer set search_path = '' as $$
begin
  if private.my_membership(p_school_id) is null
     or not private.has_any_role(p_school_id, 'school_admin','head_teacher','deputy_head') then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  return query
    select a.day, pg_catalog.count(*) filter (where a.presence = 'present'), pg_catalog.count(*) filter (where a.presence = 'late'),
           pg_catalog.count(*) filter (where a.presence = 'absent')
    from public.staff_attendance a
    where a.school_id = p_school_id and a.status = 'approved' and a.day between p_from and p_to
    group by a.day order by a.day;
end $$;

create function public.review_staff_attendance(p_request_id uuid, p_id uuid, p_decision public.review_decision,
                                               p_reason text, p_expected_submission integer) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare a public.staff_attendance; v_replay jsonb; v_resp jsonb; g record; v_event text;
begin
  select * into a from public.staff_attendance x where x.id = p_id for update;
  if a.id is null or private.my_membership(a.school_id) is null then raise exception 'not_allowed' using errcode = '42501'; end if;
  v_replay := private.idem_begin(a.school_id, p_request_id, 'review_staff_attendance',
                                 p_id::text || p_decision::text || coalesce(p_reason, '') || p_expected_submission::text);
  if v_replay is not null then return v_replay; end if;
  if a.status <> 'submitted' or a.submission_no <> p_expected_submission then raise exception 'already_reviewed' using errcode = '55000'; end if;
  -- the staff member concerned and the person who entered the row are both excluded
  select * into g from private.review_gate(a.school_id, 'staff_attendance', array[a.entered_by_membership_id, a.membership_id],
                                           a.submitted_at, p_decision, p_reason);
  if p_decision = 'approve' then
    update public.staff_attendance set status = 'approved', approved_at = pg_catalog.now() where id = a.id returning * into a;
    v_event := 'staff_attendance.approved';
  else
    update public.staff_attendance set status = 'returned' where id = a.id returning * into a;
    v_event := 'staff_attendance.returned';
  end if;
  perform private.finish_review(a.school_id, 'staff_attendance', a.id, p_expected_submission, false, p_decision,
          g.o_membership, a.entered_by_membership_id, g.o_level, g.o_basis, p_reason, v_event, p_request_id);
  v_resp := pg_catalog.jsonb_build_object('id', a.id, 'status', a.status, 'level', g.o_level, 'basis', g.o_basis::text);
  return private.idem_end(a.school_id, p_request_id, v_resp);
end $$;

-- 16.5 Missed-lesson follow-up ------------------------------------------------------------
-- One function for the transitions of state-machines.md section 4. Overdue is derived and has no action.
create function public.followup_act(p_request_id uuid, p_followup_id uuid, p_action text,
                                    p_at timestamptz default null, p_note text default null,
                                    p_makeup_lesson_record_id uuid default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare f public.lesson_followups; l public.lesson_records; m public.lesson_records; v_me uuid; v_replay jsonb; v_resp jsonb;
        v_from public.followup_state; v_kind text; v_limit integer; v_teacher_ok boolean; v_event text; v_role public.app_role;
        v_chief_avail boolean;
begin
  select * into f from public.lesson_followups x where x.id = p_followup_id for update;
  v_me := case when f.id is null then null else private.my_membership(f.school_id) end;
  if v_me is null then raise exception 'not_allowed' using errcode = '42501'; end if;
  select * into l from public.lesson_records x where x.school_id = f.school_id and x.id = f.lesson_record_id;
  v_replay := private.idem_begin(f.school_id, p_request_id, 'followup_act',
              p_followup_id::text || p_action || coalesce(p_at::text, '') || coalesce(p_note, '') || coalesce(p_makeup_lesson_record_id::text, ''));
  if v_replay is not null then return v_replay; end if;
  v_from := f.state;

  if p_action = 'explanation' then                                                       -- FR-FUP-002
    if not private.has_any_role(f.school_id, 'assistant_academic','deputy_head','head_teacher') then raise exception 'not_allowed' using errcode = '42501'; end if;
    if f.state <> 'recorded' then raise exception 'invalid_state' using errcode = '55000'; end if;
    if p_note is null or p_note not in ('verbal','letter') then raise exception 'explanation_kind_required' using errcode = '22023'; end if;
    update public.lesson_followups set state = 'explanation_received', explanation_kind = p_note where id = f.id returning * into f;
    v_event := 'followup.explanation';
    insert into public.followup_events (school_id, followup_id, kind, from_state, to_state, actor_membership_id)
    values (f.school_id, f.id, 'explanation', v_from, f.state, v_me);

  elsif p_action in ('promise','reschedule') then                                        -- FR-FUP-003, FR-FUP-009
    if not private.has_any_role(f.school_id, 'assistant_academic') and not (p_action = 'reschedule' and private.has_role(f.school_id, 'deputy_head')) then
      raise exception 'not_allowed' using errcode = '42501';
    end if;
    if p_at is null or p_at <= pg_catalog.now() then raise exception 'promise_must_be_future' using errcode = '22023'; end if;   -- BR-021
    if p_action = 'promise' and f.state <> 'explanation_received' then raise exception 'invalid_state' using errcode = '55000'; end if;
    if p_action = 'reschedule' then
      if f.state <> 'promised' then raise exception 'invalid_state' using errcode = '55000'; end if;
      select ss.reschedule_limit into v_limit from public.school_settings ss where ss.school_id = f.school_id;
      if f.reschedule_count + 1 > v_limit and not private.has_role(f.school_id, 'deputy_head') then
        raise exception 'deputy_approval_needed' using errcode = '42501';                -- BR-024
      end if;
    end if;
    update public.lesson_followups set state = 'promised', promised_at = p_at,
           reschedule_count = reschedule_count + case when p_action = 'reschedule' then 1 else 0 end
     where id = f.id returning * into f;
    v_event := case when p_action = 'promise' then 'followup.promised' else 'followup.rescheduled' end;
    insert into public.followup_events (school_id, followup_id, kind, from_state, to_state, actor_membership_id, promised_at, note)
    values (f.school_id, f.id, p_action, v_from, f.state, v_me, p_at, left(p_note, 500));

  elsif p_action = 'report_makeup' then                                                  -- FR-FUP-004: only the teacher
    if v_me <> l.teacher_membership_id then raise exception 'not_allowed' using errcode = '42501'; end if;
    if f.state <> 'promised' then raise exception 'invalid_state' using errcode = '55000'; end if;
    select * into m from public.lesson_records x where x.school_id = f.school_id and x.id = p_makeup_lesson_record_id;
    if m.id is null or m.teacher_membership_id <> l.teacher_membership_id or m.outcome is distinct from 'taught'
       or m.id = l.id or m.occurrence_date < l.occurrence_date then
      raise exception 'makeup_record_invalid' using errcode = '22023';                   -- BR-022: a real lesson record
    end if;
    update public.lesson_followups set state = 'makeup_reported', makeup_lesson_record_id = m.id, makeup_reported_at = pg_catalog.now()
     where id = f.id returning * into f;
    v_event := 'followup.makeup_reported';
    insert into public.followup_events (school_id, followup_id, kind, from_state, to_state, actor_membership_id)
    values (f.school_id, f.id, 'makeup_reported', v_from, f.state, v_me);

  elsif p_action in ('confirm','confirm_without_report') then                            -- FR-FUP-005, BR-020
    if not private.has_any_role(f.school_id, 'chief_academic','deputy_head','assistant_academic') then raise exception 'not_allowed' using errcode = '42501'; end if;
    if v_me = l.teacher_membership_id then raise exception 'no_self_review' using errcode = '42501';
    end if;
    -- matrix: the chief confirms. The assistant only confirms a teacher report. The deputy only when no chief is available
    -- (no chief holder other than the teacher concerned, or every one of them has declared unavailability for lessons).
    if not private.has_role(f.school_id, 'chief_academic') and private.has_role(f.school_id, 'deputy_head')
       and not (p_action = 'confirm' and private.has_role(f.school_id, 'assistant_academic')) then
      select exists (select 1 from pg_catalog.unnest(private.role_holders(f.school_id, 'chief_academic')) h
                     where h <> l.teacher_membership_id
                       and not exists (select 1 from public.delegations d
                                       where d.school_id = f.school_id and d.delegator_membership_id = h and 'lesson' = any (d.record_types)
                                         and private.school_today(f.school_id) between d.valid_from and d.valid_to))
        into v_chief_avail;
      if v_chief_avail then raise exception 'chief_available' using errcode = '42501'; end if;
    end if;
    if p_action = 'confirm' then
      if f.state <> 'makeup_reported' then raise exception 'invalid_state' using errcode = '55000'; end if;
      select * into m from public.lesson_records x where x.school_id = f.school_id and x.id = f.makeup_lesson_record_id;
    else
      -- no teacher report: only chief_academic or deputy_head, with a reason, and only if the teacher has no working account
      if not private.has_any_role(f.school_id, 'chief_academic','deputy_head') then raise exception 'not_allowed' using errcode = '42501'; end if;
      if f.state not in ('promised') then raise exception 'invalid_state' using errcode = '55000'; end if;
      if char_length(btrim(coalesce(p_note, ''))) < 10 then raise exception 'reason_required' using errcode = '22023'; end if;
      select coalesce(bool_or(mm.status <> 'active'), false) into v_teacher_ok from public.memberships mm
       where mm.school_id = f.school_id and mm.id = l.teacher_membership_id;
      if not v_teacher_ok then raise exception 'teacher_has_working_account' using errcode = '55000'; end if;
      select * into m from public.lesson_records x where x.school_id = f.school_id and x.id = p_makeup_lesson_record_id;
      if m.id is null or m.outcome is distinct from 'taught' or m.id = l.id then raise exception 'makeup_record_invalid' using errcode = '22023'; end if;
    end if;
    if v_me = m.entered_by_membership_id then raise exception 'no_self_review' using errcode = '42501'; end if;  -- G-NSR: not the keyer of the make-up
    if m.status <> 'approved' then raise exception 'makeup_not_approved' using errcode = '55000'; end if;
    update public.lesson_followups set state = 'compensated', confirmed_by_membership_id = v_me,
           makeup_lesson_record_id = m.id, confirmed_without_teacher_report = (p_action = 'confirm_without_report')
     where id = f.id returning * into f;
    v_event := 'followup.confirmed';
    insert into public.followup_events (school_id, followup_id, kind, from_state, to_state, actor_membership_id, note)
    values (f.school_id, f.id, 'confirmed', v_from, f.state, v_me, left(p_note, 500));

  elsif p_action = 'reject_report' then
    if not private.has_role(f.school_id, 'chief_academic') then raise exception 'not_allowed' using errcode = '42501'; end if;
    if f.state <> 'makeup_reported' then raise exception 'invalid_state' using errcode = '55000'; end if;
    if char_length(btrim(coalesce(p_note, ''))) < 10 then raise exception 'reason_required' using errcode = '22023'; end if;
    update public.lesson_followups set state = 'promised', makeup_lesson_record_id = null, makeup_reported_at = null
     where id = f.id returning * into f;
    v_event := 'followup.report_rejected';
    insert into public.followup_events (school_id, followup_id, kind, from_state, to_state, actor_membership_id, note)
    values (f.school_id, f.id, 'report_rejected', v_from, f.state, v_me, left(p_note, 500));

  elsif p_action = 'waive' then                                                          -- FR-FUP-008, BR-025: two parties
    -- also from promised (which includes overdue) and makeup_reported: a teacher who left never makes up the lesson
    if f.state not in ('recorded','explanation_received','promised','makeup_reported') then raise exception 'invalid_state' using errcode = '55000'; end if;
    if v_me = l.teacher_membership_id then raise exception 'no_self_review' using errcode = '42501'; end if;   -- neither party may be the teacher concerned
    v_role := case when private.has_role(f.school_id, 'chief_academic') then 'chief_academic'::public.app_role
                   when private.has_role(f.school_id, 'deputy_head') then 'deputy_head'::public.app_role end;
    if v_role is null then raise exception 'not_allowed' using errcode = '42501'; end if;
    if f.waiver_reason is null then
      if char_length(btrim(coalesce(p_note, ''))) < 10 then raise exception 'reason_required' using errcode = '22023'; end if;
      update public.lesson_followups set waiver_reason = btrim(p_note), waiver_requested_by_membership_id = v_me, waiver_requested_role = v_role
       where id = f.id returning * into f;
      v_event := 'followup.waiver_requested';
      insert into public.followup_events (school_id, followup_id, kind, from_state, to_state, actor_membership_id)
      values (f.school_id, f.id, 'waiver_requested', v_from, f.state, v_me);
    else
      if v_role = f.waiver_requested_role or v_me = f.waiver_requested_by_membership_id then raise exception 'second_party_needed' using errcode = '42501'; end if;
      update public.lesson_followups set state = 'waived' where id = f.id returning * into f;
      v_event := 'followup.waived';
      insert into public.followup_events (school_id, followup_id, kind, from_state, to_state, actor_membership_id)
      values (f.school_id, f.id, 'waived', v_from, f.state, v_me);
    end if;

  elsif p_action = 'close' then                                                          -- FR-FUP-006, BR-026
    if not private.has_role(f.school_id, 'head_teacher') then raise exception 'not_allowed' using errcode = '42501'; end if;
    if f.state not in ('compensated','waived') then raise exception 'invalid_state' using errcode = '55000'; end if;
    if char_length(btrim(coalesce(p_note, ''))) < 10 then raise exception 'reason_required' using errcode = '22023'; end if;
    update public.lesson_followups set state = 'closed', closed_at = pg_catalog.now(), head_comment = btrim(p_note)
     where id = f.id returning * into f;
    v_event := 'followup.closed';
    insert into public.followup_events (school_id, followup_id, kind, from_state, to_state, actor_membership_id)
    values (f.school_id, f.id, 'closed', v_from, f.state, v_me);
  else
    raise exception 'unknown_action' using errcode = '22023';
  end if;

  perform private.audit_write(f.school_id, v_event, 'followup', f.id, pg_catalog.jsonb_build_object('to', f.state::text), p_request_id);
  v_resp := pg_catalog.jsonb_build_object('id', f.id, 'state', f.state::text);
  return private.idem_end(f.school_id, p_request_id, v_resp);
end $$;

-- 16.6 Accounts and schools ------------------------------------------------------------

-- A support grant made by school_admin does nothing until head_teacher or deputy_head confirms it (FR-SCH-005).
create function public.confirm_support_grant(p_request_id uuid, p_grant_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare g public.support_grants; v_me uuid; v_replay jsonb; v_resp jsonb;
begin
  select * into g from public.support_grants x where x.id = p_grant_id for update;
  v_me := case when g.id is null then null else private.my_membership(g.school_id) end;
  if v_me is null or not private.has_any_role(g.school_id, 'head_teacher','deputy_head') then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  v_replay := private.idem_begin(g.school_id, p_request_id, 'confirm_support_grant', p_grant_id::text);
  if v_replay is not null then return v_replay; end if;
  if v_me = g.granted_by_membership_id then raise exception 'second_party_needed' using errcode = '42501'; end if;
  if g.confirmed_at is not null or g.revoked_at is not null or g.expires_at <= pg_catalog.now() then
    raise exception 'invalid_state' using errcode = '55000';
  end if;
  update public.support_grants set confirmed_by_membership_id = v_me, confirmed_at = pg_catalog.now() where id = g.id;
  perform private.audit_write(g.school_id, 'support.confirmed', 'support_grant', g.id, null, p_request_id);
  v_resp := pg_catalog.jsonb_build_object('id', g.id, 'confirmed', true);
  return private.idem_end(g.school_id, p_request_id, v_resp);
end $$;

-- Called by the app after the identity service accepted the new password (BR-038).
create function public.complete_password_change() returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.profiles set must_change_password = false, temp_expires_at = null where id = auth.uid();
  perform private.audit_write(null, 'account.password_changed', 'profile', auth.uid());
end $$;

-- Platform administrator creates a school, its defaults and its first school_admin (FR-SCH-001).
create function public.create_school(p_name text, p_short_code text, p_admin_profile_id uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_m uuid; i integer;
begin
  if not private.is_platform_admin() then raise exception 'not_allowed' using errcode = '42501'; end if;
  insert into public.schools (name, short_code) values (p_name, p_short_code) returning id into v_id;
  insert into public.school_settings (school_id) values (v_id);
  for i in 1..6 loop
    insert into public.levels (school_id, code, name, ordinal, stage)
    values (v_id, 'F' || i, 'Form ' || (array['I','II','III','IV','V','VI'])[i], i, case when i <= 4 then 'O' else 'A' end::public.level_stage);
  end loop;
  insert into public.memberships (school_id, profile_id, job_title) values (v_id, p_admin_profile_id, 'School administrator') returning id into v_m;
  insert into public.role_assignments (school_id, membership_id, role, scope_kind, valid_from)
  values (v_id, v_m, 'school_admin', 'school', private.school_today(v_id));
  perform private.audit_write(v_id, 'school.created', 'school', v_id);
  return v_id;
end $$;

-- =============================================================================
-- 17. Retention functions (ADR-0011). Called by the scheduled job role only.
-- =============================================================================
-- Deletes per-student marks of approved sessions older than the cutoff, after proving that the
-- stored summaries reproduce the counts. Dry run by default. A school under legal hold is skipped.
create function private.archive_attendance_before(p_school uuid, p_cutoff date, p_dry_run boolean default true)
returns table (sessions_checked integer, sessions_archived integer, marks_deleted integer)
language plpgsql security definer set search_path = '' as $$
declare v_hold boolean; v_checked integer := 0; v_archived integer := 0; v_deleted integer := 0; s record; v_ok boolean; n integer;
begin
  select sc.legal_hold into v_hold from public.schools sc where sc.id = p_school;
  if coalesce(v_hold, true) then sessions_checked := 0; sessions_archived := 0; marks_deleted := 0; return next; return; end if;
  for s in select x.id, x.approved_revision_no from public.attendance_sessions x
           where x.school_id = p_school and x.day < p_cutoff and x.status = 'approved' loop
    v_checked := v_checked + 1;
    select not exists (
      select 1 from (
        select st.sex, pg_catalog.count(*) c, pg_catalog.count(*) filter (where m.status = 'present') p
        from public.attendance_marks m join public.students st on st.school_id = m.school_id and st.id = m.student_id
        where m.school_id = p_school and m.session_id = s.id and m.revision_no = s.approved_revision_no group by st.sex) d
      full join (select x.sex, x.enrolled, x.present from public.attendance_summaries x
                 where x.school_id = p_school and x.session_id = s.id) a on a.sex = d.sex
      where d.c is distinct from a.enrolled or d.p is distinct from a.present) into v_ok;   -- step (b): summaries reproduce the detail
    if v_ok then
      v_archived := v_archived + 1;
      if not p_dry_run then
        delete from public.attendance_marks m where m.school_id = p_school and m.session_id = s.id;
        get diagnostics n = row_count; v_deleted := v_deleted + n;
      end if;
    end if;
  end loop;
  if not p_dry_run then
    perform private.audit_write(p_school, 'retention.attendance_archived', 'school', p_school,
            pg_catalog.jsonb_build_object('count', v_deleted));
  end if;
  sessions_checked := v_checked; sessions_archived := v_archived; marks_deleted := v_deleted; return next;
end $$;

-- Replaces the name by a code and the admission number by a hash (ADR-0011 item 3, data subject requests).
create function private.pseudonymise_student(p_school uuid, p_student uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_guardians uuid[];
begin
  update public.students set first_name = 'Student', middle_name = null, last_name = left(pg_catalog.md5(id::text), 8),
         admission_no = pg_catalog.md5(admission_no || id::text), date_of_birth = null,
         pseudonymised_at = pg_catalog.now()
   where school_id = p_school and id = p_student and pseudonymised_at is null;
  update public.absentee_followups set note = null where school_id = p_school and student_id = p_student;   -- free text may name people
  -- Guardians (ADR-0018): the links go, and a guardian linked to no other student goes too. Events keep kind and dates only.
  select pg_catalog.array_agg(sg.guardian_id) into v_guardians from public.student_guardians sg
   where sg.school_id = p_school and sg.student_id = p_student;
  delete from public.student_guardians where school_id = p_school and student_id = p_student;
  delete from public.guardians g where g.school_id = p_school and g.id = any (coalesce(v_guardians, '{}'::uuid[]))
     and not exists (select 1 from public.student_guardians sg where sg.school_id = g.school_id and sg.guardian_id = g.id);
  update public.student_status_events set reason = null, other_school_name = null where school_id = p_school and student_id = p_student;
  delete from public.student_flag_dismissals where school_id = p_school and student_id = p_student;          -- free reason text
  perform private.audit_write(p_school, 'retention.student_pseudonymised', 'student', p_student);
end $$;

-- =============================================================================
-- 18. Row level security
-- =============================================================================
-- Pattern (authorization-and-tenancy.md section 4):
--   * RLS enabled and FORCED on every table, nothing for anon
--   * a RESTRICTIVE tenant floor per command, so no later permissive policy can cross schools
--   * PERMISSIVE role policies per command, never "for all"
--   * a read-only support-grant policy on school tables
-- Writes to status columns have no policy and no privilege. They go through the functions of section 16.

-- 18.1 Tenant floor, support read, RLS switches: generated for every table that has school_id ------
do $$
declare t text;
begin
  for t in
    select c.relname from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind in ('r','p') and not c.relispartition
      and c.relname <> 'audit_log'                                            -- school_id is nullable there, see 18.3
      and exists (select 1 from pg_attribute a where a.attrelid = c.oid and a.attname = 'school_id' and not a.attisdropped)
  loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
    execute format('create policy tenant_floor_select on public.%I as restrictive for select to authenticated
                    using (school_id in (select private.readable_school_ids()))', t);
    execute format('create policy tenant_floor_insert on public.%I as restrictive for insert to authenticated
                    with check (school_id in (select private.my_school_ids()))', t);
    execute format('create policy tenant_floor_update on public.%I as restrictive for update to authenticated
                    using (school_id in (select private.my_school_ids()))
                    with check (school_id in (select private.my_school_ids()))', t);
    execute format('create policy tenant_floor_delete on public.%I as restrictive for delete to authenticated
                    using (school_id in (select private.my_school_ids()))', t);
    -- A support grant names tables (support_grants.scopes). Only structure tables and approved counts can be named.
    -- The list must equal the check constraint on support_grants.scopes (test T14.14).
    if t = any (array['school_settings','academic_years','terms','levels','streams','subjects','class_subjects',
                      'periods','timetable_slots','holidays','attendance_summaries']) then
      execute format('create policy support_read on public.%I for select to authenticated
                      using (private.has_support_grant(school_id, %L))', t, t);
    end if;
  end loop;
end $$;

-- 18.2 Tables without school_id ------------------------------------------------------------------
do $$ declare t text; begin
  foreach t in array array['schools','profiles','profile_contacts','platform_admins','recovery_codes','device_tokens','review_chains','audit_log'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
  end loop;
end $$;
-- Partitions are reachable by name. Lock them completely, the parent carries the policies.
do $$ declare t text; begin
  for t in select c.relname from pg_class c join pg_namespace n on n.oid = c.relnamespace
           where n.nspname = 'public' and c.relispartition and c.relkind = 'r' loop
    execute format('alter table public.%I enable row level security', t);
    execute format('alter table public.%I force row level security', t);
  end loop;
end $$;

create policy schools_select on public.schools for select to authenticated
  using (id in (select private.readable_school_ids()) or (select private.is_platform_admin()));
create policy schools_update on public.schools for update to authenticated
  using ((select private.is_platform_admin())) with check ((select private.is_platform_admin()));

create policy platform_admins_select on public.platform_admins for select to authenticated using (profile_id = auth.uid());

create policy profiles_select on public.profiles for select to authenticated
  using (id = auth.uid()
         or id in (select m.profile_id from public.memberships m where m.school_id in (select private.my_school_ids())));
create policy profiles_update_self on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- Phone and email: the person and the school_admin of a school they belong to (data inventory, P1).
create policy profile_contacts_select on public.profile_contacts for select to authenticated
  using (profile_id = auth.uid()
         or profile_id in (select m.profile_id from public.memberships m
                           where m.school_id in (select private.my_school_ids()) and private.has_role(m.school_id, 'school_admin')));
create policy profile_contacts_update_self on public.profile_contacts for update to authenticated
  using (profile_id = auth.uid()) with check (profile_id = auth.uid());

create policy device_tokens_select on public.device_tokens for select to authenticated using (profile_id = auth.uid());
create policy device_tokens_insert on public.device_tokens for insert to authenticated with check (profile_id = auth.uid());
create policy device_tokens_update on public.device_tokens for update to authenticated
  using (profile_id = auth.uid()) with check (profile_id = auth.uid());

create policy review_chains_select on public.review_chains for select to authenticated using (true);

-- recovery_codes, client_requests, notification_outbox: RLS on, no policy, no grant. Only definer code touches them.

create policy audit_log_select on public.audit_log for select to authenticated
  using (private.has_any_role(school_id, 'school_admin','head_teacher')
         or (school_id is null and (select private.is_platform_admin())));

-- 18.3 Structure: any member reads, named roles write -----------------------------------------------
do $$
declare r record;
begin
  for r in select * from (values
    ('school_settings',  ''),
    ('academic_years',   '''school_admin'''),
    ('terms',            '''school_admin'''),
    ('holidays',         '''school_admin'''),
    ('levels',           '''school_admin'',''chief_academic'''),
    ('streams',          '''school_admin'',''chief_academic'''),
    ('subjects',         '''school_admin'',''chief_academic'''),
    ('class_subjects',   '''school_admin'',''chief_academic'''),
    ('topics',           '''school_admin'',''chief_academic'''),
    ('subtopics',        '''school_admin'',''chief_academic'''),
    ('periods',          '''school_admin'',''chief_academic'''),
    ('timetable_slots',  '''school_admin'',''chief_academic'''),
    ('duty_roster',      '''school_admin'',''deputy_head'',''senior_discipline'',''assistant_discipline'''),
    ('memberships',      '''school_admin''')
  ) v(t, roles)
  loop
    -- members of the school only: the floor admits support grantees too, and a grantee must get named tables only
    execute format('create policy %I on public.%I for select to authenticated using (school_id in (select private.my_school_ids()))', r.t || '_select', r.t);
    if r.roles <> '' then
      execute format('create policy %I on public.%I for insert to authenticated
                      with check (private.has_any_role(school_id, %s))', r.t || '_insert', r.t, r.roles);
    end if;
    if r.t <> 'school_settings' then
      execute format('create policy %I on public.%I for update to authenticated
                      using (private.has_any_role(school_id, %s))
                      with check (private.has_any_role(school_id, %s))', r.t || '_update', r.t, r.roles, r.roles);
    end if;
  end loop;
end $$;
create policy school_settings_update on public.school_settings for update to authenticated
  using (private.has_role(school_id, 'school_admin')) with check (private.has_role(school_id, 'school_admin'));
-- assistant_academic may edit syllabus topics (matrix: RU on topics)
create policy topics_update_assistant on public.topics for update to authenticated
  using (private.has_role(school_id, 'assistant_academic')) with check (private.has_role(school_id, 'assistant_academic'));
create policy subtopics_update_assistant on public.subtopics for update to authenticated
  using (private.has_role(school_id, 'assistant_academic')) with check (private.has_role(school_id, 'assistant_academic'));

-- 18.4 Roles and delegations ---------------------------------------------------------------------------
create policy role_assignments_select on public.role_assignments for select to authenticated
  using (membership_id = private.my_membership(school_id)
         or private.has_any_role(school_id, 'school_admin','head_teacher','deputy_head'));
-- A school_admin cannot grant a role to their own membership (FR-USR-007). Another school_admin, or the platform
-- staff through create_school, must do it. Reviewer roles granted to anyone raise an alert (trigger).
create policy role_assignments_insert on public.role_assignments for insert to authenticated
  with check (private.has_role(school_id, 'school_admin') and membership_id <> private.my_membership(school_id));
create policy role_assignments_update on public.role_assignments for update to authenticated
  using (private.has_role(school_id, 'school_admin')) with check (private.has_role(school_id, 'school_admin'));

create policy delegations_select on public.delegations for select to authenticated
  using (delegator_membership_id = private.my_membership(school_id) or delegate_membership_id = private.my_membership(school_id)
         or private.has_any_role(school_id, 'school_admin','head_teacher','deputy_head'));
-- a reviewer delegates for themselves, or deputy_head and head_teacher declare someone unavailable (FR-USR-006)
create policy delegations_insert on public.delegations for insert to authenticated
  with check (declared_by_membership_id = private.my_membership(school_id)
              and (delegator_membership_id = declared_by_membership_id
                   or private.has_any_role(school_id, 'deputy_head','head_teacher')));
create policy delegations_update on public.delegations for update to authenticated
  using (declared_by_membership_id = private.my_membership(school_id) or private.has_any_role(school_id, 'deputy_head','head_teacher'))
  with check (declared_by_membership_id = private.my_membership(school_id) or private.has_any_role(school_id, 'deputy_head','head_teacher'));

create policy support_grants_select on public.support_grants for select to authenticated
  using (grantee_profile_id = auth.uid() or private.has_role(school_id, 'school_admin'));
create policy support_grants_insert on public.support_grants for insert to authenticated
  with check (private.has_role(school_id, 'school_admin') and granted_by_membership_id = private.my_membership(school_id)
              and confirmed_at is null and confirmed_by_membership_id is null and revoked_at is null);
create policy support_grants_update on public.support_grants for update to authenticated
  using (private.has_role(school_id, 'school_admin')) with check (private.has_role(school_id, 'school_admin'));

-- 18.5 Students and enrolment ---------------------------------------------------------------------------
create policy students_select on public.students for select to authenticated
  using (private.has_any_role(school_id, 'school_admin','head_teacher','deputy_head','chief_academic','assistant_academic',
                              'senior_discipline','assistant_discipline')
         or private.student_in_my_streams(school_id, id));
create policy students_insert on public.students for insert to authenticated
  with check (private.has_role(school_id, 'school_admin'));
create policy students_update on public.students for update to authenticated
  using (private.has_role(school_id, 'school_admin')) with check (private.has_role(school_id, 'school_admin'));

create policy enrolments_select on public.enrolments for select to authenticated
  using (private.has_any_role(school_id, 'school_admin','head_teacher','deputy_head','chief_academic','assistant_academic',
                              'senior_discipline','assistant_discipline')
         or stream_id in (select private.my_stream_ids(school_id)));
create policy enrolments_insert on public.enrolments for insert to authenticated
  with check (private.has_role(school_id, 'school_admin') or private.is_class_teacher_of(school_id, stream_id));
create policy enrolments_update on public.enrolments for update to authenticated
  using (private.has_role(school_id, 'school_admin') or private.is_class_teacher_of(school_id, stream_id))
  with check (private.has_role(school_id, 'school_admin') or private.is_class_teacher_of(school_id, stream_id));

-- Status history, guardians, dismissals and thresholds (ADR-0018).
-- Status history: the leadership and the class teacher of the student's stream. Not subject teachers, not the
-- discipline masters (they read marks and follow-ups, not the reason a child left). Only school_admin records events.
create policy student_status_events_select on public.student_status_events for select to authenticated
  using (private.has_any_role(school_id, 'school_admin','head_teacher','deputy_head')
         or private.student_in_my_class(school_id, student_id));
create policy student_status_events_insert on public.student_status_events for insert to authenticated
  with check (private.has_role(school_id, 'school_admin') and recorded_by_membership_id = private.my_membership(school_id));

-- Guardian contact: school_admin, head, deputy and the discipline masters (they contact families, FR-ATT-007), and the
-- class teacher of a student currently on the roll of the own stream. Subject teachers, the academic masters and the
-- storekeeper read none. Only school_admin writes.
create policy guardians_select on public.guardians for select to authenticated
  using (private.has_any_role(school_id, 'school_admin','head_teacher','deputy_head','senior_discipline','assistant_discipline')
         or exists (select 1 from public.student_guardians sg
                    where sg.school_id = guardians.school_id and sg.guardian_id = guardians.id
                      and private.student_in_my_class(sg.school_id, sg.student_id)));
create policy guardians_insert on public.guardians for insert to authenticated
  with check (private.has_role(school_id, 'school_admin'));
create policy guardians_update on public.guardians for update to authenticated
  using (private.has_role(school_id, 'school_admin')) with check (private.has_role(school_id, 'school_admin'));

create policy student_guardians_select on public.student_guardians for select to authenticated
  using (private.has_any_role(school_id, 'school_admin','head_teacher','deputy_head','senior_discipline','assistant_discipline')
         or private.student_in_my_class(school_id, student_id));
create policy student_guardians_insert on public.student_guardians for insert to authenticated
  with check (private.has_role(school_id, 'school_admin'));
create policy student_guardians_update on public.student_guardians for update to authenticated
  using (private.has_role(school_id, 'school_admin')) with check (private.has_role(school_id, 'school_admin'));

-- Dismissing an at-risk flag: the roles that read the flag. The reader sees own school dismissals of students they may see.
create policy student_flag_dismissals_select on public.student_flag_dismissals for select to authenticated
  using (private.has_any_role(school_id, 'head_teacher','deputy_head','senior_discipline','assistant_discipline')
         or private.student_in_my_class(school_id, student_id));
create policy student_flag_dismissals_insert on public.student_flag_dismissals for insert to authenticated
  with check ((private.has_any_role(school_id, 'head_teacher','deputy_head','senior_discipline','assistant_discipline')
               or private.student_in_my_class(school_id, student_id))
              and dismissed_by_membership_id = private.my_membership(school_id));

-- Thresholds: every member reads (the views run as the caller and read them), the school_admin changes them.
create policy student_measure_settings_select on public.student_measure_settings for select to authenticated
  using (school_id in (select private.my_school_ids()));
create policy student_measure_settings_update on public.student_measure_settings for update to authenticated
  using (private.has_role(school_id, 'school_admin')) with check (private.has_role(school_id, 'school_admin'));

-- 18.6 Attendance ------------------------------------------------------------------------------------------
-- Session rows carry no figures, so roles that only need to know "not submitted yet" may read them.
create policy attendance_sessions_select on public.attendance_sessions for select to authenticated
  using (private.has_any_role(school_id, 'school_admin','head_teacher','deputy_head','chief_academic','assistant_academic',
                              'senior_discipline','assistant_discipline','duty_teacher')
         or private.is_class_teacher_of(school_id, stream_id));

-- Names and marks: deputy and discipline see every revision, the class teacher sees the own stream,
-- the head sees approved figures, plus the set under review from the moment the head is an eligible reviewer (FR-ATT-009, AT-004, AT-113).
create policy attendance_marks_select on public.attendance_marks for select to authenticated
  using (private.has_any_role(school_id, 'deputy_head','senior_discipline','assistant_discipline')
         or exists (select 1 from public.attendance_sessions s
                    where s.school_id = attendance_marks.school_id and s.id = attendance_marks.session_id
                      and ((s.approved_revision_no = attendance_marks.revision_no and private.has_role(s.school_id, 'head_teacher'))
                           -- the head also reads the set under review once it reaches the head's level (override is informed)
                           or (s.status in ('submitted','revising') and attendance_marks.revision_no = s.revision_no
                               and private.has_role(s.school_id, 'head_teacher')
                               and private.can_review_now(s.school_id, 'attendance',
                                     array[s.entered_by_membership_id, s.submitted_by_membership_id], s.submitted_at))
                           or private.is_class_teacher_of(s.school_id, s.stream_id))));
create policy attendance_marks_update on public.attendance_marks for update to authenticated
  using (exists (select 1 from public.attendance_sessions s
                 where s.school_id = attendance_marks.school_id and s.id = attendance_marks.session_id
                   and s.status in ('draft','returned') and s.revision_no = attendance_marks.revision_no
                   and private.is_class_teacher_of(s.school_id, s.stream_id)))
  with check (exists (select 1 from public.attendance_sessions s
                 where s.school_id = attendance_marks.school_id and s.id = attendance_marks.session_id
                   and s.status in ('draft','returned') and s.revision_no = attendance_marks.revision_no
                   and private.is_class_teacher_of(s.school_id, s.stream_id)));

create policy attendance_summaries_select on public.attendance_summaries for select to authenticated
  using (private.has_any_role(school_id, 'school_admin','head_teacher','deputy_head','chief_academic','assistant_academic',
                              'senior_discipline','assistant_discipline','duty_teacher')
         or private.is_class_teacher_of(school_id, stream_id));

create policy staff_attendance_select on public.staff_attendance for select to authenticated
  using (private.has_any_role(school_id, 'deputy_head','chief_academic','assistant_academic','senior_discipline','assistant_discipline')
         or (private.has_role(school_id, 'head_teacher')
             and (status = 'approved' or (status = 'submitted'
                  and private.can_review_now(school_id, 'staff_attendance', array[entered_by_membership_id, membership_id], submitted_at))))
         or membership_id = private.my_membership(school_id)
         or entered_by_membership_id = private.my_membership(school_id));
-- Discipline masters enter each other's attendance. deputy_head enters a discipline master's attendance too
-- (a school with one discipline master, or the other one absent). school_admin reads counts via staff_attendance_counts.
create policy staff_attendance_insert on public.staff_attendance for insert to authenticated
  with check ((private.has_any_role(school_id, 'senior_discipline','assistant_discipline')
               or (private.has_role(school_id, 'deputy_head') and private.is_discipline_master(school_id, membership_id)))
              and entered_by_membership_id = private.my_membership(school_id)
              and status = 'draft' and submission_no = 0 and submitted_at is null and approved_at is null);
create policy staff_attendance_update on public.staff_attendance for update to authenticated
  using (private.has_any_role(school_id, 'senior_discipline','assistant_discipline','deputy_head')
         and entered_by_membership_id = private.my_membership(school_id) and status in ('draft','returned'))
  with check (private.has_any_role(school_id, 'senior_discipline','assistant_discipline','deputy_head')
         and entered_by_membership_id = private.my_membership(school_id) and status in ('draft','returned'));

-- 18.7 Teaching ---------------------------------------------------------------------------------------------------
create policy lesson_records_select on public.lesson_records for select to authenticated
  using (private.has_any_role(school_id, 'school_admin','deputy_head','chief_academic','assistant_academic')
         -- head: approved rows, or an item under review once it reaches the head's level. Not "approved_at is not null":
         -- that stays set while a revision is pending and would expose pending_revision and revision_reason.
         or (private.has_role(school_id, 'head_teacher')
             and (status = 'approved' or (status in ('submitted','revising')
                  and private.can_review_now(school_id, 'lesson', array[entered_by_membership_id, teacher_membership_id], submitted_at))))
         or teacher_membership_id = private.my_membership(school_id)
         or entered_by_membership_id = private.my_membership(school_id)
         or exists (select 1 from public.timetable_slots ts
                    where ts.school_id = lesson_records.school_id and ts.id = lesson_records.slot_id
                      and private.is_class_teacher_of(ts.school_id, ts.stream_id)));
create policy lesson_records_insert on public.lesson_records for insert to authenticated
  with check (entered_by_membership_id = private.my_membership(school_id)
              and status = 'draft' and submission_no = 0 and pending_revision is null
              and submitted_at is null and approved_at is null
              and private.mode_allows_entry(school_id, teacher_membership_id));
create policy lesson_records_update on public.lesson_records for update to authenticated
  using (entered_by_membership_id = private.my_membership(school_id) and status in ('draft','returned'))
  with check (entered_by_membership_id = private.my_membership(school_id) and status in ('draft','returned')
              and private.mode_allows_entry(school_id, teacher_membership_id));

create policy exercises_select on public.exercises for select to authenticated
  using (exists (select 1 from public.lesson_records lr
                 where lr.school_id = exercises.school_id and lr.id = exercises.lesson_record_id));
create policy exercises_insert on public.exercises for insert to authenticated
  with check (exists (select 1 from public.lesson_records lr
                      where lr.school_id = exercises.school_id and lr.id = exercises.lesson_record_id
                        and lr.entered_by_membership_id = private.my_membership(lr.school_id) and lr.status in ('draft','returned')));
create policy exercises_update on public.exercises for update to authenticated
  using (exists (select 1 from public.lesson_records lr
                 where lr.school_id = exercises.school_id and lr.id = exercises.lesson_record_id
                   and lr.entered_by_membership_id = private.my_membership(lr.school_id) and lr.status in ('draft','returned')))
  with check (exists (select 1 from public.lesson_records lr
                 where lr.school_id = exercises.school_id and lr.id = exercises.lesson_record_id
                   and lr.entered_by_membership_id = private.my_membership(lr.school_id) and lr.status in ('draft','returned')));

create policy documents_select on public.documents for select to authenticated
  using (removed_at is null and private.document_visible(school_id, owner_membership_id, entered_by_membership_id));
create policy documents_insert on public.documents for insert to authenticated
  with check (entered_by_membership_id = private.my_membership(school_id)
              and private.mode_allows_entry(school_id, owner_membership_id) and removed_at is null);
create policy documents_update on public.documents for update to authenticated
  using (entered_by_membership_id = private.my_membership(school_id) and removed_at is null)
  with check (entered_by_membership_id = private.my_membership(school_id) and removed_at is null);
create policy document_versions_select on public.document_versions for select to authenticated
  using (private.can_read_document(school_id, document_id));

-- 18.8 Follow-up and review history ----------------------------------------------------------------------------------
create policy lesson_followups_select on public.lesson_followups for select to authenticated
  using (private.has_any_role(school_id, 'school_admin','head_teacher','deputy_head','chief_academic','assistant_academic')
         or exists (select 1 from public.lesson_records lr
                    where lr.school_id = lesson_followups.school_id and lr.id = lesson_followups.lesson_record_id
                      and lr.teacher_membership_id = private.my_membership(lr.school_id)));
create policy followup_events_select on public.followup_events for select to authenticated
  using (exists (select 1 from public.lesson_followups f
                 where f.school_id = followup_events.school_id and f.id = followup_events.followup_id));

create policy review_events_select on public.review_events for select to authenticated
  using (private.has_any_role(school_id, 'school_admin','head_teacher','deputy_head','chief_academic','assistant_academic')
         or (record_type in ('attendance','staff_attendance') and private.has_any_role(school_id, 'senior_discipline','assistant_discipline'))
         or subject_membership_id = private.my_membership(school_id)
         or reviewer_membership_id = private.my_membership(school_id));

create policy evening_reports_select on public.evening_reports for select to authenticated
  using (private.has_any_role(school_id, 'school_admin','head_teacher','deputy_head','chief_academic','assistant_academic',
                              'senior_discipline','assistant_discipline'));

-- Absent-student follow-up (FR-ATT-007): discipline masters write, deputy and head read, class teacher reads the own stream.
create policy absentee_followups_select on public.absentee_followups for select to authenticated
  using (private.has_any_role(school_id, 'head_teacher','deputy_head','senior_discipline','assistant_discipline')
         or exists (select 1 from public.attendance_sessions s
                    where s.school_id = absentee_followups.school_id and s.id = absentee_followups.session_id
                      and private.is_class_teacher_of(s.school_id, s.stream_id)));
create policy absentee_followups_insert on public.absentee_followups for insert to authenticated
  with check (private.has_any_role(school_id, 'senior_discipline','assistant_discipline')
              and entered_by_membership_id = private.my_membership(school_id));
create policy absentee_followups_update on public.absentee_followups for update to authenticated
  using (private.has_any_role(school_id, 'senior_discipline','assistant_discipline'))
  with check (private.has_any_role(school_id, 'senior_discipline','assistant_discipline'));

-- 18.9 Communications -----------------------------------------------------------------------------------------------------
create policy announcements_select on public.announcements for select to authenticated
  using (author_membership_id = private.my_membership(school_id)
         or private.has_any_role(school_id, 'school_admin','head_teacher','deputy_head')
         or ((expires_at is null or expires_at > now())
             and (audience = 'all_staff'
                  or (audience = 'role' and private.has_role(school_id, audience_role))
                  or (audience = 'class_teachers_of_level' and exists (
                        select 1 from public.streams st
                        where st.school_id = announcements.school_id and st.level_id = announcements.audience_level_id
                          and private.is_class_teacher_of(st.school_id, st.id))))));
create policy announcements_insert on public.announcements for insert to authenticated
  with check (author_membership_id = private.my_membership(school_id)
              and (private.has_any_role(school_id, 'school_admin','head_teacher','deputy_head') or private.is_on_duty(school_id)));
create policy announcements_update on public.announcements for update to authenticated
  using (author_membership_id = private.my_membership(school_id) or private.has_any_role(school_id, 'school_admin','head_teacher','deputy_head'))
  with check (author_membership_id = private.my_membership(school_id) or private.has_any_role(school_id, 'school_admin','head_teacher','deputy_head'));

create policy duty_reports_select on public.duty_reports for select to authenticated
  using (author_membership_id = private.my_membership(school_id)
         or private.has_any_role(school_id, 'school_admin','head_teacher','deputy_head','chief_academic','assistant_academic',
                                 'senior_discipline','assistant_discipline'));
create policy duty_reports_insert on public.duty_reports for insert to authenticated
  with check (author_membership_id = private.my_membership(school_id) and private.is_on_duty(school_id)
              and duty_date = private.my_school_today(school_id));
create policy duty_reports_update on public.duty_reports for update to authenticated
  using (author_membership_id = private.my_membership(school_id) and duty_date = private.my_school_today(school_id))
  with check (author_membership_id = private.my_membership(school_id) and duty_date = private.my_school_today(school_id));

create policy notifications_select on public.notifications for select to authenticated
  using (recipient_membership_id = private.my_membership(school_id));
create policy notifications_update on public.notifications for update to authenticated
  using (recipient_membership_id = private.my_membership(school_id))
  with check (recipient_membership_id = private.my_membership(school_id));

-- =============================================================================
-- 19. Views (security_invoker: the caller's RLS applies, never the owner's)
-- =============================================================================
-- Totals are counted from marks. No table column holds a typed count (BR-006, AT-003).
create view public.attendance_counts with (security_invoker = true) as
select m.school_id, m.session_id, s.stream_id, s.day, m.revision_no,
       (m.revision_no = coalesce(s.approved_revision_no, s.revision_no)) as is_effective,
       st.sex,
       count(*)                                        as enrolled,
       count(*) filter (where m.status = 'present')    as present,
       count(*) filter (where m.status = 'truant')     as truant,
       count(*) filter (where m.status = 'permitted')  as permitted,
       count(*) filter (where m.status = 'sick')       as sick
from public.attendance_marks m
join public.attendance_sessions s on s.school_id = m.school_id and s.id = m.session_id
join public.students st on st.school_id = m.school_id and st.id = m.student_id
group by m.school_id, m.session_id, s.stream_id, s.day, m.revision_no, s.approved_revision_no, s.revision_no, st.sex;

create view public.attendance_absentees with (security_invoker = true) as
select m.school_id, m.session_id, s.stream_id, s.day, m.revision_no,
       (m.revision_no = coalesce(s.approved_revision_no, s.revision_no)) as is_effective,
       st.id as student_id, st.admission_no, st.full_name, st.sex, m.status
from public.attendance_marks m
join public.attendance_sessions s on s.school_id = m.school_id and s.id = m.session_id
join public.students st on st.school_id = m.school_id and st.id = m.student_id
where m.status <> 'present';

-- Derived student measures (ADR-0018 point 4, docs/04-data/derived-student-measures.md). All computed when read, nothing is
-- stored and no materialized view exists. Thresholds come from student_measure_settings, never from a literal here.
-- They run as the caller, so a reader sees exactly the students whose approved marks the marks policy lets them read.
-- Only APPROVED sets count (approved_revision_no), so a head sees no number that the marks policy would hide.

-- One row per student and marked school day: the base of every measure. Excused means permitted or sick (BR-012: no diagnosis).
create view public.student_attendance_days with (security_invoker = true) as
select m.school_id, m.student_id, s.stream_id, s.day, t.id as term_id, m.status,
       (m.status in ('permitted','sick')) as is_excused
from public.attendance_marks m
join public.attendance_sessions s on s.school_id = m.school_id and s.id = m.session_id
join public.terms t on t.school_id = s.school_id and s.day between t.starts_on and t.ends_on
where s.status in ('approved','revising') and m.revision_no = s.approved_revision_no;

-- Attendance rate per student and term. Days without a session do not exist here, so a transfer mid-term is judged
-- only on the days the student was on a roll. With rate_excludes_excused, excused days leave the denominator.
create view public.student_term_attendance with (security_invoker = true) as
select d.school_id, d.student_id, d.term_id,
       count(*)                                              as marked_days,
       count(*) filter (where d.status = 'present')          as present_days,
       count(*) filter (where d.status = 'truant')           as unexcused_days,
       count(*) filter (where d.is_excused)                  as excused_days,
       round(100.0 * count(*) filter (where d.status = 'present')
             / nullif(count(*) - case when c.rate_excludes_excused then count(*) filter (where d.is_excused) else 0 end, 0), 1)
                                                             as attendance_rate_pct
from public.student_attendance_days d
join public.student_measure_settings c on c.school_id = d.school_id
group by d.school_id, d.student_id, d.term_id, c.rate_excludes_excused;

-- One row per student with approved marks: the current streak, the unexcused count in a window, the weekday
-- clustering of unexcused days, and the rate change between two windows. Windows count the student's own marked days.
create view public.student_attendance_signals with (security_invoker = true) as
with ranked as (
  select d.school_id, d.student_id, d.day, d.status, d.is_excused,
         row_number() over (partition by d.school_id, d.student_id order by d.day desc) as rn
  from public.student_attendance_days d
), agg as (
  select r.school_id, r.student_id, c.consecutive_absence_days, c.repeated_absence_count, c.pattern_min_absences,
         c.pattern_share_pct, c.trend_window_days, c.trend_drop_points, c.rate_excludes_excused,
         max(r.day)                                                              as last_marked_day,
         max(r.day) filter (where r.status <> 'present')                         as last_absent_day,
         count(*)                                                                as marked_days,
         coalesce(min(r.rn) filter (where r.status = 'present') - 1, count(*))   as streak_days,
         count(*) filter (where r.rn <= c.repeated_absence_window_days and r.status = 'truant') as window_unexcused_days,
         count(*) filter (where r.rn <= c.pattern_window_days and r.status = 'truant')          as pattern_unexcused_days,
         count(*) filter (where r.rn <= c.trend_window_days)                     as recent_days,
         count(*) filter (where r.rn <= c.trend_window_days and r.status = 'present') as recent_present,
         count(*) filter (where r.rn <= c.trend_window_days and r.is_excused)    as recent_excused,
         count(*) filter (where r.rn > c.trend_window_days and r.rn <= 2 * c.trend_window_days) as prev_days,
         count(*) filter (where r.rn > c.trend_window_days and r.rn <= 2 * c.trend_window_days and r.status = 'present') as prev_present,
         count(*) filter (where r.rn > c.trend_window_days and r.rn <= 2 * c.trend_window_days and r.is_excused) as prev_excused
  from ranked r join public.student_measure_settings c on c.school_id = r.school_id
  group by r.school_id, r.student_id, c.school_id
), wd as (
  select distinct on (r.school_id, r.student_id) r.school_id, r.student_id,
         extract(isodow from r.day)::smallint as top_weekday, count(*) as top_weekday_days
  from ranked r join public.student_measure_settings c on c.school_id = r.school_id
  where r.status = 'truant' and r.rn <= c.pattern_window_days
  group by r.school_id, r.student_id, extract(isodow from r.day)
  order by r.school_id, r.student_id, count(*) desc, extract(isodow from r.day)
), calc as (
  select a.*, w.top_weekday, w.top_weekday_days,
         case when a.recent_days = a.trend_window_days then
           round(100.0 * a.recent_present / nullif(a.recent_days - case when a.rate_excludes_excused then a.recent_excused else 0 end, 0), 1) end as recent_rate_pct,
         case when a.prev_days = a.trend_window_days then
           round(100.0 * a.prev_present / nullif(a.prev_days - case when a.rate_excludes_excused then a.prev_excused else 0 end, 0), 1) end as previous_rate_pct
  from agg a left join wd w on w.school_id = a.school_id and w.student_id = a.student_id
)
select k.school_id, k.student_id, k.last_marked_day, k.last_absent_day, k.marked_days,
       k.streak_days                                        as current_absence_streak_days,
       k.window_unexcused_days, k.pattern_unexcused_days, k.top_weekday,
       case when k.pattern_unexcused_days > 0 then round(100.0 * k.top_weekday_days / k.pattern_unexcused_days, 0) end as top_weekday_share_pct,
       k.recent_rate_pct, k.previous_rate_pct,
       k.previous_rate_pct - k.recent_rate_pct              as rate_drop_points,
       (k.streak_days >= k.consecutive_absence_days)        as consecutive_flag,
       (k.window_unexcused_days >= k.repeated_absence_count) as repeated_flag,
       (k.pattern_unexcused_days >= k.pattern_min_absences
        and 100.0 * k.top_weekday_days / nullif(k.pattern_unexcused_days, 0) >= k.pattern_share_pct) as pattern_flag,
       (k.previous_rate_pct - k.recent_rate_pct >= k.trend_drop_points) as trend_flag
from calc k;

-- Students with at least one rule firing. A prompt for staff, never a record of fact (ADR-0018). Only active students.
-- is_dismissed: a dismissal dated on or after the last absent day hides the prompt until a later absence is approved.
create view public.student_at_risk with (security_invoker = true) as
select x.school_id, x.student_id, x.last_marked_day, x.term_id, x.term_rate_pct,
       x.low_rate_flag, x.consecutive_flag, x.repeated_flag, x.pattern_flag, x.trend_flag,
       array_remove(array[case when x.low_rate_flag then 'low_rate' end, case when x.consecutive_flag then 'consecutive_absence' end,
                          case when x.repeated_flag then 'repeated_absence' end, case when x.pattern_flag then 'truancy_pattern' end,
                          case when x.trend_flag then 'declining_trend' end], null) as reasons,
       exists (select 1 from public.student_flag_dismissals f
               where f.school_id = x.school_id and f.student_id = x.student_id and f.dismissed_on >= x.last_absent_day) as is_dismissed
from (
  select sg.school_id, sg.student_id, sg.last_marked_day, sg.last_absent_day, ta.term_id, ta.attendance_rate_pct as term_rate_pct,
         coalesce(ta.marked_days >= c.min_days_for_rate and ta.attendance_rate_pct < c.rate_floor_pct, false) as low_rate_flag,
         sg.consecutive_flag, sg.repeated_flag, coalesce(sg.pattern_flag, false) as pattern_flag, coalesce(sg.trend_flag, false) as trend_flag
  from public.student_attendance_signals sg
  join public.students st on st.school_id = sg.school_id and st.id = sg.student_id and st.status = 'active'
  join public.student_measure_settings c on c.school_id = sg.school_id
  left join public.terms t on t.school_id = sg.school_id and sg.last_marked_day between t.starts_on and t.ends_on
  left join public.student_term_attendance ta on ta.school_id = sg.school_id and ta.student_id = sg.student_id and ta.term_id = t.id
) x
where x.low_rate_flag or x.consecutive_flag or x.repeated_flag or x.pattern_flag or x.trend_flag;

-- Enrolment history by term and form, derived from the dates and the stream (see the note under enrolments).
create view public.student_enrolment_terms with (security_invoker = true) as
select e.school_id, e.student_id, e.id as enrolment_id, t.academic_year_id, t.id as term_id, t.term_no,
       l.id as level_id, l.code as level_code, e.stream_id, s.name as stream_name, e.reason,
       greatest(e.valid_from, t.starts_on) as from_day,
       least(coalesce(e.valid_to, t.ends_on + 1), t.ends_on + 1) as to_day
from public.enrolments e
join public.streams s on s.school_id = e.school_id and s.id = e.stream_id
join public.levels l on l.school_id = s.school_id and l.id = s.level_id
join public.terms t on t.school_id = e.school_id
  and daterange(t.starts_on, t.ends_on, '[]') && daterange(e.valid_from, e.valid_to, '[)');

-- Overdue is never stored (BR-021). It is the promised time passing without a report.
create view public.lesson_followup_status with (security_invoker = true) as
select f.*, (f.state = 'promised' and f.promised_at < now()) as is_overdue
from public.lesson_followups f;

-- =============================================================================
-- 20. Privileges
-- =============================================================================
revoke all on all tables in schema public from anon, authenticated;
revoke all on all functions in schema public from public, anon;
revoke all on all functions in schema private from public, anon;

grant select on all tables in schema public to authenticated;
revoke all on public.client_requests, public.notification_outbox, public.recovery_codes from authenticated;
do $$ declare t text; begin                                     -- partitions: see 18.2
  for t in select c.relname from pg_class c join pg_namespace n on n.oid = c.relnamespace
           where n.nspname = 'public' and c.relispartition and c.relkind = 'r' loop
    execute format('revoke all on public.%I from anon, authenticated', t);
  end loop;
end $$;

grant insert on public.memberships, public.role_assignments, public.delegations, public.support_grants,
  public.academic_years, public.terms, public.levels, public.streams, public.subjects, public.class_subjects,
  public.topics, public.subtopics, public.periods, public.timetable_slots, public.holidays, public.duty_roster,
  public.students, public.enrolments, public.staff_attendance, public.lesson_records, public.exercises,
  public.documents, public.announcements, public.duty_reports, public.device_tokens, public.absentee_followups,
  public.student_status_events, public.guardians, public.student_guardians, public.student_flag_dismissals
  to authenticated;

grant update (name, status, legal_hold) on public.schools to authenticated;
grant update (full_name, locale) on public.profiles to authenticated;
grant update (phone_e164, email) on public.profile_contacts to authenticated;
grant update (job_title, status) on public.memberships to authenticated;
grant update (valid_to) on public.role_assignments, public.delegations to authenticated;
grant update (revoked_at) on public.support_grants to authenticated;
grant update (status) on public.attendance_marks to authenticated;
grant update (presence, absence_reason) on public.staff_attendance to authenticated;
grant update (contact_kind, contacted_on, outcome, next_action_on, note) on public.absentee_followups to authenticated;
grant update (full_name, phone_e164) on public.guardians to authenticated;
grant update (relationship, is_primary, consent_ref, consent_on, ended_on) on public.student_guardians to authenticated;
grant update (consecutive_absence_days, repeated_absence_window_days, repeated_absence_count, pattern_window_days,
              pattern_min_absences, pattern_share_pct, trend_window_days, trend_drop_points, rate_floor_pct,
              min_days_for_rate, rate_excludes_excused) on public.student_measure_settings to authenticated;
grant update (outcome, topic_id, subtopic_id, missed_reason, note, document_id) on public.lesson_records to authenticated;
grant update (given, exercise_count, marked, feedback_given) on public.exercises to authenticated;
grant update (title, subject_id, stream_id, term_id) on public.documents to authenticated;
grant update (title, body, pinned, expires_at) on public.announcements to authenticated;
grant update (categories, body) on public.duty_reports to authenticated;
grant update (read_at) on public.notifications to authenticated;
grant update (last_seen_at) on public.device_tokens to authenticated;
do $$
declare t text; cols text;
begin
  foreach t in array array['school_settings','academic_years','terms','levels','streams','subjects','class_subjects','topics',
                           'subtopics','periods','timetable_slots','holidays','duty_roster','enrolments','students'] loop
    select string_agg(format('%I', a.attname), ', ') into cols
    from pg_attribute a
    where a.attrelid = ('public.' || t)::regclass and a.attnum > 0 and not a.attisdropped
      and a.attname not in ('id','school_id','created_at','pseudonymised_at','updated_at')
      and not (t = 'students' and a.attname in ('status','full_name'));   -- status: events only; full_name is generated
    execute format('grant update (%s) on public.%I to authenticated', cols, t);
  end loop;
end $$;

-- Functions the apps call (section 16 and the password flow).
do $$
declare f regprocedure;
begin
  for f in select p.oid::regprocedure from pg_proc p
           where p.pronamespace = 'public'::regnamespace and p.prokind = 'f'
             and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')   -- not extension functions
  loop
    execute format('grant execute on function %s to authenticated', f);
  end loop;
  -- Helpers named in policies and views must be callable by the role that evaluates them. This is an allow-list:
  -- every helper that takes a school id and does not check it against the caller's schools (school_today,
  -- is_school_day, school_deadline, roll_on, role_holders, review_eligibility) stays closed. Section 22 enforces the list.
  for f in select p.oid::regprocedure from pg_proc p
           where p.pronamespace = 'private'::regnamespace
             and p.proname in ('my_school_ids','readable_school_ids','my_membership','has_role','has_any_role',
                               'is_on_duty','is_platform_admin','aal_is2','my_stream_ids','is_class_teacher_of',
                               'student_in_my_streams','student_in_my_class','can_read_document','document_visible','has_support_grant',
                               'mode_allows_entry','my_school_today','can_review_now','is_discipline_master',
                               'can_read_teaching_object','can_upload_teaching_object','is_my_tmp_object','is_my_export_object')
  loop
    execute format('grant execute on function %s to authenticated', f);
  end loop;
end $$;
-- Everything else in private (audit_write, idem_*, review_*, archive_*, pseudonymise_*) stays closed to users.
grant execute on all functions in schema private to service_role;

grant select on public.attendance_counts, public.attendance_absentees, public.lesson_followup_status,
  public.student_attendance_days, public.student_term_attendance, public.student_attendance_signals,
  public.student_at_risk, public.student_enrolment_terms to authenticated;

-- =============================================================================
-- 21. Storage (Supabase storage schema, see file-storage.md)
-- =============================================================================
insert into storage.buckets (id, name, public) values
  ('teaching','teaching',false), ('tmp','tmp',false), ('branding','branding',true), ('exports','exports',false)
on conflict (id) do nothing;
-- Size and type limits exist as bucket columns on real Supabase. Guarded so the script also runs on the stub.
do $$ begin
  if exists (select 1 from information_schema.columns where table_schema = 'storage' and table_name = 'buckets' and column_name = 'file_size_limit') then
    update storage.buckets set file_size_limit = 10485760,
      allowed_mime_types = array['application/pdf','application/msword',
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document','image/jpeg','image/png']
    where id = 'teaching';
    update storage.buckets set file_size_limit = 512000, allowed_mime_types = array['image/png','image/jpeg'] where id = 'branding';
  end if;
end $$;

-- Read: the path must equal a database-generated storage_path AND the caller may read that document.
create function private.can_read_teaching_object(p_name text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.document_versions v
                 where v.storage_path = p_name and private.can_read_document(v.school_id, v.document_id));
$$;
-- Upload: only to the path of a draft or returned version the caller created. Nothing else can be invented.
create function private.can_upload_teaching_object(p_name text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.document_versions v
                 where v.storage_path = p_name and v.status in ('draft','returned') and not v.paper_only
                   and v.entered_by_membership_id = private.my_membership(v.school_id));
$$;
-- tmp/{school_id}/{profile_id}/{uuid}.pdf : only the creator
create function private.is_my_tmp_object(p_name text) returns boolean
language sql stable set search_path = '' as $$
  select pg_catalog.split_part(p_name, '/', 2) = auth.uid()::text
     and pg_catalog.split_part(p_name, '/', 1) ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
     and pg_catalog.split_part(p_name, '/', 1)::uuid in (select private.my_school_ids());
$$;
-- exports/{school_id}/{export_id}.zip : school_admin of that school
create function private.is_my_export_object(p_name text) returns boolean
language sql stable set search_path = '' as $$
  select pg_catalog.split_part(p_name, '/', 1) ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
     and private.has_role(pg_catalog.split_part(p_name, '/', 1)::uuid, 'school_admin');
$$;
grant execute on function private.can_read_teaching_object(text), private.can_upload_teaching_object(text),
  private.is_my_tmp_object(text), private.is_my_export_object(text) to authenticated;

-- No update or delete policy exists for users: a replacement is a new version, removal is a function plus a job.
create policy teaching_read   on storage.objects for select to authenticated
  using (bucket_id = 'teaching' and private.can_read_teaching_object(name));
create policy teaching_upload on storage.objects for insert to authenticated
  with check (bucket_id = 'teaching' and private.can_upload_teaching_object(name));
create policy tmp_read        on storage.objects for select to authenticated
  using (bucket_id = 'tmp' and private.is_my_tmp_object(name));
create policy tmp_upload      on storage.objects for insert to authenticated
  with check (bucket_id = 'tmp' and private.is_my_tmp_object(name));
create policy exports_read    on storage.objects for select to authenticated
  using (bucket_id = 'exports' and private.is_my_export_object(name));
create policy branding_read   on storage.objects for select to anon, authenticated
  using (bucket_id = 'branding');

-- =============================================================================
-- 22. Self-check at the end of the migration
-- =============================================================================
-- Fails the migration if a table was added without RLS, force, or a tenant floor (ADR-0007 item 6).
do $$
declare bad text;
begin
  select string_agg(c.relname, ', ') into bad
  from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'public' and c.relkind in ('r','p') and not (c.relrowsecurity and c.relforcerowsecurity);
  if bad is not null then raise exception 'tables without forced RLS: %', bad; end if;

  select string_agg(c.relname, ', ') into bad
  from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'public' and c.relkind in ('r','p') and not c.relispartition and c.relname <> 'audit_log'
    and exists (select 1 from pg_attribute a where a.attrelid = c.oid and a.attname = 'school_id' and not a.attisdropped)
    and not exists (select 1 from pg_policy p where p.polrelid = c.oid and p.polname = 'tenant_floor_select' and not p.polpermissive);
  if bad is not null then raise exception 'tables without tenant floor: %', bad; end if;

  select string_agg(c.relname, ', ') into bad
  from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'public' and c.relkind = 'v' and not coalesce((select 'security_invoker=true' = any (c.reloptions)), false);
  if bad is not null then raise exception 'views without security_invoker: %', bad; end if;

  -- CI lint for functions (authorization-and-tenancy.md section 6): nothing executable by PUBLIC or anon, and in
  -- schema private only the allow-list of section 20 executable by authenticated. Extension functions are ignored.
  select string_agg(p.oid::regprocedure::text, ', ') into bad
  from pg_proc p
  where p.pronamespace in ('public'::regnamespace, 'private'::regnamespace)
    and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')
    and (has_function_privilege('anon', p.oid, 'execute') or exists (
           select 1 from aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) a where a.grantee = 0 and a.privilege_type = 'EXECUTE'));
  if bad is not null then raise exception 'functions executable by anon or PUBLIC: %', bad; end if;
  select string_agg(p.oid::regprocedure::text, ', ') into bad
  from pg_proc p
  where p.pronamespace = 'private'::regnamespace and has_function_privilege('authenticated', p.oid, 'execute')
    and p.proname <> all (array['my_school_ids','readable_school_ids','my_membership','has_role','has_any_role','is_on_duty',
      'is_platform_admin','aal_is2','my_stream_ids','is_class_teacher_of','student_in_my_streams','student_in_my_class','can_read_document',
      'document_visible','has_support_grant','mode_allows_entry','my_school_today','can_review_now','is_discipline_master',
      'can_read_teaching_object','can_upload_teaching_object','is_my_tmp_object','is_my_export_object']);
  if bad is not null then raise exception 'private functions executable by authenticated outside the allow-list: %', bad; end if;
end $$;
