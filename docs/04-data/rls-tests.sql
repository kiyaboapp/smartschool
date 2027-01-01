-- =============================================================================
-- SmartSchool RLS and workflow tests for docs/04-data/schema.draft.sql
-- Run after the schema, on the same connection:
--   /projects/sandbox/.tooling/pgrun.sh docs/04-data/schema.draft.sql docs/04-data/rls-tests.sql
-- (the runner first loads the Supabase stub described in the schema header).
--
-- Method: fixtures are created as the database owner (RLS bypass), then each check switches to role
-- authenticated and sets request.jwt.claim.sub (and request.jwt.claim.aal) to one person. A failed check
-- raises "TEST FAILED [id name]: reason", which aborts the run and makes the runner print FAIL. A passed
-- check emits a "PASS" notice. The last statement prints "RLS TESTS: N passed, 0 failed".
-- The whole file is one transaction, so nothing is left behind. Helper objects live in schema "tests".
-- Fixtures: school A (staff in all eleven roles, 3 streams, 9 students, 8 timetable slots) and school B
-- (3 staff, 1 stream, 2 students), plus a platform admin and a supporter.
-- T21 adds stream D of school A (six students, 40 approved days of marks) and one flagged student in school B.
-- =============================================================================

-- =============================================================================
-- T0. Harness and fixtures (run as the database owner, which bypasses RLS)
-- =============================================================================
create schema tests;
grant usage on schema tests to anon, authenticated;
alter default privileges in schema tests grant execute on functions to public;   -- harness functions are for the tests only

create table tests.ids     (name text primary key, id uuid not null);
create table tests.results (n serial primary key, label text not null);
grant select on tests.ids to anon, authenticated;

create function tests.id(p text) returns uuid language plpgsql volatile as $$
declare v uuid;
begin
  select i.id into v from tests.ids i where i.name = p;
  if v is null then raise exception 'TEST SETUP: unknown id name %', p; end if;
  return v;
end $$;

create function tests.keep(p text, v uuid) returns uuid language sql security definer as $$
  insert into tests.ids (name, id) values (p, v) on conflict (name) do update set id = excluded.id returning id;
$$;

create function tests.pass(p text) returns void language plpgsql security definer as $$
begin
  insert into tests.results (label) values (p);
  raise notice 'PASS %', p;
end $$;

-- Switch persona: role authenticated plus the claims the stub (and Supabase) read.
create function tests.act(p text, p_aal text default 'aal1') returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', tests.id(p)::text, false);
  perform set_config('request.jwt.claim.aal', p_aal, false);
  perform set_config('role', 'authenticated', false);
end $$;
create function tests.act_anon() returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', '', false);
  perform set_config('role', 'anon', false);
end $$;

create function tests.err(p_label text, p_sql text, p_expect text) returns void language plpgsql as $$
begin
  begin
    execute p_sql;
  exception when others then
    if position(lower(p_expect) in lower(sqlerrm)) = 0 then
      raise exception 'TEST FAILED [%]: expected error containing "%" but got "%"', p_label, p_expect, sqlerrm;
    end if;
    perform tests.pass(p_label);
    return;
  end;
  raise exception 'TEST FAILED [%]: expected error containing "%" but the statement succeeded', p_label, p_expect;
end $$;

create function tests.ok(p_label text, p_sql text) returns void language plpgsql as $$
begin
  begin
    execute p_sql;
  exception when others then
    raise exception 'TEST FAILED [%]: unexpected error "%"', p_label, sqlerrm;
  end;
  perform tests.pass(p_label);
end $$;

create function tests.rows(p_label text, p_sql text, p_expected bigint) returns void language plpgsql as $$
declare n bigint;
begin
  execute 'select count(*) from (' || p_sql || ') q' into n;
  if n <> p_expected then raise exception 'TEST FAILED [%]: expected % rows, got %', p_label, p_expected, n; end if;
  perform tests.pass(p_label);
end $$;

create function tests.affected(p_label text, p_sql text, p_expected bigint) returns void language plpgsql as $$
declare n bigint;
begin
  execute p_sql;
  get diagnostics n = row_count;
  if n <> p_expected then raise exception 'TEST FAILED [%]: expected % rows affected, got %', p_label, p_expected, n; end if;
  perform tests.pass(p_label);
end $$;

create function tests.is_true(p_label text, p_cond boolean) returns void language plpgsql as $$
begin
  if p_cond is not true then raise exception 'TEST FAILED [%]: condition is %', p_label, p_cond; end if;
  perform tests.pass(p_label);
end $$;

-- Run an RPC or query that returns one jsonb and compare one key.
create function tests.jfield(p_label text, p_sql text, p_key text, p_expected text) returns void language plpgsql as $$
declare j jsonb;
begin
  begin
    execute p_sql into j;
  exception when others then
    raise exception 'TEST FAILED [%]: unexpected error "%"', p_label, sqlerrm;
  end;
  if j ->> p_key is distinct from p_expected then
    raise exception 'TEST FAILED [%]: expected %=% got %', p_label, p_key, p_expected, j;
  end if;
  perform tests.pass(p_label);
end $$;

-- The n-th school day back from today in school A (0 = latest school day). Weekdays only, no holidays in fixtures.
create function tests.d(p_back int) returns date language plpgsql stable as $$
declare v date := (now() at time zone 'Africa/Dar_es_Salaam')::date; c int := 0;
begin
  loop
    if extract(isodow from v) <= 5 then
      if c = p_back then return v; end if;
      c := c + 1;
    end if;
    v := v - 1;
  end loop;
end $$;

create function tests.today() returns date language sql stable as $$ select (now() at time zone 'Africa/Dar_es_Salaam')::date $$;

create function tests.weekend() returns date language sql stable as $$
  select d::date from generate_series((now() at time zone 'Africa/Dar_es_Salaam')::date - 10, (now() at time zone 'Africa/Dar_es_Salaam')::date - 3, interval '1 day') d
  where extract(isodow from d) = 6 limit 1;
$$;

create table tests.vals (name text primary key, v text not null);
grant select on tests.vals to anon, authenticated;
create function tests.keeptxt(p text, v text) returns text language sql security definer as $$
  insert into tests.vals (name, v) values (p, v) on conflict (name) do update set v = excluded.v returning v;
$$;
create function tests.txt(p text) returns text language sql volatile as $$ select v from tests.vals where name = p $$;

create function tests.mk_doc(p_key text, p_owner text, p_kind public.doc_kind default 'lesson_plan') returns uuid language plpgsql as $$
declare v uuid;
begin
  insert into public.documents (school_id, kind, title, subject_id, term_id, owner_membership_id, entered_by_membership_id)
  values (tests.id('school_a'), p_kind, 'Plan ' || p_key, tests.id('subj_math'), tests.id('term_a'), tests.id('m_' || p_owner),
          private.my_membership(tests.id('school_a')))
  returning id into v;
  perform tests.keep(p_key, v);
  return v;
end $$;

create function tests.summary() returns void language plpgsql security definer as $$
declare n int;
begin
  select count(*) into n from tests.results;
  raise notice 'RLS TESTS: % passed, 0 failed', n;
end $$;

-- Emulate the default table grants of a Supabase project for the storage schema (the stub has none).
grant select, insert, update, delete on storage.objects to authenticated;
grant select, insert, update, delete on storage.objects to anon;
grant select on storage.buckets to authenticated, anon;

-- Helpers for fixtures
create function tests.mk_slot(p_key text, p_stream text, p_subject text, p_teacher text, p_period text) returns void language plpgsql as $$
declare v uuid;
begin
  insert into public.timetable_slots (school_id, term_id, stream_id, subject_id, teacher_membership_id, period_id, weekday, valid_from)
  values (tests.id('school_a'), tests.id('term_a'), tests.id(p_stream), tests.id(p_subject), tests.id('m_' || p_teacher), tests.id(p_period),
          extract(isodow from tests.d(0))::int, (now() at time zone 'Africa/Dar_es_Salaam')::date - 100) returning id into v;
  perform tests.keep(p_key, v);
end $$;

create function tests.mk_user(p_name text) returns uuid language plpgsql as $$
declare v uuid := gen_random_uuid();
begin
  insert into auth.users (id, email) values (v, p_name || '@test.invalid');
  insert into public.profiles (id, full_name) values (v, initcap(replace(p_name, '_', ' ')) || ' Test');
  perform tests.keep(p_name, v);
  return v;
end $$;

-- Membership (once per user) and one role assignment. Stream and subject are fixture names.
create function tests.mk_role(p_school text, p_user text, p_role public.app_role, p_stream text default null, p_subject text default null)
returns void language plpgsql as $$
declare m uuid; t date := (now() at time zone 'Africa/Dar_es_Salaam')::date;
begin
  begin m := tests.id('m_' || p_user);
  exception when others then
    insert into public.memberships (school_id, profile_id, job_title) values (tests.id(p_school), tests.id(p_user), 'Staff') returning id into m;
    perform tests.keep('m_' || p_user, m);
  end;
  if p_role <> 'duty_teacher' then
    insert into public.role_assignments (school_id, membership_id, role, scope_kind, stream_id, subject_id, valid_from)
    values (tests.id(p_school), m, p_role,
            case when p_subject is not null then 'subject_in_stream' when p_stream is not null then 'stream' else 'school' end::public.scope_kind,
            case when p_stream is null then null else tests.id(p_stream) end,
            case when p_subject is null then null else tests.id(p_subject) end, t - 30);
  end if;
end $$;

create function tests.mk_student(p_school text, p_key text, p_name text, p_sex public.sex_code, p_stream text, p_year text) returns void language plpgsql as $$
declare s uuid;
begin
  insert into public.students (school_id, admission_no, first_name, middle_name, last_name, sex)
  values (tests.id(p_school), p_key, split_part(p_name, ' ', 1),
          case when array_length(string_to_array(p_name, ' '), 1) > 2 then split_part(p_name, ' ', 2) end,
          (string_to_array(p_name, ' '))[array_length(string_to_array(p_name, ' '), 1)], p_sex) returning id into s;
  perform tests.keep(p_key, s);
  insert into public.student_status_events (school_id, student_id, kind, effective_on, recorded_by_membership_id)
  values (tests.id(p_school), s, 'admission', (now() at time zone 'Africa/Dar_es_Salaam')::date - 60,
          tests.id(case when p_school = 'school_a' then 'm_admin_a' else 'm_admin_b' end));
  insert into public.enrolments (school_id, student_id, stream_id, academic_year_id, valid_from)
  values (tests.id(p_school), s, tests.id(p_stream), tests.id(p_year), (now() at time zone 'Africa/Dar_es_Salaam')::date - 60);
end $$;

-- A lesson record keyed by the current persona for the named slot. Runs under the caller's RLS.
create function tests.mk_lesson(p_key text, p_slot text, p_back int, p_teacher text, p_outcome public.lesson_outcome,
                                p_topic text default null, p_reason public.missed_reason default null, p_note text default null)
returns uuid language plpgsql as $$
declare v uuid;
begin
  insert into public.lesson_records (school_id, slot_id, occurrence_date, outcome, topic_id, subtopic_id, missed_reason, note,
                                     teacher_membership_id, entered_by_membership_id)
  values (tests.id('school_a'), tests.id(p_slot), tests.d(p_back), p_outcome,
          case when p_topic is null then null else tests.id('topic_' || p_topic) end,
          case when p_topic is null then null else tests.id('sub_' || p_topic) end,
          p_reason, p_note, tests.id('m_' || p_teacher), private.my_membership(tests.id('school_a')))
  returning id into v;
  perform tests.keep(p_key, v);
  return v;
end $$;

do $$
declare
  t date := (now() at time zone 'Africa/Dar_es_Salaam')::date;
  sa uuid := gen_random_uuid(); sb uuid := gen_random_uuid();
  ya uuid; yb uuid; i int; f2a uuid; f2b uuid; csm uuid; csp uuid; tp uuid; tpp uuid; pid uuid; un text;
begin
  perform tests.keep('school_a', sa); perform tests.keep('school_b', sb);
  insert into public.schools (id, name, short_code) values (sa, 'Alpha Secondary', 'alpha'), (sb, 'Beta Secondary', 'beta');
  insert into public.school_settings (school_id, backdate_days) values (sa, 3), (sb, 3);
  for i in 1..6 loop
    insert into public.levels (school_id, code, name, ordinal, stage)
    select s, 'F' || i, 'Form ' || i, i, case when i <= 4 then 'O' else 'A' end::public.level_stage from unnest(array[sa, sb]) s;
  end loop;
  select id into f2a from public.levels where school_id = sa and code = 'F2';
  select id into f2b from public.levels where school_id = sb and code = 'F2';

  insert into public.academic_years (school_id, name, starts_on, ends_on) values (sa, 'Year A', t - 200, t + 200) returning id into ya;
  insert into public.academic_years (school_id, name, starts_on, ends_on) values (sb, 'Year B', t - 200, t + 200) returning id into yb;
  perform tests.keep('year_a', ya); perform tests.keep('year_b', yb);
  insert into public.terms (school_id, academic_year_id, term_no, starts_on, ends_on) values (sa, ya, 1, t - 120, t + 120), (sb, yb, 1, t - 120, t + 120);
  select id into pid from public.terms where school_id = sa; perform tests.keep('term_a', pid);

  insert into public.streams (school_id, level_id, academic_year_id, name) values (sa, f2a, ya, 'A') returning id into pid; perform tests.keep('str_a1', pid);
  insert into public.streams (school_id, level_id, academic_year_id, name) values (sa, f2a, ya, 'B') returning id into pid; perform tests.keep('str_a2', pid);
  insert into public.streams (school_id, level_id, academic_year_id, name) values (sa, f2a, ya, 'C') returning id into pid; perform tests.keep('str_a3', pid);
  insert into public.streams (school_id, level_id, academic_year_id, name) values (sb, f2b, yb, 'A') returning id into pid; perform tests.keep('str_b1', pid);
  insert into public.subjects (school_id, name) values (sa, 'Mathematics') returning id into csm; perform tests.keep('subj_math', csm);
  insert into public.subjects (school_id, name) values (sa, 'Physics') returning id into csp; perform tests.keep('subj_phys', csp);
  insert into public.class_subjects (school_id, level_id, subject_id) values (sa, f2a, csm) returning id into csm;
  insert into public.class_subjects (school_id, level_id, subject_id) values (sa, f2a, csp) returning id into csp;
  insert into public.topics (school_id, class_subject_id, title, position) values (sa, csm, 'Algebra', 1) returning id into tp; perform tests.keep('topic_math', tp);
  insert into public.subtopics (school_id, topic_id, title, position) values (sa, tp, 'Linear equations', 1) returning id into tpp; perform tests.keep('sub_math', tpp);
  insert into public.topics (school_id, class_subject_id, title, position) values (sa, csp, 'Motion', 1) returning id into tp; perform tests.keep('topic_phys', tp);
  insert into public.subtopics (school_id, topic_id, title, position) values (sa, tp, 'Speed', 1) returning id into tpp; perform tests.keep('sub_phys', tpp);

  -- people
  for un in select unnest(array['admin_a','head_a','deputy_a','chief_a','asstacad_a','senior_a','asstdisc_a','duty_a',
     'ct_a1','ct_a2','st_a1','st_a2','store_a','multi_a','plain_a','pw_user','padmin','support_user','admin_b','ct_b1','senior_b']) loop perform tests.mk_user(un); end loop;
  perform tests.mk_role('school_a','admin_a','school_admin');
  perform tests.mk_role('school_a','head_a','head_teacher');
  perform tests.mk_role('school_a','deputy_a','deputy_head');
  perform tests.mk_role('school_a','chief_a','chief_academic');
  perform tests.mk_role('school_a','chief_a','subject_teacher','str_a2','subj_phys');     -- the chief also teaches: self-review case
  perform tests.mk_role('school_a','asstacad_a','assistant_academic');
  perform tests.mk_role('school_a','senior_a','senior_discipline');
  perform tests.mk_role('school_a','asstdisc_a','assistant_discipline');
  perform tests.mk_role('school_a','ct_a1','class_teacher','str_a1');
  perform tests.mk_role('school_a','ct_a2','class_teacher','str_a2');
  perform tests.mk_role('school_a','st_a1','subject_teacher','str_a1','subj_math');
  perform tests.mk_role('school_a','st_a2','subject_teacher','str_a2','subj_math');
  perform tests.mk_role('school_a','store_a','storekeeper');
  perform tests.mk_role('school_a','multi_a','senior_discipline');                          -- senior and class teacher of stream C
  perform tests.mk_role('school_a','multi_a','class_teacher','str_a3');
  perform tests.mk_role('school_a','duty_a','subject_teacher','str_a2','subj_math');        -- a teacher who is also on the duty roster
  perform tests.mk_role('school_a','plain_a','storekeeper');
  perform tests.mk_role('school_a','pw_user','class_teacher','str_a2');
  perform tests.mk_role('school_b','admin_b','school_admin');
  perform tests.mk_role('school_b','ct_b1','class_teacher','str_b1');
  perform tests.mk_role('school_b','senior_b','senior_discipline');
  insert into public.duty_roster (school_id, membership_id, starts_on, ends_on) values (sa, tests.id('m_duty_a'), t - 1, t + 1);
  insert into public.platform_admins (profile_id) values (tests.id('padmin'));
  update public.profiles set must_change_password = true, temp_expires_at = now() + interval '2 days' where id = tests.id('pw_user');

  -- timetable: six periods, slots on the weekday of the latest school day
  for i in 1..8 loop
    insert into public.periods (school_id, period_no, label, starts_at, ends_at)
    values (sa, i, 'P' || i, make_time(7 + i, 0, 0), make_time(7 + i, 40, 0)) returning id into pid;
    perform tests.keep('period_' || i, pid);
  end loop;
  perform tests.mk_slot('slot1','str_a1','subj_math','st_a1','period_1');
  perform tests.mk_slot('slot2','str_a2','subj_phys','chief_a','period_2');
  perform tests.mk_slot('slot3','str_a1','subj_math','st_a1','period_3');
  perform tests.mk_slot('slot4','str_a1','subj_math','st_a1','period_4');
  perform tests.mk_slot('slot5','str_a1','subj_math','st_a1','period_5');
  perform tests.mk_slot('slot6','str_a1','subj_math','st_a1','period_6');
  perform tests.mk_slot('slot7','str_a1','subj_math','st_a1','period_7');
  perform tests.mk_slot('slot8','str_a1','subj_math','st_a1','period_8');
end $$;

select tests.mk_student('school_a', 'A1-01', 'Asha Juma ZZMARKER', 'F', 'str_a1', 'year_a');
select tests.mk_student('school_a', 'A1-02', 'Baraka Omari', 'M', 'str_a1', 'year_a');
select tests.mk_student('school_a', 'A1-03', 'Catherine Mwita', 'F', 'str_a1', 'year_a');
select tests.mk_student('school_a', 'A1-04', 'Daudi Said', 'M', 'str_a1', 'year_a');
select tests.mk_student('school_a', 'A2-01', 'Elia Mushi', 'M', 'str_a2', 'year_a');
select tests.mk_student('school_a', 'A2-02', 'Farida Ally', 'F', 'str_a2', 'year_a');
select tests.mk_student('school_a', 'A2-03', 'Gaudensia Peter', 'F', 'str_a2', 'year_a');
select tests.mk_student('school_a', 'A3-01', 'Hamisi Bakari', 'M', 'str_a3', 'year_a');
select tests.mk_student('school_a', 'A3-02', 'Irene Kessy', 'F', 'str_a3', 'year_a');
select tests.mk_student('school_b', 'B1-01', 'Juma Bravo', 'M', 'str_b1', 'year_b');
select tests.mk_student('school_b', 'B1-02', 'Kemi Bravo', 'F', 'str_b1', 'year_b');

-- a second school: rows in B for the tenant sweep
insert into public.holidays (school_id, on_date, name) values (tests.id('school_b'), current_date + 400, 'B holiday');
insert into public.announcements (school_id, author_membership_id, title, body)
values (tests.id('school_b'), tests.id('m_admin_b'), 'Beta notice', 'Only for Beta');
select tests.pass('T0 fixtures built: 2 schools, 21 people, 11 students, 8 slots');

-- =============================================================================
-- T1. Structure self-checks (owner)
-- =============================================================================
reset role;
select tests.is_true('T1.1 every public table has RLS enabled and forced',
  not exists (select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
              where n.nspname = 'public' and c.relkind in ('r','p') and not (c.relrowsecurity and c.relforcerowsecurity)));
select tests.is_true('T1.2 every table with school_id has a restrictive tenant floor for all four commands',
  not exists (select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
              where n.nspname = 'public' and c.relkind in ('r','p') and not c.relispartition and c.relname <> 'audit_log'
                and exists (select 1 from pg_attribute a where a.attrelid = c.oid and a.attname = 'school_id' and not a.attisdropped)
                and (select count(*) from pg_policy p where p.polrelid = c.oid and not p.polpermissive and p.polname like 'tenant_floor_%') <> 4));
select tests.is_true('T1.3 no policy uses FOR ALL', not exists (select 1 from pg_policy p where p.polcmd = '*'));
select tests.is_true('T1.4 no policy applies to anon or public on school tables',
  not exists (select 1 from pg_policy p join pg_class c on c.oid = p.polrelid join pg_namespace n on n.oid = c.relnamespace
              where n.nspname = 'public' and (p.polroles = '{0}' or p.polroles @> array[(select oid from pg_roles where rolname = 'anon')])));
select tests.is_true('T1.5 all views are security_invoker',
  not exists (select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
              where n.nspname = 'public' and c.relkind = 'v' and not coalesce('security_invoker=true' = any (c.reloptions), false)));
select tests.is_true('T1.6 every SECURITY DEFINER function has a fixed search_path',
  not exists (select 1 from pg_proc p where p.pronamespace in ('public'::regnamespace, 'private'::regnamespace) and p.prosecdef
              and not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c where c like 'search_path=%')));
select tests.is_true('T1.7 the search_path of every definer function is empty',
  not exists (select 1 from pg_proc p where p.pronamespace in ('public'::regnamespace, 'private'::regnamespace) and p.prosecdef
              and not ('search_path=""' = any (p.proconfig) or 'search_path=' = any (p.proconfig))));
select tests.is_true('T1.8 no function in public or private is executable by PUBLIC or anon',
  not exists (select 1 from pg_proc p, aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) a
              where p.pronamespace in ('public'::regnamespace, 'private'::regnamespace)
                and (a.grantee = 0 or a.grantee = (select oid from pg_roles where rolname = 'anon')) and a.privilege_type = 'EXECUTE'));
select tests.is_true('T1.9 no definer function takes a user or profile id argument (identity is auth.uid())',
  not exists (select 1 from pg_proc p where p.pronamespace in ('public'::regnamespace, 'private'::regnamespace) and p.prosecdef
              and exists (select 1 from unnest(coalesce(p.proargnames, '{}')) a where a ~ '(user|profile|actor)_?id')
              and p.proname not in ('create_school')));
select tests.is_true('T1.10 internal functions are not executable by authenticated',
  not has_function_privilege('authenticated', 'private.audit_write(uuid,text,text,uuid,jsonb,uuid)', 'execute')
  and not has_function_privilege('authenticated', 'private.idem_begin(uuid,uuid,text,text)', 'execute')
  and not has_function_privilege('authenticated', 'private.archive_attendance_before(uuid,date,boolean)', 'execute')
  and not has_function_privilege('authenticated', 'private.review_gate(uuid,review_record_type,uuid[],timestamptz,review_decision,text)', 'execute'));
select tests.is_true('T1.11 authenticated has no DELETE privilege on any table',
  not exists (select 1 from information_schema.role_table_grants g where g.grantee = 'authenticated' and g.table_schema = 'public' and g.privilege_type = 'DELETE'));
select tests.is_true('T1.12 anon has no privilege on any public table',
  not exists (select 1 from information_schema.role_table_grants g where g.grantee = 'anon' and g.table_schema = 'public'));
select tests.is_true('T1.13 audit partitions are locked for users',
  not exists (select 1 from pg_class c join pg_namespace n on n.oid = c.relnamespace
              where n.nspname = 'public' and c.relispartition and c.relkind = 'r'
                and (has_table_privilege('authenticated', c.oid, 'select') or not c.relrowsecurity)));

select tests.is_true('T1.14 authenticated can execute exactly the allow-listed helpers in schema private (no more, no fewer)',
  (select array_agg(p.proname::text order by p.proname) from pg_proc p
    where p.pronamespace = 'private'::regnamespace and has_function_privilege('authenticated', p.oid, 'execute'))
  = (select array_agg(x order by x) from unnest(array['my_school_ids','readable_school_ids','my_membership','has_role','has_any_role','is_on_duty',
      'is_platform_admin','aal_is2','my_stream_ids','is_class_teacher_of','student_in_my_streams','student_in_my_class','can_read_document',
      'document_visible','has_support_grant','mode_allows_entry','my_school_today','can_review_now','is_discipline_master',
      'can_read_teaching_object','can_upload_teaching_object','is_my_tmp_object','is_my_export_object']) x));
select tests.is_true('T1.15 helpers that take any school id without checking the caller are closed (finding 5)',
  not has_function_privilege('authenticated', 'private.roll_on(uuid,uuid,date)', 'execute')
  and not has_function_privilege('authenticated', 'private.school_today(uuid)', 'execute')
  and not has_function_privilege('authenticated', 'private.is_school_day(uuid,date)', 'execute')
  and not has_function_privilege('authenticated', 'private.school_deadline(uuid,timestamptz,integer)', 'execute')
  and not has_function_privilege('authenticated', 'private.role_holders(uuid,app_role)', 'execute')
  and not has_function_privilege('authenticated', 'private.review_eligibility(uuid,review_record_type,uuid[],timestamptz,timestamptz)', 'execute'));
select tests.is_true('T1.16 anon has no usage on schema private and no function anywhere',
  not has_schema_privilege('anon', 'private', 'usage') and not has_schema_privilege('public', 'private', 'usage'));
-- The lint of section 22 must catch a function that a platform default made executable by anon (finding 6). The Supabase
-- default is simulated here, the stub has none. The same query as in section 22 is run against the probe.
alter default privileges in schema public grant execute on functions to anon;
create function public.zz_lint_probe() returns int language sql as $$ select 1 $$;
select tests.is_true('T1.17 a function created under a schema default for anon is found by the function lint',
  exists (select 1 from pg_proc p where p.pronamespace in ('public'::regnamespace, 'private'::regnamespace) and p.proname = 'zz_lint_probe'
          and has_function_privilege('anon', p.oid, 'execute')));
drop function public.zz_lint_probe();
alter default privileges in schema public revoke execute on functions from anon;
select tests.is_true('T1.18 after the migration no schema default grants function execute to anon or authenticated (trivially true on the stub, meaningful on Supabase)',
  not exists (select 1 from pg_default_acl d, aclexplode(d.defaclacl) a
              where d.defaclobjtype = 'f' and d.defaclnamespace in ('public'::regnamespace, 'private'::regnamespace)
                and a.grantee in (select oid from pg_roles where rolname in ('anon','authenticated'))));

-- =============================================================================
-- T2. Tenant isolation: school A cannot read or write school B
-- =============================================================================
-- Every table with a school_id, read as six personas. This also executes every policy expression.
select tests.act('admin_a', 'aal2');
do $$
declare t text; p text; n bigint; total bigint := 0;
begin
  foreach p in array array['admin_a','head_a','deputy_a','senior_a','ct_a1','st_a1','store_a'] loop
    perform tests.act(p, 'aal2');
    for t in select c.relname from pg_class c join pg_namespace ns on ns.oid = c.relnamespace
             where ns.nspname = 'public' and c.relkind in ('r','p') and not c.relispartition
               and c.relname not in ('client_requests','notification_outbox','recovery_codes')
               and exists (select 1 from pg_attribute a where a.attrelid = c.oid and a.attname = 'school_id' and not a.attisdropped)
    loop
      execute format('select count(*) from public.%I where school_id = %L', t, tests.id('school_b')) into n;
      if n <> 0 then raise exception 'TEST FAILED: % sees % rows of school B in %', p, n, t; end if;
      total := total + 1;
    end loop;
  end loop;
  perform tests.pass('T2.1 seven personas of school A read zero rows of school B in every school table (' || total || ' table reads)');
end $$;
select tests.act('admin_a', 'aal2');
select tests.rows('T2.2 admin A sees school A but not school B in schools', 'select 1 from public.schools', 1);
select tests.rows('T2.3 admin A sees no student of school B', $q$select 1 from public.students where admission_no like 'B1-%'$q$, 0);
select tests.rows('T2.3b admin A sees school A students', 'select 1 from public.students', 9);
select tests.err('T2.4 admin A cannot insert a stream into school B',
  format($q$insert into public.streams (school_id, level_id, academic_year_id, name) values (%L, gen_random_uuid(), %L, 'Z')$q$, tests.id('school_b'), tests.id('year_b')),
  'row-level security');
select tests.err('T2.5 admin A cannot insert a student with the school B id',
  format($q$insert into public.students (school_id, admission_no, first_name, last_name, sex) values (%L, 'X-1', 'Intruder', 'Test', 'M')$q$, tests.id('school_b')),
  'row-level security');
select tests.affected('T2.6 admin A cannot update a row of school B', format($q$update public.holidays set name = 'hacked' where school_id = %L$q$, tests.id('school_b')), 0);
select tests.err('T2.7 admin A cannot move an own row to school B',
  format($q$update public.holidays set school_id = %L$q$, tests.id('school_b')), 'permission denied');
select tests.act('ct_b1');
select tests.rows('T2.8 class teacher B sees only the roll of the own stream', 'select 1 from public.students', 2);
select tests.rows('T2.9 user of school B reads no student of school A', $q$select 1 from public.students where admission_no like 'A%'$q$, 0);
select tests.rows('T2.9b user of school B reads no timetable row of school A', 'select 1 from public.timetable_slots', 0);

reset role;
-- composite foreign keys: a child cannot point at a parent of another school (constraint layer, even as owner)
select tests.err('T2.10 enrolment of school A cannot use a stream of school B',
  format($q$insert into public.enrolments (school_id, student_id, stream_id, academic_year_id, valid_from, valid_to)
            values (%L, %L, %L, %L, current_date - 500, current_date - 400)$q$, tests.id('school_a'), tests.id('A1-01'), tests.id('str_b1'), tests.id('year_b')),
  'violates foreign key');
-- the validation trigger would answer first, so it is switched off for this one constraint test
alter table public.attendance_marks disable trigger attendance_marks_validate;
select tests.err('T2.11 attendance mark of school A cannot use a student of school B',
  format($q$insert into public.attendance_marks (school_id, session_id, revision_no, student_id)
            values (%L, %L, 1, %L)$q$, tests.id('school_a'), gen_random_uuid(), tests.id('B1-01')),
  'violates foreign key');
alter table public.attendance_marks enable trigger attendance_marks_validate;
select tests.err('T2.12 a membership of school A cannot hold a role assignment with a stream of school B',
  format($q$insert into public.role_assignments (school_id, membership_id, role, scope_kind, stream_id, valid_from)
            values (%L, %L, 'class_teacher', 'stream', %L, current_date)$q$, tests.id('school_a'), tests.id('m_plain_a'), tests.id('str_b1')),
  'violates foreign key');

-- anon
select tests.act('ct_b1');
select tests.err('T2.9c a school B user cannot ask school A for its roll (private.roll_on is closed)',
  format($q$select * from private.roll_on(%L, %L, current_date)$q$, tests.id('school_a'), tests.id('str_a1')), 'permission denied');
select tests.err('T2.9d nor for the school calendar of school A', format($q$select private.is_school_day(%L, current_date)$q$, tests.id('school_a')), 'permission denied');
select tests.rows('T2.9e the guarded today helper answers nothing for a foreign school', format($q$select 1 from (select private.my_school_today(%L) d) x where d is not null$q$, tests.id('school_a')), 0);
select tests.rows('T2.9f and can_review_now is false for a foreign school', format($q$select 1 from (select private.can_review_now(%L, 'attendance', '{}', now()) b) x where b$q$, tests.id('school_a')), 0);
select tests.act_anon();
select tests.err('T2.13 anon cannot read schools', 'select 1 from public.schools', 'permission denied');
select tests.err('T2.14 anon cannot call a workflow function',
  format($q$select public.open_attendance(gen_random_uuid(), %L, current_date)$q$, tests.id('str_a1')), 'permission denied');
select tests.err('T2.15 anon cannot call a private helper', 'select private.my_school_ids()', 'permission denied');
reset role;

-- =============================================================================
-- T3. Attendance: stream scope, derived totals, review, revisions
-- =============================================================================
select tests.act('ct_a1');
select tests.jfield('T3.1 class teacher opens the form for the own stream: four marks',
  format($q$select public.open_attendance(%L, %L, %L)$q$, gen_random_uuid(), tests.id('str_a1'), tests.d(0)), 'marks', '4');
select tests.keep('sess_a1', (select id from public.attendance_sessions where stream_id = tests.id('str_a1') and day = tests.d(0)));
select tests.err('T3.2 class teacher cannot open another stream of the same school',
  format($q$select public.open_attendance(%L, %L, %L)$q$, gen_random_uuid(), tests.id('str_a2'), tests.d(0)), 'not_allowed');
select tests.err('T3.3 class teacher of school A cannot open a stream of school B',
  format($q$select public.open_attendance(%L, %L, %L)$q$, gen_random_uuid(), tests.id('str_b1'), tests.d(0)), 'not_allowed');
select tests.err('T3.4 class teacher cannot insert a session directly (status only by function)',
  format($q$insert into public.attendance_sessions (school_id, stream_id, day, entered_by_membership_id) values (%L, %L, %L, %L)$q$,
         tests.id('school_a'), tests.id('str_a1'), tests.d(1), tests.id('m_ct_a1')), 'permission denied');
select tests.err('T3.5 class teacher cannot set the session status',
  format($q$update public.attendance_sessions set status = 'approved' where id = %L$q$, tests.id('sess_a1')), 'permission denied');
select tests.err('T3.6 a school day in the future is refused',
  format($q$select public.open_attendance(%L, %L, %L)$q$, gen_random_uuid(), tests.id('str_a1'), tests.d(0) + 7), 'future_day');
select tests.err('T3.7 a weekend day is refused',
  format($q$select public.open_attendance(%L, %L, %L)$q$, gen_random_uuid(), tests.id('str_a1'), tests.weekend()), 'not_a_school_day');
select tests.err('T3.8 a day older than the back-date limit is refused',
  format($q$select public.open_attendance(%L, %L, %L)$q$, gen_random_uuid(), tests.id('str_a1'), tests.d(10)), 'backdate_limit');

-- marks: present by default, teacher changes two
select tests.affected('T3.9 teacher marks one student truant and one sick',
  format($q$update public.attendance_marks set status = case when student_id = %L then 'truant'::public.attendance_status else 'sick'::public.attendance_status end
            where session_id = %L and student_id in (%L, %L)$q$, tests.id('A1-02'), tests.id('sess_a1'), tests.id('A1-02'), tests.id('A1-03')), 2);
select tests.jfield('T3.10 totals are counted from marks, per sex: girls enrolled 2 present 1',
  format($q$select to_jsonb(c) from public.attendance_counts c where session_id = %L and sex = 'F'$q$, tests.id('sess_a1')), 'present', '1');
select tests.jfield('T3.11 totals per sex: boys enrolled 2, truant 1',
  format($q$select to_jsonb(c) from public.attendance_counts c where session_id = %L and sex = 'M'$q$, tests.id('sess_a1')), 'truant', '1');
select tests.is_true('T3.12 enrolled equals present plus truant plus permitted plus sick for every sex',
  (select bool_and(enrolled = present + truant + permitted + sick) from public.attendance_counts where session_id = tests.id('sess_a1')));
select tests.rows('T3.13 the absentee list shows exactly the two non-present students', format($q$select 1 from public.attendance_absentees where session_id = %L$q$, tests.id('sess_a1')), 2);
select tests.err('T3.14 teacher cannot store typed totals',
  format($q$insert into public.attendance_summaries (school_id, session_id, sex, stream_id, day, revision_no, enrolled, present, truant, permitted, sick)
            values (%L, %L, 'F', %L, %L, 1, 2, 2, 0, 0, 0)$q$, tests.id('school_a'), tests.id('sess_a1'), tests.id('str_a1'), tests.d(0)), 'permission denied');
select tests.err('T3.15 teacher cannot delete a mark',
  format($q$delete from public.attendance_marks where session_id = %L$q$, tests.id('sess_a1')), 'permission denied');
select tests.err('T3.16 an invalid status is rejected', format($q$update public.attendance_marks set status = 'late' where session_id = %L$q$, tests.id('sess_a1')), 'invalid input value');
reset role;
select tests.err('T3.17 a mark for a student who is not on the roll is rejected',
  format($q$insert into public.attendance_marks (school_id, session_id, revision_no, student_id) values (%L, %L, 1, %L)$q$,
         tests.id('school_a'), tests.id('sess_a1'), tests.id('A2-01')), 'student_not_on_roll');
select tests.err('T3.18 a mark for an unknown revision is rejected',
  format($q$insert into public.attendance_marks (school_id, session_id, revision_no, student_id) values (%L, %L, 5, %L)$q$,
         tests.id('school_a'), tests.id('sess_a1'), tests.id('A1-01')), 'unknown_revision');
select tests.err('T3.19 stored summaries must add up (check constraint)',
  format($q$insert into public.attendance_summaries (school_id, session_id, sex, stream_id, day, revision_no, enrolled, present, truant, permitted, sick)
            values (%L, %L, 'F', %L, %L, 1, 30, 29, 0, 0, 0)$q$, tests.id('school_a'), tests.id('sess_a1'), tests.id('str_a1'), tests.d(0)), 'violates check constraint');

-- another teacher, another stream
select tests.act('ct_a2');
select tests.keep('sess_a2', (public.open_attendance(gen_random_uuid(), tests.id('str_a2'), tests.d(0)) ->> 'session_id')::uuid);
select tests.rows('T3.20 class teacher of B sees only the own session', 'select 1 from public.attendance_sessions', 1);
select tests.affected('T3.21 class teacher of stream B cannot change marks of stream A',
  format($q$update public.attendance_marks set status = 'truant' where session_id = %L$q$, tests.id('sess_a1')), 0);
select tests.rows('T3.22 class teacher of stream B cannot read names of stream A', format($q$select 1 from public.attendance_marks where session_id = %L$q$, tests.id('sess_a1')), 0);
select tests.rows('T3.23 class teacher of stream B cannot read students of stream A', $q$select 1 from public.students where admission_no like 'A1-%'$q$, 0);
reset role;
-- an incomplete set of marks cannot be submitted (owner removes one mark to simulate a gap)
delete from public.attendance_marks where session_id = tests.id('sess_a2') and student_id = tests.id('A2-03');
select tests.act('ct_a2');
select tests.err('T3.24 submit with a missing student is rejected',
  format($q$select public.submit_attendance(%L, %L)$q$, gen_random_uuid(), tests.id('sess_a2')), 'marks_do_not_match_roll');
select tests.jfield('T3.25 re-opening restores the missing student', format($q$select public.open_attendance(%L, %L, %L)$q$, gen_random_uuid(), tests.id('str_a2'), tests.d(0)), 'marks', '3');
select tests.act('st_a1');
select tests.err('T3.26 a subject teacher cannot open attendance', format($q$select public.open_attendance(%L, %L, %L)$q$, gen_random_uuid(), tests.id('str_a1'), tests.d(0)), 'not_allowed');
select tests.rows('T3.27 a subject teacher reads no attendance marks', 'select 1 from public.attendance_marks', 0);
select tests.rows('T3.28 a subject teacher reads names of the own stream only', 'select 1 from public.students', 4);

-- =============================================================================
-- T4. Student attendance review: wrong roles, no self-review, head sees approved only, idempotency
-- =============================================================================
reset role;
select tests.act('ct_a1');
select tests.jfield('T4.1 class teacher submits attendance', format($q$select public.submit_attendance(%L, %L)$q$, 'aaaaaaaa-0000-0000-0000-000000000001', tests.id('sess_a1')), 'status', 'submitted');
select tests.jfield('T4.2 the same request id replays the stored response (idempotent)',
  format($q$select public.submit_attendance(%L, %L)$q$, 'aaaaaaaa-0000-0000-0000-000000000001', tests.id('sess_a1')), 'submission_no', '1');
select tests.err('T4.3 the same request id used for other content is refused',
  format($q$select public.open_attendance(%L, %L, %L)$q$, 'aaaaaaaa-0000-0000-0000-000000000001', tests.id('str_a1'), tests.d(1)), 'idempotency_conflict');
select tests.err('T4.4 a new request id on a submitted session is an invalid state',
  format($q$select public.submit_attendance(%L, %L)$q$, gen_random_uuid(), tests.id('sess_a1')), 'invalid_state');
select tests.affected('T4.5 marks are frozen once submitted', format($q$update public.attendance_marks set status = 'present' where session_id = %L$q$, tests.id('sess_a1')), 0);
reset role;
select tests.is_true('T4.6 exactly one submit audit row exists although the request was sent twice',
  (select count(*) from public.audit_log where event = 'attendance.submitted' and entity_id = tests.id('sess_a1')) = 1);

-- wrong role cannot approve
select tests.act('st_a1');
select tests.err('T4.7 a subject teacher cannot approve attendance', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a1')), 'not_a_reviewer');
select tests.act('ct_a2');
select tests.err('T4.8 a class teacher of another stream cannot approve', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a1')), 'not_a_reviewer');
select tests.act('chief_a');
select tests.err('T4.9 the chief academic master does not review attendance', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a1')), 'not_a_reviewer');
select tests.act('admin_a', 'aal2');
select tests.err('T4.10 the school administrator does not review attendance', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a1')), 'not_a_reviewer');
select tests.act('ct_b1');
select tests.err('T4.11 a teacher of school B cannot review a session of school A', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a1')), 'not_allowed');
select tests.act('senior_b');
select tests.err('T4.12 a senior discipline master of school B cannot review a session of school A', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a1')), 'not_allowed');

-- fallback levels are closed while level 1 is available and the SLA has not passed
select tests.act('asstdisc_a');
select tests.err('T4.13 level 2 is not yet eligible', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a1')), 'not_yet_eligible');
select tests.act('deputy_a');
select tests.err('T4.14 level 3 is not yet eligible', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a1')), 'not_yet_eligible');
select tests.affected('T4.15 a reviewer has no update path on marks', format($q$update public.attendance_marks set status = 'present' where session_id = %L$q$, tests.id('sess_a1')), 0);
select tests.err('T4.16 a reviewer cannot write the status column', format($q$update public.attendance_sessions set status = 'approved' where id = %L$q$, tests.id('sess_a1')), 'permission denied');
select tests.act('head_a');
select tests.err('T4.17 the head teacher is level 4 and not eligible yet', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a1')), 'not_yet_eligible');
select tests.rows('T4.18 the head sees the pending session row (status only)', format($q$select 1 from public.attendance_sessions where id = %L$q$, tests.id('sess_a1')), 1);
select tests.rows('T4.19 the head sees no marks of a pending session', format($q$select 1 from public.attendance_marks where session_id = %L$q$, tests.id('sess_a1')), 0);
select tests.rows('T4.20 the head sees no counts of a pending session', format($q$select 1 from public.attendance_counts where session_id = %L$q$, tests.id('sess_a1')), 0);
select tests.rows('T4.21 the head sees no stored summary of a pending session', format($q$select 1 from public.attendance_summaries where session_id = %L$q$, tests.id('sess_a1')), 0);
select tests.act('store_a');
select tests.rows('T4.22 the storekeeper sees no attendance session', 'select 1 from public.attendance_sessions', 0);

-- the reviewer approves. The stale expectation and second reviewer both lose.
select tests.act('senior_a');
select tests.err('T4.23 returning without a reason is refused', format($q$select public.review_attendance(%L, %L, 'return', '  short', 1)$q$, gen_random_uuid(), tests.id('sess_a1')), 'reason_required');
select tests.err('T4.24 a stale expected submission number is refused', format($q$select public.review_attendance(%L, %L, 'approve', null, 7)$q$, gen_random_uuid(), tests.id('sess_a1')), 'already_reviewed');
select tests.jfield('T4.25 the senior discipline master approves at level 1', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a1')), 'status', 'approved');
select tests.err('T4.26 a second reviewer gets "already reviewed" (compare and set)', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a1')), 'already_reviewed');
select tests.rows('T4.27 approval stored one summary row per sex', format($q$select 1 from public.attendance_summaries where session_id = %L$q$, tests.id('sess_a1')), 2);
select tests.act('head_a');
select tests.rows('T4.28 after approval the head sees the approved marks', format($q$select 1 from public.attendance_marks where session_id = %L$q$, tests.id('sess_a1')), 4);
select tests.jfield('T4.29 the head sees approved totals: 2 boys, 1 truant',
  format($q$select to_jsonb(c) from public.attendance_counts c where session_id = %L and sex = 'M'$q$, tests.id('sess_a1')), 'truant', '1');
select tests.act('chief_a');
select tests.rows('T4.30 the chief academic master sees approved counts but no names', format($q$select 1 from public.attendance_summaries where session_id = %L$q$, tests.id('sess_a1')), 2);
select tests.rows('T4.31 the chief academic master sees no absentee names', format($q$select 1 from public.attendance_absentees where session_id = %L$q$, tests.id('sess_a1')), 0);
reset role;
select tests.is_true('T4.32 the review event records level 1 and basis normal',
  exists (select 1 from public.review_events where record_id = tests.id('sess_a1') and level = 1 and basis = 'normal' and decision = 'approve'));
select tests.is_true('T4.33 the audit row records the level and the basis but no name',
  exists (select 1 from public.audit_log where event = 'attendance.approved' and entity_id = tests.id('sess_a1')
          and detail ->> 'level' = '1' and detail ->> 'basis' = 'normal'));

-- return and resubmit on stream B, with a reason (business history) that must not reach audit
select tests.act('senior_a');
select tests.err('T4.34 return with an own-stream teacher is impossible before submit', format($q$select public.review_attendance(%L, %L, 'return', 'Please check again ZZREASONMARK', 1)$q$, gen_random_uuid(), tests.id('sess_a2')), 'already_reviewed');
select tests.act('ct_a2');
select tests.jfield('T4.35 stream B is submitted', format($q$select public.submit_attendance(%L, %L)$q$, gen_random_uuid(), tests.id('sess_a2')), 'submission_no', '1');
select tests.act('senior_a');
select tests.jfield('T4.36 the reviewer returns with a reason', format($q$select public.review_attendance(%L, %L, 'return', 'Please check again ZZREASONMARK', 1)$q$, gen_random_uuid(), tests.id('sess_a2')), 'status', 'returned');
select tests.act('ct_a2');
select tests.affected('T4.37 the teacher corrects a mark on the returned record', format($q$update public.attendance_marks set status = 'permitted' where session_id = %L and student_id = %L$q$, tests.id('sess_a2'), tests.id('A2-01')), 1);
select tests.jfield('T4.38 resubmission increments the submission number', format($q$select public.submit_attendance(%L, %L)$q$, gen_random_uuid(), tests.id('sess_a2')), 'submission_no', '2');
select tests.act('senior_a');
select tests.err('T4.39 a reviewer holding the old submission number loses', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a2')), 'already_reviewed');
select tests.jfield('T4.40 approval of the resubmission', format($q$select public.review_attendance(%L, %L, 'approve', null, 2)$q$, gen_random_uuid(), tests.id('sess_a2')), 'status', 'approved');

-- =============================================================================
-- T5. Revisions of approved attendance (BR-009)
-- =============================================================================
select tests.act('ct_a1');
select tests.err('T5.1 a correction needs a reason', format($q$select public.request_attendance_revision(%L, %L, 'no', '[]'::jsonb)$q$, gen_random_uuid(), tests.id('sess_a1')), 'reason_required');
select tests.err('T5.2 a correction must cover the whole roll',
  format($q$select public.request_attendance_revision(%L, %L, 'Baraka was sick not truant', jsonb_build_array(jsonb_build_object('student_id', %L, 'status', 'sick')))$q$,
         gen_random_uuid(), tests.id('sess_a1'), tests.id('A1-02')), 'marks_do_not_match_roll');
select tests.err('T5.3 a correction cannot name a student of another stream',
  format($q$select public.request_attendance_revision(%L, %L, 'Baraka was sick not truant', jsonb_build_array(
     jsonb_build_object('student_id', %L, 'status', 'present'), jsonb_build_object('student_id', %L, 'status', 'sick'),
     jsonb_build_object('student_id', %L, 'status', 'sick'), jsonb_build_object('student_id', %L, 'status', 'present')))$q$,
         gen_random_uuid(), tests.id('sess_a1'), tests.id('A1-01'), tests.id('A1-02'), tests.id('A1-03'), tests.id('A2-01')), 'marks_do_not_match_roll');
select tests.jfield('T5.4 a valid correction moves the session to revising',
  format($q$select public.request_attendance_revision(%L, %L, 'Baraka was sick not truant', jsonb_build_array(
     jsonb_build_object('student_id', %L, 'status', 'present'), jsonb_build_object('student_id', %L, 'status', 'sick'),
     jsonb_build_object('student_id', %L, 'status', 'sick'), jsonb_build_object('student_id', %L, 'status', 'present')))$q$,
         gen_random_uuid(), tests.id('sess_a1'), tests.id('A1-01'), tests.id('A1-02'), tests.id('A1-03'), tests.id('A1-04')), 'status', 'revising');
select tests.act('head_a');
select tests.jfield('T5.5 while the revision waits the head still sees the approved figures (1 truant)',
  format($q$select to_jsonb(c) from public.attendance_counts c where session_id = %L and sex = 'M' and is_effective$q$, tests.id('sess_a1')), 'truant', '1');
select tests.rows('T5.6 the head does not see the pending revision marks', format($q$select 1 from public.attendance_marks where session_id = %L and revision_no = 2$q$, tests.id('sess_a1')), 0);
select tests.act('senior_a');
select tests.jfield('T5.7 the reviewer rejects the revision: approved figures stay in force',
  format($q$select public.review_attendance(%L, %L, 'return', 'Figures were right, keep them', 2)$q$, gen_random_uuid(), tests.id('sess_a1')), 'status', 'approved');
select tests.is_true('T5.8 approved summary is unchanged after rejection (1 truant boy)',
  (select truant from public.attendance_summaries where session_id = tests.id('sess_a1') and sex = 'M') = 1);
select tests.act('ct_a1');
select tests.jfield('T5.9 second correction', format($q$select public.request_attendance_revision(%L, %L, 'Baraka was sick not truant', jsonb_build_array(
     jsonb_build_object('student_id', %L, 'status', 'present'), jsonb_build_object('student_id', %L, 'status', 'sick'),
     jsonb_build_object('student_id', %L, 'status', 'sick'), jsonb_build_object('student_id', %L, 'status', 'present')))$q$,
         gen_random_uuid(), tests.id('sess_a1'), tests.id('A1-01'), tests.id('A1-02'), tests.id('A1-03'), tests.id('A1-04')), 'revision_no', '3');
select tests.act('senior_a');
select tests.jfield('T5.10 the reviewer approves the revision', format($q$select public.review_attendance(%L, %L, 'approve', null, 3)$q$, gen_random_uuid(), tests.id('sess_a1')), 'status', 'approved');
select tests.is_true('T5.11 the approved summary now shows 0 truant boys and 1 sick boy',
  (select truant = 0 and sick = 1 from public.attendance_summaries where session_id = tests.id('sess_a1') and sex = 'M'));
select tests.is_true('T5.12 every mark revision is kept (3 sets of 4 marks)',
  (select count(*) from public.attendance_marks where session_id = tests.id('sess_a1')) = 12);
select tests.act('ct_a1');
select tests.jfield('T5.13 a third correction can be withdrawn by the teacher',
  format($q$select public.request_attendance_revision(%L, %L, 'Asha was late not absent', jsonb_build_array(
     jsonb_build_object('student_id', %L, 'status', 'present'), jsonb_build_object('student_id', %L, 'status', 'sick'),
     jsonb_build_object('student_id', %L, 'status', 'sick'), jsonb_build_object('student_id', %L, 'status', 'present')))$q$,
         gen_random_uuid(), tests.id('sess_a1'), tests.id('A1-01'), tests.id('A1-02'), tests.id('A1-03'), tests.id('A1-04')), 'status', 'revising');
select tests.jfield('T5.14 withdrawal returns to approved', format($q$select public.withdraw_attendance_revision(%L, %L)$q$, gen_random_uuid(), tests.id('sess_a1')), 'status', 'approved');

-- =============================================================================
-- T6. Fallback approvers (ADR-0003): exclusion, no self-review, delegation, timeout, override
-- =============================================================================
reset role;
select tests.act('multi_a');
select tests.keep('sess_a3_d0', (public.open_attendance(gen_random_uuid(), tests.id('str_a3'), tests.d(0)) ->> 'session_id')::uuid);
select tests.jfield('T6.1 a person who is senior and class teacher submits their own stream',
  format($q$select public.submit_attendance(%L, %L)$q$, gen_random_uuid(), tests.id('sess_a3_d0')), 'status', 'submitted');
select tests.err('T6.2 the same person cannot approve their own entry', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a3_d0')), 'no_self_review');
select tests.err('T6.3 nor return it', format($q$select public.review_attendance(%L, %L, 'return', 'I want to redo my own work', 1)$q$, gen_random_uuid(), tests.id('sess_a3_d0')), 'no_self_review');
select tests.act('asstdisc_a');
select tests.err('T6.4 level 2 stays closed: another senior holder exists', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a3_d0')), 'not_yet_eligible');
select tests.act('senior_a');
select tests.jfield('T6.5 the other senior discipline master approves', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a3_d0')), 'basis', 'normal');

-- delegation: the senior declares unavailability. The self-entering senior is excluded, so level 2 opens.
select tests.act('multi_a');
select tests.keep('sess_a3_d1', (public.open_attendance(gen_random_uuid(), tests.id('str_a3'), tests.d(1)) ->> 'session_id')::uuid);
select public.submit_attendance(gen_random_uuid(), tests.id('sess_a3_d1'));
select tests.act('senior_a');
insert into public.delegations (school_id, delegator_membership_id, delegate_membership_id, declared_by_membership_id, record_types, valid_from, valid_to)
select tests.id('school_a'), tests.id('m_senior_a'), null, tests.id('m_senior_a'), array['attendance']::public.review_record_type[], tests.today() - 3, tests.today() + 3;
select tests.err('T6.6 a reviewer who delegated away cannot act', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a3_d1')), 'not_a_reviewer');
select tests.act('deputy_a');
select tests.err('T6.7 level 3 stays closed while level 2 is staffed', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a3_d1')), 'not_yet_eligible');
select tests.act('asstdisc_a');
select tests.jfield('T6.8 level 2 approves by delegation', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a3_d1')), 'basis', 'delegation');
select tests.act('ct_a1');
select tests.err('T6.9 a class teacher cannot create a delegation for a senior',
  format($q$insert into public.delegations (school_id, delegator_membership_id, declared_by_membership_id, record_types, valid_from, valid_to)
            values (%L, %L, %L, array['attendance']::public.review_record_type[], %L, %L)$q$, tests.id('school_a'), tests.id('m_senior_a'), tests.id('m_ct_a1'), tests.d(0), tests.d(0)),
  'row-level security');
reset role;
delete from public.delegations;

-- Timeouts count SCHOOL hours (docs/02-requirements/state-machines.md section 5). The real clock and calendar are
-- unpredictable (night, weekend), so these integration tests use a submission 10 days back and a school override that
-- closes or opens each level. The defaults and the counting itself are tested in T18.
reset role;
update public.school_settings set sla_hours_override = '{"attendance":{"2":1,"3":3000,"4":6000}}' where school_id = tests.id('school_a');
select tests.act('ct_a2');
select tests.keep('sess_a2_d1', (public.open_attendance(gen_random_uuid(), tests.id('str_a2'), tests.d(1)) ->> 'session_id')::uuid);
select public.submit_attendance(gen_random_uuid(), tests.id('sess_a2_d1'));
reset role;
update public.attendance_sessions set submitted_at = now() - interval '10 days' where id = tests.id('sess_a2_d1');
select tests.act('deputy_a');
select tests.err('T6.10 level 2 is open but level 3 is still closed', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a2_d1')), 'not_yet_eligible');
select tests.act('senior_a');
select tests.jfield('T6.11 level 1 may always act', format($q$select public.review_attendance(%L, %L, 'return', 'Check the register again please', 1)$q$, gen_random_uuid(), tests.id('sess_a2_d1')), 'status', 'returned');
select tests.act('ct_a2');
select public.submit_attendance(gen_random_uuid(), tests.id('sess_a2_d1'));
reset role;
update public.attendance_sessions set submitted_at = now() - interval '10 days' where id = tests.id('sess_a2_d1');
select tests.act('asstdisc_a');
select tests.jfield('T6.12 level 2 approves by timeout', format($q$select public.review_attendance(%L, %L, 'approve', null, 2)$q$, gen_random_uuid(), tests.id('sess_a2_d1')), 'basis', 'timeout');

reset role;
update public.school_settings set sla_hours_override = '{"attendance":{"2":1,"3":1,"4":6000}}' where school_id = tests.id('school_a');
select tests.act('ct_a2');
select tests.keep('sess_a2_d2', (public.open_attendance(gen_random_uuid(), tests.id('str_a2'), tests.d(2)) ->> 'session_id')::uuid);
select public.submit_attendance(gen_random_uuid(), tests.id('sess_a2_d2'));
reset role;
update public.attendance_sessions set submitted_at = now() - interval '10 days' where id = tests.id('sess_a2_d2');
select tests.act('head_a');
select tests.err('T6.13 the head override is still closed while level 4 has not timed out', format($q$select public.review_attendance(%L, %L, 'approve', 'Emergency approval now', 1)$q$, gen_random_uuid(), tests.id('sess_a2_d2')), 'not_yet_eligible');
select tests.rows('T6.13a and the head reads no marks of the item yet (approved data only, AT-004)', format($q$select 1 from public.attendance_marks where session_id = %L$q$, tests.id('sess_a2_d2')), 0);
select tests.act('deputy_a');
select tests.jfield('T6.14 level 3 approves by timeout', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a2_d2')), 'level', '3');

reset role;
update public.school_settings set sla_hours_override = '{"attendance":{"2":1,"3":1,"4":1}}' where school_id = tests.id('school_a');
select tests.act('ct_a2');
select tests.keep('sess_a2_d3', (public.open_attendance(gen_random_uuid(), tests.id('str_a2'), tests.d(3)) ->> 'session_id')::uuid);
select public.submit_attendance(gen_random_uuid(), tests.id('sess_a2_d3'));
reset role;
update public.attendance_sessions set submitted_at = now() - interval '10 days' where id = tests.id('sess_a2_d3');
select tests.act('head_a');
select tests.rows('T6.15a the head reads the marks of the item it is asked to override (informed override, finding 1)', format($q$select 1 from public.attendance_marks where session_id = %L$q$, tests.id('sess_a2_d3')), 3);
select tests.rows('T6.15b and only the submitted set of marks', format($q$select 1 from public.attendance_marks where session_id = %L and revision_no <> 1$q$, tests.id('sess_a2_d3')), 0);
select tests.err('T6.15 the override needs a written comment', format($q$select public.review_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sess_a2_d3')), 'override_comment_required');
select tests.jfield('T6.16 the head approves as override', format($q$select public.review_attendance(%L, %L, 'approve', 'Approved by head, reviewers unavailable', 1)$q$, gen_random_uuid(), tests.id('sess_a2_d3')), 'basis', 'override');
reset role;
update public.school_settings set sla_hours_override = '{}' where school_id = tests.id('school_a');
select tests.is_true('T6.17 the override is flagged in review events and in the audit log',
  exists (select 1 from public.review_events where record_id = tests.id('sess_a2_d3') and basis = 'override' and level = 4)
  and exists (select 1 from public.audit_log where event = 'review.override' and entity_id = tests.id('sess_a2_d3')));

-- =============================================================================
-- T7. Lesson records: entry mode, teacher scope, review, revisions, fallback
-- =============================================================================
reset role;
select tests.act('st_a1');
select tests.ok('T7.1 a subject teacher keys the own lesson (mode both)', $q$select tests.mk_lesson('lr1', 'slot1', 0, 'st_a1', 'taught', 'math')$q$);
select tests.act('st_a2');
select tests.err('T7.2 a subject teacher of another stream cannot key a lesson of someone else',
  $q$select tests.mk_lesson('lr_x', 'slot3', 0, 'st_a1', 'taught', 'math')$q$, 'row-level security');
select tests.act('ct_a1');
select tests.err('T7.3 a class teacher cannot key a lesson record', $q$select tests.mk_lesson('lr_x', 'slot3', 0, 'st_a1', 'taught', 'math')$q$, 'row-level security');
select tests.act('asstacad_a');
select tests.ok('T7.4 the assistant academic master keys a not-taught lesson on behalf of the teacher',
  $q$select tests.mk_lesson('lr3', 'slot3', 0, 'st_a1', 'not_taught', null, 'teacher_absent', 'Teacher was away')$q$);
select tests.err('T7.5 the teacher must be the timetabled teacher of the slot', $q$select tests.mk_lesson('lr_x', 'slot4', 0, 'st_a2', 'taught', 'math')$q$, 'teacher_not_in_slot');
select tests.err('T7.6 a topic must belong to the subject of the slot', $q$select tests.mk_lesson('lr_x', 'slot4', 0, 'st_a1', 'taught', 'phys')$q$, 'topic_not_in_subject');
select tests.act('st_a1');
select tests.err('T7.7 a lesson older than the back-date limit is refused', $q$select tests.mk_lesson('lr_x', 'slot1', 5, 'st_a1', 'taught', 'math')$q$, 'backdate_limit');
reset role;
update public.school_settings set lesson_entry_mode = 'teacher_self' where school_id = tests.id('school_a');
select tests.act('asstacad_a');
select tests.err('T7.8 mode teacher_self: the academic office may not key', $q$select tests.mk_lesson('lr_x', 'slot5', 0, 'st_a1', 'taught', 'math')$q$, 'row-level security');
select tests.act('st_a1');
select tests.ok('T7.9 mode teacher_self: the teacher may key', $q$select tests.mk_lesson('lr5', 'slot5', 0, 'st_a1', 'taught', 'math')$q$);
reset role;
update public.school_settings set lesson_entry_mode = 'academic_office' where school_id = tests.id('school_a');
select tests.act('st_a1');
select tests.err('T7.10 mode academic_office: the teacher may not key', $q$select tests.mk_lesson('lr_x', 'slot6', 0, 'st_a1', 'taught', 'math')$q$, 'row-level security');
reset role;
update public.school_settings set lesson_entry_mode = 'both' where school_id = tests.id('school_a');
select tests.is_true('T7.11 settings changes are audited with field names only',
  exists (select 1 from public.audit_log where event = 'school.settings_changed' and detail -> 'fields' ? 'lesson_entry_mode'));

select tests.act('st_a1');
select tests.ok('T7.12 a taught record without a topic can be drafted', $q$select tests.mk_lesson('lr6', 'slot6', 0, 'st_a1', 'taught')$q$);
select tests.err('T7.13 but it cannot be submitted', format($q$select public.submit_lesson_record(%L, %L)$q$, gen_random_uuid(), tests.id('lr6')), 'topic_required');
select tests.affected('T7.14 the teacher changes it to a missed lesson',
  format($q$update public.lesson_records set outcome = 'not_taught', missed_reason = 'event', note = 'School sports event' where id = %L$q$, tests.id('lr6')), 1);
select tests.jfield('T7.15 the teacher submits the lesson', format($q$select public.submit_lesson_record(%L, %L)$q$, gen_random_uuid(), tests.id('lr1')), 'status', 'submitted');
select tests.jfield('T7.16 submits the missed lesson', format($q$select public.submit_lesson_record(%L, %L)$q$, gen_random_uuid(), tests.id('lr6')), 'status', 'submitted');
select tests.jfield('T7.17 submits the fifth', format($q$select public.submit_lesson_record(%L, %L)$q$, gen_random_uuid(), tests.id('lr5')), 'status', 'submitted');
select tests.act('asstacad_a');
select tests.err('T7.18 only the person who keyed a record submits it', format($q$select public.submit_lesson_record(%L, %L)$q$, gen_random_uuid(), tests.id('lr1')), 'not_allowed');
select tests.jfield('T7.19 the office submits the record it keyed', format($q$select public.submit_lesson_record(%L, %L)$q$, gen_random_uuid(), tests.id('lr3')), 'status', 'submitted');

-- review
select tests.act('st_a1');
select tests.err('T7.20 the teacher cannot review the own lesson', format($q$select public.review_lesson_record(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('lr1')), 'no_self_review');
select tests.act('asstacad_a');
select tests.err('T7.21 the assistant academic master prepares, never reviews', format($q$select public.review_lesson_record(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('lr1')), 'not_a_reviewer');
select tests.act('senior_a');
select tests.err('T7.22 a discipline master does not review lessons', format($q$select public.review_lesson_record(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('lr1')), 'not_a_reviewer');
select tests.act('deputy_a');
select tests.err('T7.23 the deputy head is level 2 and must wait', format($q$select public.review_lesson_record(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('lr1')), 'not_yet_eligible');
select tests.act('head_a');
select tests.rows('T7.24 the head sees no unapproved lesson record', 'select 1 from public.lesson_records', 0);
select tests.act('ct_a1');
select tests.rows('T7.25 the class teacher reads the lessons of the own stream (read only)', 'select 1 from public.lesson_records', 4);
select tests.act('st_a2');
select tests.rows('T7.26 another subject teacher reads none', 'select 1 from public.lesson_records', 0);
select tests.act('chief_a');
select tests.jfield('T7.27 the chief academic master approves', format($q$select public.review_lesson_record(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('lr1')), 'status', 'approved');
select tests.err('T7.28 a return needs a reason', format($q$select public.review_lesson_record(%L, %L, 'return', 'no', 1)$q$, gen_random_uuid(), tests.id('lr5')), 'reason_required');
select tests.jfield('T7.29 the chief returns the fifth with a reason', format($q$select public.review_lesson_record(%L, %L, 'return', 'Topic does not match the timetable', 1)$q$, gen_random_uuid(), tests.id('lr5')), 'status', 'returned');
select tests.act('st_a1');
select tests.affected('T7.30 the teacher fixes the returned record', format($q$update public.lesson_records set note = 'Revised' where id = %L$q$, tests.id('lr5')), 1);
select tests.jfield('T7.31 and resubmits', format($q$select public.submit_lesson_record(%L, %L)$q$, gen_random_uuid(), tests.id('lr5')), 'submission_no', '2');
select tests.affected('T7.32 an approved record is frozen for direct edits', format($q$update public.lesson_records set note = 'Sneaky' where id = %L$q$, tests.id('lr1')), 0);
select tests.act('chief_a');
select tests.err('T7.33 stale review of the first submission', format($q$select public.review_lesson_record(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('lr5')), 'already_reviewed');
select tests.jfield('T7.34 approve the second submission', format($q$select public.review_lesson_record(%L, %L, 'approve', null, 2)$q$, gen_random_uuid(), tests.id('lr5')), 'status', 'approved');
select tests.jfield('T7.35 approve the office-keyed missed lesson', format($q$select public.review_lesson_record(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('lr3')), 'status', 'approved');
select tests.jfield('T7.36 approve the second missed lesson', format($q$select public.review_lesson_record(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('lr6')), 'status', 'approved');
select tests.act('head_a');
select tests.rows('T7.37 the head now sees the four approved lesson records', 'select 1 from public.lesson_records', 4);
reset role;
select tests.is_true('T7.38 approving a not_taught record opened exactly one follow-up each',
  (select count(*) from public.lesson_followups where state = 'recorded') = 2);

-- revisions
select tests.act('st_a1');
select tests.err('T7.39 a revision may only touch content fields', format($q$select public.request_lesson_revision(%L, %L, 'Fix the topic note', '{"status":"approved"}'::jsonb)$q$, gen_random_uuid(), tests.id('lr1')), 'invalid_revision_content');
select tests.jfield('T7.40 a revision of an approved lesson waits for review', format($q$select public.request_lesson_revision(%L, %L, 'Fix the topic note', '{"note":"Corrected after review"}'::jsonb)$q$, gen_random_uuid(), tests.id('lr1')), 'status', 'revising');
select tests.act('head_a');
select tests.rows('T7.41a the head does not read a lesson that has a pending revision (no pending_revision, no revision_reason)',
  format($q$select pending_revision, revision_reason from public.lesson_records where id = %L$q$, tests.id('lr1')), 0);
reset role;
select tests.is_true('T7.41 the effective record is unchanged while the revision waits',
  (select note is null and status = 'revising' from public.lesson_records where id = tests.id('lr1')));
select tests.act('chief_a');
select tests.jfield('T7.42 approving the revision applies it', format($q$select public.review_lesson_record(%L, %L, 'approve', null, 2)$q$, gen_random_uuid(), tests.id('lr1')), 'status', 'approved');
select tests.is_true('T7.43 the note is now effective and the pending content is cleared',
  (select note = 'Corrected after review' and pending_revision is null from public.lesson_records where id = tests.id('lr1')));
select tests.act('st_a1');
select tests.jfield('T7.44 another revision can be withdrawn', format($q$select public.request_lesson_revision(%L, %L, 'Changed my mind later', '{"note":"x"}'::jsonb)$q$, gen_random_uuid(), tests.id('lr1')), 'status', 'revising');
select tests.jfield('T7.45 withdrawal keeps the approved content', format($q$select public.withdraw_lesson_revision(%L, %L)$q$, gen_random_uuid(), tests.id('lr1')), 'status', 'approved');
select tests.jfield('T7.46 a revision that turns a missed lesson into taught is requested',
  format($q$select public.request_lesson_revision(%L, %L, 'It was in fact taught', jsonb_build_object('outcome','taught','missed_reason',null,'topic_id',%L))$q$, gen_random_uuid(), tests.id('lr3'), tests.id('topic_math')), 'status', 'revising');
select tests.act('chief_a');
select tests.err('T7.47 approval is blocked while a missed-lesson case exists', format($q$select public.review_lesson_record(%L, %L, 'approve', null, 2)$q$, gen_random_uuid(), tests.id('lr3')), 'outcome_change_blocked');
select tests.jfield('T7.48 the chief rejects that revision', format($q$select public.review_lesson_record(%L, %L, 'return', 'Case is already open', 2)$q$, gen_random_uuid(), tests.id('lr3')), 'status', 'approved');

-- the chief teaches too: self-review goes to the next level by exclusion
select tests.act('chief_a');
select tests.ok('T7.49 the chief keys own lesson', $q$select tests.mk_lesson('lr_chief', 'slot2', 0, 'chief_a', 'taught', 'phys')$q$);
select tests.jfield('T7.50 and submits it', format($q$select public.submit_lesson_record(%L, %L)$q$, gen_random_uuid(), tests.id('lr_chief')), 'status', 'submitted');
select tests.err('T7.51 the chief cannot approve own lesson (no auto-approval)', format($q$select public.review_lesson_record(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('lr_chief')), 'no_self_review');
select tests.act('deputy_a');
select tests.jfield('T7.52 the deputy head reviews at level 2 by exclusion', format($q$select public.review_lesson_record(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('lr_chief')), 'basis', 'exclusion');

-- vacancy and delegation
select tests.act('st_a1');
select tests.ok('T7.53 a lesson for the vacancy case', $q$select tests.mk_lesson('lr7', 'slot7', 0, 'st_a1', 'taught', 'math')$q$);
select public.submit_lesson_record(gen_random_uuid(), tests.id('lr7'));
select tests.ok('T7.54 a lesson for the delegation case', $q$select tests.mk_lesson('lr8', 'slot8', 0, 'st_a1', 'taught', 'math')$q$);
select public.submit_lesson_record(gen_random_uuid(), tests.id('lr8'));
reset role;
update public.role_assignments set valid_to = tests.today() - 1 where membership_id = tests.id('m_chief_a') and role = 'chief_academic';
select tests.act('deputy_a');
select tests.jfield('T7.55 nobody holds the chief role: the deputy head reviews, basis vacant', format($q$select public.review_lesson_record(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('lr7')), 'basis', 'vacant');
reset role;
update public.role_assignments set valid_to = null where membership_id = tests.id('m_chief_a') and role = 'chief_academic';
select tests.act('chief_a');
insert into public.delegations (school_id, delegator_membership_id, delegate_membership_id, declared_by_membership_id, record_types, valid_from, valid_to)
select tests.id('school_a'), tests.id('m_chief_a'), tests.id('m_asstacad_a'), tests.id('m_chief_a'), array['lesson']::public.review_record_type[], tests.today() - 1, tests.today() + 1;
select tests.err('T7.56 the chief delegated lessons away and cannot review meanwhile', format($q$select public.review_lesson_record(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('lr8')), 'not_a_reviewer');
select tests.act('asstacad_a');
select tests.jfield('T7.57 the delegate reviews with the chief powers, level 1', format($q$select public.review_lesson_record(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('lr8')), 'level', '1');
reset role;
delete from public.delegations;

-- =============================================================================
-- T8. Missed-lesson follow-up and compensation
-- =============================================================================
select tests.keep('fu1', (select id from public.lesson_followups where lesson_record_id = tests.id('lr3')));
select tests.keep('fu2', (select id from public.lesson_followups where lesson_record_id = tests.id('lr6')));
select tests.act('chief_a');
select tests.err('T8.1 the chief cannot record the explanation', format($q$select public.followup_act(%L, %L, 'explanation', null, 'verbal')$q$, gen_random_uuid(), tests.id('fu1')), 'not_allowed');
select tests.act('asstacad_a');
select tests.err('T8.2 the explanation kind is required', format($q$select public.followup_act(%L, %L, 'explanation')$q$, gen_random_uuid(), tests.id('fu1')), 'explanation_kind_required');
select tests.jfield('T8.3 the assistant academic master records the explanation', format($q$select public.followup_act(%L, %L, 'explanation', null, 'verbal')$q$, gen_random_uuid(), tests.id('fu1')), 'state', 'explanation_received');
select tests.err('T8.4 a promise in the past is refused', format($q$select public.followup_act(%L, %L, 'promise', now() - interval '1 hour')$q$, gen_random_uuid(), tests.id('fu1')), 'promise_must_be_future');
select tests.jfield('T8.5 a promise in the future is recorded', format($q$select public.followup_act(%L, %L, 'promise', now() + interval '2 days')$q$, gen_random_uuid(), tests.id('fu1')), 'state', 'promised');
select tests.is_true('T8.6 not overdue while the promised time is ahead', (select not is_overdue from public.lesson_followup_status where id = tests.id('fu1')));
select tests.jfield('T8.7 one reschedule is allowed', format($q$select public.followup_act(%L, %L, 'reschedule', now() + interval '3 days', 'Teacher ill')$q$, gen_random_uuid(), tests.id('fu1')), 'state', 'promised');
select tests.jfield('T8.8 a second reschedule is allowed', format($q$select public.followup_act(%L, %L, 'reschedule', now() + interval '4 days')$q$, gen_random_uuid(), tests.id('fu1')), 'state', 'promised');
select tests.err('T8.9 the third reschedule needs the deputy head', format($q$select public.followup_act(%L, %L, 'reschedule', now() + interval '5 days')$q$, gen_random_uuid(), tests.id('fu1')), 'deputy_approval_needed');
reset role;
update public.lesson_followups set promised_at = now() - interval '1 hour' where id = tests.id('fu1');
select tests.act('chief_a');
select tests.is_true('T8.10 overdue is derived from the clock, the stored state stays promised',
  (select is_overdue and state = 'promised' from public.lesson_followup_status where id = tests.id('fu1')));
select tests.is_true('T8.11 every promise stays in the history (3 promise events)',
  (select count(*) from public.followup_events where followup_id = tests.id('fu1') and promised_at is not null) = 3);
-- a make-up lesson is a real lesson record
select tests.act('asstacad_a');
select tests.ok('T8.12 the office keys the make-up lesson', $q$select tests.mk_lesson('lr_mk', 'slot4', 0, 'st_a1', 'taught', 'math')$q$);
select public.submit_lesson_record(gen_random_uuid(), tests.id('lr_mk'));
select tests.act('chief_a');
select public.review_lesson_record(gen_random_uuid(), tests.id('lr_mk'), 'approve', null, 1);
select tests.act('asstacad_a');
select tests.err('T8.13 the office cannot report the make-up for the teacher', format($q$select public.followup_act(%L, %L, 'report_makeup', null, null, %L)$q$, gen_random_uuid(), tests.id('fu1'), tests.id('lr_mk')), 'not_allowed');
select tests.act('st_a2');
select tests.rows('T8.14 another teacher cannot see the case', 'select 1 from public.lesson_followups', 0);
select tests.act('st_a1');
select tests.rows('T8.15 the teacher sees the own cases', 'select 1 from public.lesson_followups', 2);
select tests.err('T8.16 a make-up record must be a real taught record', format($q$select public.followup_act(%L, %L, 'report_makeup', null, null, %L)$q$, gen_random_uuid(), tests.id('fu1'), tests.id('lr3')), 'makeup_record_invalid');
select tests.jfield('T8.17 the teacher reports the make-up lesson', format($q$select public.followup_act(%L, %L, 'report_makeup', null, null, %L)$q$, gen_random_uuid(), tests.id('fu1'), tests.id('lr_mk')), 'state', 'makeup_reported');
select tests.err('T8.18 the teacher cannot confirm own make-up', format($q$select public.followup_act(%L, %L, 'confirm')$q$, gen_random_uuid(), tests.id('fu1')), 'not_allowed');
select tests.act('asstacad_a');
select tests.err('T8.19 the person who keyed the make-up cannot confirm it (second party)', format($q$select public.followup_act(%L, %L, 'confirm')$q$, gen_random_uuid(), tests.id('fu1')), 'no_self_review');
select tests.act('chief_a');
select tests.jfield('T8.20 the chief confirms: compensated', format($q$select public.followup_act(%L, %L, 'confirm')$q$, gen_random_uuid(), tests.id('fu1')), 'state', 'compensated');
select tests.is_true('T8.21 the original period stays not taught forever',
  (select outcome = 'not_taught' from public.lesson_records where id = tests.id('lr3')));
select tests.act('deputy_a');
select tests.err('T8.22 the deputy head cannot close (only the head)', format($q$select public.followup_act(%L, %L, 'close', null, 'Closing the case now')$q$, gen_random_uuid(), tests.id('fu1')), 'not_allowed');
select tests.act('head_a');
select tests.err('T8.23 the head comment is required', format($q$select public.followup_act(%L, %L, 'close', null, 'ok')$q$, gen_random_uuid(), tests.id('fu1')), 'reason_required');
select tests.jfield('T8.24 the head closes the case', format($q$select public.followup_act(%L, %L, 'close', null, 'Compensated, thank you')$q$, gen_random_uuid(), tests.id('fu1')), 'state', 'closed');
select tests.act('asstacad_a');
select tests.err('T8.25 a closed case is read only', format($q$select public.followup_act(%L, %L, 'explanation', null, 'verbal')$q$, gen_random_uuid(), tests.id('fu1')), 'invalid_state');
-- waiver needs two parties
select tests.act('chief_a');
select tests.err('T8.26 a waiver needs a reason', format($q$select public.followup_act(%L, %L, 'waive', null, 'no')$q$, gen_random_uuid(), tests.id('fu2')), 'reason_required');
select tests.jfield('T8.27 the chief requests a waiver', format($q$select public.followup_act(%L, %L, 'waive', null, 'Sports event cancelled the period')$q$, gen_random_uuid(), tests.id('fu2')), 'state', 'recorded');
select tests.err('T8.28 the chief cannot also be the second party', format($q$select public.followup_act(%L, %L, 'waive', null, 'Sports event cancelled the period')$q$, gen_random_uuid(), tests.id('fu2')), 'second_party_needed');
select tests.act('deputy_a');
select tests.jfield('T8.29 the deputy head completes the waiver', format($q$select public.followup_act(%L, %L, 'waive')$q$, gen_random_uuid(), tests.id('fu2')), 'state', 'waived');

-- =============================================================================
-- T9. Documents and storage policies
-- =============================================================================
select tests.act('st_a1');
select tests.ok('T9.1 a teacher creates a document row', $q$select tests.mk_doc('doc1', 'st_a1')$q$);
select tests.act('ct_a1');
select tests.err('T9.2 a class teacher cannot create a teaching document', $q$select tests.mk_doc('doc_x', 'st_a1')$q$, 'row-level security');
select tests.rows('T9.3 nor read one', 'select 1 from public.documents', 0);
select tests.act('asstacad_a');
select tests.rows('T9.4 the academic office reads it', 'select 1 from public.documents', 1);
select tests.act('st_a2');
select tests.rows('T9.5 another teacher does not', 'select 1 from public.documents', 0);
select tests.act('st_a1');
select tests.err('T9.6 macro-enabled or unknown types are refused', format($q$select public.create_document_version(%L, %L, 'docm')$q$, gen_random_uuid(), tests.id('doc1')), 'file_type_not_allowed');
select tests.jfield('T9.7 version 1 gets a generated path', format($q$select public.create_document_version(%L, %L, 'pdf')$q$, gen_random_uuid(), tests.id('doc1')), 'version_no', '1');
select tests.err('T9.8 a second version cannot start while one is in progress', format($q$select public.create_document_version(%L, %L, 'pdf')$q$, gen_random_uuid(), tests.id('doc1')), 'version_in_progress');
select tests.err('T9.9 submit needs the file first', format($q$select public.submit_document_version(%L, (select id from public.document_versions where document_id = %L))$q$, gen_random_uuid(), tests.id('doc1')), 'file_required');
reset role;
select tests.keeptxt('path1', (select storage_path from public.document_versions where document_id = tests.id('doc1') and version_no = 1));
select tests.is_true('T9.10 the path is school/owner/document/version.ext',
  tests.txt('path1') = tests.id('school_a')::text || '/' || tests.id('m_st_a1')::text || '/' || tests.id('doc1')::text || '/1.pdf');
select tests.act('st_a1');
select tests.err('T9.11 attach fails while no object exists', format($q$select public.attach_document_file(%L, (select id from public.document_versions where document_id = %L), 1000, %L)$q$, gen_random_uuid(), tests.id('doc1'), repeat('a', 64)), 'object_missing');
select tests.err('T9.12 the client cannot invent a path', format($q$insert into storage.objects (bucket_id, name) values ('teaching', %L)$q$, tests.txt('path1') || 'x'), 'row-level security');
select tests.act('ct_a1');
select tests.err('T9.13 another user cannot upload to the path of a draft', format($q$insert into storage.objects (bucket_id, name) values ('teaching', %L)$q$, tests.txt('path1')), 'row-level security');
select tests.act('st_a1');
select tests.ok('T9.14 the author uploads to the generated path', format($q$insert into storage.objects (bucket_id, name) values ('teaching', %L)$q$, tests.txt('path1')));
select tests.rows('T9.15 the author reads the object', format($q$select 1 from storage.objects where bucket_id = 'teaching'$q$), 1);
select tests.act('asstacad_a');
select tests.rows('T9.16 the academic office reads it (same function as the table policy)', $q$select 1 from storage.objects where bucket_id = 'teaching'$q$, 1);
select tests.act('ct_a1');
select tests.rows('T9.17 a class teacher cannot read it', $q$select 1 from storage.objects where bucket_id = 'teaching'$q$, 0);
select tests.act('ct_b1');
select tests.rows('T9.18 a user of school B cannot read it', $q$select 1 from storage.objects where bucket_id = 'teaching'$q$, 0);
select tests.act_anon();
select tests.rows('T9.19 anon cannot read it', $q$select 1 from storage.objects where bucket_id = 'teaching'$q$, 0);
select tests.act('st_a1');
select tests.affected('T9.20 nobody can rename an object', format($q$update storage.objects set name = name || 'y' where name = %L$q$, tests.txt('path1')), 0);
select tests.affected('T9.21 nobody can delete an object', $q$delete from storage.objects where bucket_id = 'teaching'$q$, 0);
select tests.jfield('T9.22 attach succeeds once the object exists', format($q$select public.attach_document_file(%L, (select id from public.document_versions where document_id = %L), 1000, %L)$q$, gen_random_uuid(), tests.id('doc1'), repeat('a', 64)), 'attached', 'true');
select tests.jfield('T9.23 submit', format($q$select public.submit_document_version(%L, (select id from public.document_versions where document_id = %L))$q$, gen_random_uuid(), tests.id('doc1')), 'status', 'submitted');
select tests.err('T9.24 the author cannot approve', format($q$select public.review_document_version(%L, (select id from public.document_versions where document_id = %L), 'approve', null, 1)$q$, gen_random_uuid(), tests.id('doc1')), 'no_self_review');
select tests.act('chief_a');
select tests.jfield('T9.25 the chief approves the document', format($q$select public.review_document_version(%L, (select id from public.document_versions where document_id = %L), 'approve', null, 1)$q$, gen_random_uuid(), tests.id('doc1')), 'status', 'approved');
select tests.act('st_a1');
select tests.jfield('T9.26 version 2 starts', format($q$select public.create_document_version(%L, %L, 'pdf')$q$, gen_random_uuid(), tests.id('doc1')), 'version_no', '2');
reset role;
select tests.keeptxt('path2', (select storage_path from public.document_versions where document_id = tests.id('doc1') and version_no = 2));
select tests.act('st_a1');
select tests.ok('T9.27 upload version 2', format($q$insert into storage.objects (bucket_id, name) values ('teaching', %L)$q$, tests.txt('path2')));
select tests.ok('T9.28 attach version 2', format($q$select public.attach_document_file(%L, (select id from public.document_versions where document_id = %L and version_no = 2), 2048, %L)$q$, gen_random_uuid(), tests.id('doc1'), repeat('b', 64)));
select tests.ok('T9.29 submit version 2', format($q$select public.submit_document_version(%L, (select id from public.document_versions where document_id = %L and version_no = 2))$q$, gen_random_uuid(), tests.id('doc1')));
select tests.act('chief_a');
select tests.ok('T9.30 approve version 2', format($q$select public.review_document_version(%L, (select id from public.document_versions where document_id = %L and version_no = 2), 'approve', null, 1)$q$, gen_random_uuid(), tests.id('doc1')));
select tests.is_true('T9.31 version 1 is superseded and version 2 is the effective one',
  (select string_agg(version_no || ':' || status, ',' order by version_no) from public.document_versions where document_id = tests.id('doc1')) = '1:superseded,2:approved');
select tests.act('asstacad_a');
select tests.ok('T9.32 the office creates a document for a teacher', $q$select tests.mk_doc('doc2', 'st_a1', 'scheme_of_work')$q$);
select tests.err('T9.33 only the chief may mark a paper-only document', format($q$select public.create_document_version(%L, %L, 'pdf', true)$q$, gen_random_uuid(), tests.id('doc2')), 'not_allowed');
select tests.act('chief_a');
select tests.jfield('T9.34 the chief marks it paper only', format($q$select public.create_document_version(%L, %L, 'pdf', true)$q$, gen_random_uuid(), tests.id('doc2')), 'status', 'approved');
reset role;
select tests.is_true('T9.35 paper-only rows hold no file path', (select storage_path is null and paper_only from public.document_versions where document_id = tests.id('doc2')));

-- =============================================================================
-- T10. Staff attendance
-- =============================================================================
select tests.act('senior_a');
select tests.ok('T10.1 a discipline master records staff attendance',
  format($q$insert into public.staff_attendance (school_id, membership_id, day, presence, absence_reason, entered_by_membership_id) values (%L, %L, %L, 'absent', 'sick', %L)$q$,
         tests.id('school_a'), tests.id('m_plain_a'), tests.d(0), tests.id('m_senior_a')));
select tests.err('T10.2 nobody records their own attendance',
  format($q$insert into public.staff_attendance (school_id, membership_id, day, presence, entered_by_membership_id) values (%L, %L, %L, 'present', %L)$q$,
         tests.id('school_a'), tests.id('m_senior_a'), tests.d(0), tests.id('m_senior_a')), 'violates check constraint');
select tests.err('T10.3 an absence needs a reason category',
  format($q$insert into public.staff_attendance (school_id, membership_id, day, presence, entered_by_membership_id) values (%L, %L, %L, 'absent', %L)$q$,
         tests.id('school_a'), tests.id('m_st_a1'), tests.d(0), tests.id('m_senior_a')), 'violates check constraint');
select tests.ok('T10.4 a second row for another person',
  format($q$insert into public.staff_attendance (school_id, membership_id, day, presence, entered_by_membership_id) values (%L, %L, %L, 'present', %L)$q$,
         tests.id('school_a'), tests.id('m_st_a1'), tests.d(0), tests.id('m_senior_a')));
select tests.err('T10.5 one row per person and day',
  format($q$insert into public.staff_attendance (school_id, membership_id, day, presence, entered_by_membership_id) values (%L, %L, %L, 'late', %L)$q$,
         tests.id('school_a'), tests.id('m_st_a1'), tests.d(0), tests.id('m_senior_a')), 'duplicate key');
select tests.act('ct_a1');
select tests.err('T10.6 a class teacher cannot record staff attendance',
  format($q$insert into public.staff_attendance (school_id, membership_id, day, presence, entered_by_membership_id) values (%L, %L, %L, 'present', %L)$q$,
         tests.id('school_a'), tests.id('m_st_a2'), tests.d(0), tests.id('m_ct_a1')), 'row-level security');
select tests.act('plain_a');
select tests.rows('T10.7 a staff member reads the own row only', 'select 1 from public.staff_attendance', 1);
select tests.act('senior_a');
select tests.jfield('T10.8 the discipline master submits the day', format($q$select public.submit_staff_attendance(%L, %L, %L)$q$, gen_random_uuid(), tests.id('school_a'), tests.d(0)), 'submitted', '2');
select tests.err('T10.9 a school selector of another school is refused', format($q$select public.submit_staff_attendance(%L, %L, %L)$q$, gen_random_uuid(), tests.id('school_b'), tests.d(0)), 'not_allowed');
select tests.keep('sa1', (select id from public.staff_attendance where membership_id = tests.id('m_plain_a')));
select tests.err('T10.10 the person who entered it cannot review it', format($q$select public.review_staff_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sa1')), 'no_self_review');
select tests.act('head_a');
select tests.rows('T10.11 the head sees no staff attendance before approval', 'select 1 from public.staff_attendance', 0);
select tests.err('T10.12 the head is level 2 and must wait', format($q$select public.review_staff_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sa1')), 'not_yet_eligible');
select tests.act('deputy_a');
select tests.jfield('T10.13 the deputy head approves', format($q$select public.review_staff_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sa1')), 'status', 'approved');
select tests.act('head_a');
select tests.rows('T10.14 the head sees approved rows', 'select 1 from public.staff_attendance', 1);

-- finding 10: a discipline master's own attendance is entered by the other master or by deputy_head, and school_admin reads counts only
select tests.act('deputy_a');
select tests.ok('T10.15 the deputy head enters the attendance of a discipline master',
  format($q$insert into public.staff_attendance (school_id, membership_id, day, presence, absence_reason, entered_by_membership_id) values (%L, %L, %L, 'absent', 'permitted', %L)$q$,
         tests.id('school_a'), tests.id('m_senior_a'), tests.d(0), tests.id('m_deputy_a')));
select tests.err('T10.16 but not of a teacher (only discipline masters may be entered by the deputy)',
  format($q$insert into public.staff_attendance (school_id, membership_id, day, presence, entered_by_membership_id) values (%L, %L, %L, 'present', %L)$q$,
         tests.id('school_a'), tests.id('m_st_a2'), tests.d(0), tests.id('m_deputy_a')), 'row-level security');
select tests.jfield('T10.17 the deputy head submits it', format($q$select public.submit_staff_attendance(%L, %L, %L)$q$, gen_random_uuid(), tests.id('school_a'), tests.d(0)), 'submitted', '1');
select tests.keep('sa2', (select id from public.staff_attendance where membership_id = tests.id('m_senior_a')));
select tests.err('T10.18 the deputy who entered it cannot review it', format($q$select public.review_staff_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sa2')), 'no_self_review');
select tests.act('head_a');
select tests.rows('T10.19 the head reads the item once it reaches the head (the only deputy is excluded), informed decision', format($q$select 1 from public.staff_attendance where id = %L$q$, tests.id('sa2')), 1);
select tests.jfield('T10.20 and approves it at level 2 by exclusion', format($q$select public.review_staff_attendance(%L, %L, 'approve', null, 1)$q$, gen_random_uuid(), tests.id('sa2')), 'basis', 'exclusion');
select tests.act('admin_a', 'aal2');
select tests.rows('T10.21 the school administrator reads no staff attendance rows (no absence reasons)', 'select 1 from public.staff_attendance', 0);
select tests.is_true('T10.22 but reads the approved counts', (select bool_and(present + late + absent > 0) from public.staff_attendance_counts(tests.id('school_a'), tests.d(0), tests.d(0))));
select tests.act('store_a');
select tests.err('T10.23 a storekeeper cannot call the counts function', format($q$select * from public.staff_attendance_counts(%L, %L, %L)$q$, tests.id('school_a'), tests.d(0), tests.d(0)), 'not_allowed');

-- =============================================================================
-- T11. Announcements, duty reports, notifications, devices
-- =============================================================================
select tests.act('duty_a');
select tests.ok('T11.1 the teacher on duty posts an announcement',
  format($q$insert into public.announcements (school_id, author_membership_id, title, body, audience, audience_role) values (%L, %L, 'Storekeepers', 'Stock count on Friday', 'role', 'storekeeper')$q$, tests.id('school_a'), tests.id('m_duty_a')));
select tests.ok('T11.2 and files the duty report',
  format($q$insert into public.duty_reports (school_id, duty_date, author_membership_id, categories, body) values (%L, %L, %L, array['discipline'], 'Quiet day')$q$, tests.id('school_a'), tests.today(), tests.id('m_duty_a')));
select tests.act('ct_a1');
select tests.err('T11.3 a class teacher cannot announce',
  format($q$insert into public.announcements (school_id, author_membership_id, title, body) values (%L, %L, 'Hello', 'Hello all')$q$, tests.id('school_a'), tests.id('m_ct_a1')), 'row-level security');
select tests.err('T11.4 nor file a duty report',
  format($q$insert into public.duty_reports (school_id, duty_date, author_membership_id, categories) values (%L, %L, %L, array['discipline'])$q$, tests.id('school_a'), tests.today(), tests.id('m_ct_a1')), 'row-level security');
select tests.rows('T11.5 an announcement for storekeepers is hidden from a class teacher', 'select 1 from public.announcements', 0);
select tests.act('store_a');
select tests.rows('T11.6 and visible to a storekeeper', 'select 1 from public.announcements', 1);
select tests.act('senior_a');
select tests.rows('T11.7 the duty report is visible to discipline', 'select 1 from public.duty_reports', 1);
select tests.act('st_a1');
select tests.rows('T11.8 but not to a subject teacher', 'select 1 from public.duty_reports', 0);
select tests.act('senior_a');
select tests.is_true('T11.9 notifications are visible to the recipient only',
  (select count(*) from public.notifications) >= 1 and not exists (select 1 from public.notifications where recipient_membership_id <> tests.id('m_senior_a')));
select tests.err('T11.10 the outbox is closed to users', 'select 1 from public.notification_outbox', 'permission denied');
select tests.err('T11.11 so are idempotency receipts', 'select 1 from public.client_requests', 'permission denied');
select tests.err('T11.12 and recovery codes', 'select 1 from public.recovery_codes', 'permission denied');
select tests.ok('T11.13 a user registers a device token',
  format($q$insert into public.device_tokens (profile_id, platform, token) values (%L, 'android', %L)$q$, tests.id('senior_a'), repeat('t', 40)));
select tests.err('T11.14 but not for another person',
  format($q$insert into public.device_tokens (profile_id, platform, token) values (%L, 'android', %L)$q$, tests.id('ct_a1'), repeat('u', 40)), 'row-level security');
select tests.act('ct_a1');
select tests.rows('T11.15 device tokens are private', 'select 1 from public.device_tokens', 0);

-- =============================================================================
-- T12. Accounts: temporary password, two-factor, platform admin, last admin, contacts
-- =============================================================================
select tests.act('pw_user');
select tests.rows('T12.1 a user on a temporary password sees no school data', 'select 1 from public.streams', 0);
select tests.rows('T12.2 but can read the own profile', 'select 1 from public.profiles', 1);
select tests.err('T12.3 and cannot call a workflow function', format($q$select public.open_attendance(%L, %L, %L)$q$, gen_random_uuid(), tests.id('str_a2'), tests.d(0)), 'not_allowed');
select tests.ok('T12.4 the password change function clears the flag', 'select public.complete_password_change()');
select tests.rows('T12.5 afterwards the school data is visible', 'select 1 from public.streams', 3);
select tests.err('T12.6 and the workflow functions accept the caller (state error, not an access error)',
  format($q$select public.open_attendance(%L, %L, %L)$q$, gen_random_uuid(), tests.id('str_a2'), tests.d(0)), 'invalid_state');

select tests.act('admin_a', 'aal1');
select tests.err('T12.7 a school administrator without two-factor cannot write',
  format($q$insert into public.holidays (school_id, on_date, name) values (%L, current_date + 30, 'Test day')$q$, tests.id('school_a')), 'row-level security');
select tests.act('admin_a', 'aal2');
select tests.ok('T12.8 with an aal2 session the same write succeeds',
  format($q$insert into public.holidays (school_id, on_date, name) values (%L, current_date + 30, 'Test day')$q$, tests.id('school_a')));
select tests.err('T12.9 a duty_teacher assignment cannot be stored (the roster is the source)',
  format($q$insert into public.role_assignments (school_id, membership_id, role, scope_kind, valid_from) values (%L, %L, 'duty_teacher', 'school', current_date)$q$, tests.id('school_a'), tests.id('m_plain_a')), 'violates check constraint');
select tests.err('T12.10 a class teacher role needs a stream scope',
  format($q$insert into public.role_assignments (school_id, membership_id, role, scope_kind, valid_from) values (%L, %L, 'class_teacher', 'school', current_date)$q$, tests.id('school_a'), tests.id('m_plain_a')), 'violates check constraint');
select tests.err('T12.11 overlapping identical assignments are refused',
  format($q$insert into public.role_assignments (school_id, membership_id, role, scope_kind, valid_from) values (%L, %L, 'storekeeper', 'school', current_date)$q$, tests.id('school_a'), tests.id('m_store_a')), 'exclusion constraint');
select tests.err('T12.12 the last school administrator cannot be suspended',
  format($q$update public.memberships set status = 'suspended' where id = %L$q$, tests.id('m_admin_a')), 'last_school_admin');
select tests.act('ct_a1');
select tests.err('T12.13 a class teacher cannot assign roles',
  format($q$insert into public.role_assignments (school_id, membership_id, role, scope_kind, valid_from) values (%L, %L, 'school_admin', 'school', current_date)$q$, tests.id('school_a'), tests.id('m_ct_a1')), 'row-level security');
select tests.act('admin_a', 'aal2');
select tests.err('T12.13a a school administrator cannot grant a role to the own membership (finding 3)',
  format($q$insert into public.role_assignments (school_id, membership_id, role, scope_kind, valid_from) values (%L, %L, 'deputy_head', 'school', %L)$q$, tests.id('school_a'), tests.id('m_admin_a'), tests.today()), 'row-level security');
select tests.err('T12.13b not even a reviewer role for oneself with another scope kind',
  format($q$insert into public.role_assignments (school_id, membership_id, role, scope_kind, valid_from, valid_to) values (%L, %L, 'chief_academic', 'date_range', %L, %L)$q$, tests.id('school_a'), tests.id('m_admin_a'), tests.today(), tests.today() + 5), 'row-level security');
select tests.ok('T12.13c granting a reviewer role to another person is allowed',
  format($q$insert into public.role_assignments (school_id, membership_id, role, scope_kind, valid_from) values (%L, %L, 'assistant_discipline', 'school', %L)$q$, tests.id('school_a'), tests.id('m_store_a'), tests.today()));
reset role;
select tests.is_true('T12.13d the head teacher and the deputy head are alerted, the grantee and the grantor are not',
  (select count(*) from public.notifications where kind = 'role.reviewer_granted' and recipient_membership_id in (tests.id('m_head_a'), tests.id('m_deputy_a'))) = 2
  and not exists (select 1 from public.notifications where kind = 'role.reviewer_granted' and recipient_membership_id in (tests.id('m_store_a'), tests.id('m_admin_a'))));
select tests.is_true('T12.13e the grant is in the audit log', exists (select 1 from public.audit_log where event = 'role.assigned' and detail ->> 'role' = 'assistant_discipline'));
select tests.act('ct_a1');
select tests.err('T12.14 a workflow user cannot create a school', $q$select public.create_school('Gamma School', 'gamma', gen_random_uuid())$q$, 'not_allowed');

select tests.act('padmin', 'aal1');
select tests.err('T12.15 the platform admin needs two-factor to create a school', format($q$select public.create_school('Gamma School', 'gamma', %L)$q$, tests.id('support_user')), 'not_allowed');
select tests.act('padmin', 'aal2');
select tests.ok('T12.16 the platform admin creates a school and its first administrator',
  format($q$select tests.keep('school_c', public.create_school('Gamma School', 'gamma', %L))$q$, tests.id('support_user')));
select tests.rows('T12.17 the platform admin sees school metadata', 'select 1 from public.schools', 3);
select tests.rows('T12.18 but no student rows', 'select 1 from public.students', 0);
select tests.rows('T12.19 no membership rows', 'select 1 from public.memberships', 0);
select tests.rows('T12.20 no attendance rows', 'select 1 from public.attendance_sessions', 0);
select tests.affected('T12.21 the platform admin changes a school status', format($q$update public.schools set status = 'suspended' where id = %L$q$, tests.id('school_c')), 1);
select tests.act('ct_a1');
select tests.affected('T12.22 a teacher cannot change a school status', format($q$update public.schools set status = 'suspended' where id = %L$q$, tests.id('school_a')), 0);
select tests.act('support_user', 'aal2');
select tests.rows('T12.23 the administrator of a suspended school sees nothing', 'select 1 from public.levels', 0);
reset role;
select tests.is_true('T12.24 the new school got six levels and settings and an audit row',
  (select count(*) from public.levels where school_id = tests.id('school_c')) = 6
  and exists (select 1 from public.school_settings where school_id = tests.id('school_c'))
  and exists (select 1 from public.audit_log where event = 'school.created' and school_id = tests.id('school_c')));

insert into public.profile_contacts (profile_id, phone_e164, email) values
  (tests.id('plain_a'), '+255700000001', 'plain@test.invalid'), (tests.id('st_a1'), '+255700000002', null), (tests.id('admin_b'), '+255700000003', null);
select tests.err('T12.25 phone numbers must be in E.164 format', format($q$insert into public.profile_contacts (profile_id, phone_e164) values (%L, '0712345678')$q$, tests.id('ct_a1')), 'violates check constraint');
select tests.err('T12.26 a phone number identifies one account', format($q$insert into public.profile_contacts (profile_id, phone_e164) values (%L, '+255700000001')$q$, tests.id('ct_a1')), 'duplicate key');
select tests.act('plain_a');
select tests.rows('T12.27 a person reads the own contact data only', 'select 1 from public.profile_contacts', 1);
select tests.act('senior_a');
select tests.rows('T12.28 a discipline master reads no contact data', 'select 1 from public.profile_contacts', 0);
select tests.act('admin_a', 'aal2');
select tests.rows('T12.29 the school administrator reads contacts of the own school members only', 'select 1 from public.profile_contacts', 2);

-- =============================================================================
-- T13. Audit log
-- =============================================================================
select tests.act('admin_a', 'aal2');
select tests.is_true('T13.1 the administrator reads the audit log of the own school', (select count(*) from public.audit_log) > 20);
select tests.rows('T13.2 and no row of another school', format($q$select 1 from public.audit_log where school_id <> %L or school_id is null$q$, tests.id('school_a')), 0);
select tests.err('T13.3 nobody updates the log', $q$update public.audit_log set event = 'x'$q$, 'permission denied');
select tests.err('T13.4 nobody deletes from the log', 'delete from public.audit_log', 'permission denied');
select tests.err('T13.5 nobody inserts into the log', format($q$insert into public.audit_log (school_id, event, entity_type) values (%L, 'support.used', 'school')$q$, tests.id('school_a')), 'permission denied');
select tests.err('T13.6 the partitions cannot be read directly', 'select 1 from public.audit_log_default', 'permission denied');
select tests.act('head_a');
select tests.is_true('T13.7 the head teacher reads the audit log', (select count(*) from public.audit_log) > 20);
select tests.act('senior_a');
select tests.rows('T13.8 a discipline master does not', 'select 1 from public.audit_log', 0);
select tests.act('admin_b', 'aal2');
select tests.rows('T13.9 school B sees only its own audit rows', format($q$select 1 from public.audit_log where school_id = %L$q$, tests.id('school_a')), 0);
reset role;
select tests.err('T13.10 even the owner cannot update an audit row', $q$update public.audit_log set event = 'support.used'$q$, 'append_only');
select tests.err('T13.11 or delete one', 'delete from public.audit_log', 'append_only');
select tests.err('T13.12 the detail column rejects a key that could carry a name',
  $q$insert into public.audit_log (event, entity_type, detail) values ('support.used', 'school', '{"student_name":"x"}')$q$, 'violates check constraint');
select tests.err('T13.13 an event outside the fixed list is rejected',
  $q$insert into public.audit_log (event, entity_type) values ('anything.goes', 'school')$q$, 'violates check constraint');
select tests.is_true('T13.14 the audit log holds no student name and no reason text (markers absent)',
  not exists (select 1 from public.audit_log a where to_jsonb(a)::text ~* '(zzmarker|zzreasonmark|juma|baraka)'));
select tests.is_true('T13.15 notifications hold codes and ids only',
  not exists (select 1 from public.notifications n where to_jsonb(n)::text ~* '(zzmarker|zzreasonmark)'));
select tests.is_true('T13.16 the return reason is kept as business history in review_events',
  exists (select 1 from public.review_events where reason like '%ZZREASONMARK%'));
select tests.is_true('T13.17 every review event has its audit row with level and basis',
  not exists (select 1 from public.review_events r where r.record_type in ('attendance','lesson','document')
              and not exists (select 1 from public.audit_log a where a.entity_id = r.record_id and a.detail ->> 'basis' = r.basis::text and (a.detail ->> 'level')::int = r.level)));

-- =============================================================================
-- T19. Absent-student follow-up (FR-ATT-007, finding 11)
-- =============================================================================
reset role;
select tests.act('ct_a1');
select tests.keep('sess_a1_d1', (public.open_attendance(gen_random_uuid(), tests.id('str_a1'), tests.d(1)) ->> 'session_id')::uuid);
select tests.act('senior_a');
select tests.ok('T19.1 a discipline master records the contact with the family of an absent student',
  format($q$insert into public.absentee_followups (school_id, session_id, student_id, contact_kind, contacted_on, outcome, next_action_on, note, entered_by_membership_id)
            values (%L, %L, %L, 'phone', %L, 'reached_guardian', %L, 'Spoke to the aunt', %L)$q$,
         tests.id('school_a'), tests.id('sess_a1'), tests.id('A1-02'), tests.today(), tests.today() + 7, tests.id('m_senior_a')));
select tests.err('T19.2 a present student has nothing to follow up',
  format($q$insert into public.absentee_followups (school_id, session_id, student_id, contact_kind, contacted_on, outcome, entered_by_membership_id)
            values (%L, %L, %L, 'phone', %L, 'pending', %L)$q$, tests.id('school_a'), tests.id('sess_a1'), tests.id('A1-01'), tests.today(), tests.id('m_senior_a')), 'student_not_absent');
select tests.err('T19.3 a session that is not approved has no follow-up (the head sees approved data only)',
  format($q$insert into public.absentee_followups (school_id, session_id, student_id, contact_kind, contacted_on, outcome, entered_by_membership_id)
            values (%L, %L, %L, 'phone', %L, 'pending', %L)$q$, tests.id('school_a'), tests.id('sess_a1_d1'), tests.id('A1-02'), tests.today(), tests.id('m_senior_a')), 'session_not_approved');
select tests.err('T19.4 the next action cannot precede the contact',
  format($q$insert into public.absentee_followups (school_id, session_id, student_id, contact_kind, contacted_on, outcome, next_action_on, entered_by_membership_id)
            values (%L, %L, %L, 'phone', %L, 'pending', %L, %L)$q$, tests.id('school_a'), tests.id('sess_a1'), tests.id('A1-03'), tests.today(), tests.today() - 1, tests.id('m_senior_a')), 'violates check constraint');
select tests.err('T19.5 a contact kind other than none needs a contact date',
  format($q$insert into public.absentee_followups (school_id, session_id, student_id, contact_kind, outcome, entered_by_membership_id)
            values (%L, %L, %L, 'visit', 'pending', %L)$q$, tests.id('school_a'), tests.id('sess_a1'), tests.id('A1-03'), tests.id('m_senior_a')), 'violates check constraint');
select tests.affected('T19.6 the outcome can be updated', $q$update public.absentee_followups set outcome = 'returned_to_school'$q$, 1);
select tests.act('ct_a1');
select tests.err('T19.7 the class teacher cannot record a follow-up',
  format($q$insert into public.absentee_followups (school_id, session_id, student_id, contact_kind, contacted_on, outcome, entered_by_membership_id)
            values (%L, %L, %L, 'phone', %L, 'pending', %L)$q$, tests.id('school_a'), tests.id('sess_a1'), tests.id('A1-03'), tests.today(), tests.id('m_ct_a1')), 'row-level security');
select tests.rows('T19.8 but reads the follow-up of the own stream', 'select 1 from public.absentee_followups', 1);
select tests.affected('T19.9 and cannot update it', $q$update public.absentee_followups set outcome = 'other'$q$, 0);
select tests.act('ct_a2');
select tests.rows('T19.10 the class teacher of another stream reads none', 'select 1 from public.absentee_followups', 0);
select tests.act('deputy_a');
select tests.rows('T19.11 the deputy head reads it', 'select 1 from public.absentee_followups', 1);
select tests.act('head_a');
select tests.rows('T19.12 the head reads it (approved session)', 'select 1 from public.absentee_followups', 1);
select tests.act('chief_a');
select tests.rows('T19.13 the chief academic master does not', 'select 1 from public.absentee_followups', 0);
select tests.act('admin_b', 'aal2');
select tests.rows('T19.14 school B reads none', 'select 1 from public.absentee_followups', 0);

-- =============================================================================
-- T14. Support grants (time-boxed, read only, named tables, platform staff, confirmed by a second leader)
-- =============================================================================
select tests.act('admin_a', 'aal2');
select tests.err('T14.1 a grant longer than 7 days is refused',
  format($q$insert into public.support_grants (school_id, grantee_profile_id, granted_by_membership_id, scopes, expires_at) values (%L, %L, %L, array['streams'], now() + interval '8 days')$q$,
         tests.id('school_a'), tests.id('padmin'), tests.id('m_admin_a')), 'violates check constraint');
select tests.err('T14.2 a grant that is not read only is refused',
  format($q$insert into public.support_grants (school_id, grantee_profile_id, granted_by_membership_id, read_only, scopes, expires_at) values (%L, %L, %L, false, array['streams'], now() + interval '1 day')$q$,
         tests.id('school_a'), tests.id('padmin'), tests.id('m_admin_a')), 'violates check constraint');
select tests.err('T14.2a a grant must name tables', format($q$insert into public.support_grants (school_id, grantee_profile_id, granted_by_membership_id, scopes, expires_at) values (%L, %L, %L, '{}', now() + interval '1 day')$q$,
         tests.id('school_a'), tests.id('padmin'), tests.id('m_admin_a')), 'violates check constraint');
select tests.err('T14.2b and cannot name a table with child data (students)',
  format($q$insert into public.support_grants (school_id, grantee_profile_id, granted_by_membership_id, scopes, expires_at) values (%L, %L, %L, array['students'], now() + interval '1 day')$q$,
         tests.id('school_a'), tests.id('padmin'), tests.id('m_admin_a')), 'violates check constraint');
select tests.err('T14.2c nor attendance marks or staff attendance',
  format($q$insert into public.support_grants (school_id, grantee_profile_id, granted_by_membership_id, scopes, expires_at) values (%L, %L, %L, array['streams','attendance_marks','staff_attendance'], now() + interval '1 day')$q$,
         tests.id('school_a'), tests.id('padmin'), tests.id('m_admin_a')), 'violates check constraint');
select tests.err('T14.2d the grantee must be platform staff: a school member cannot be the grantee',
  format($q$insert into public.support_grants (school_id, grantee_profile_id, granted_by_membership_id, scopes, expires_at) values (%L, %L, %L, array['streams'], now() + interval '1 day')$q$,
         tests.id('school_a'), tests.id('ct_a1'), tests.id('m_admin_a')), 'grantee_not_platform_staff');
select tests.err('T14.2e a grant cannot be created already confirmed',
  format($q$insert into public.support_grants (school_id, grantee_profile_id, granted_by_membership_id, scopes, confirmed_by_membership_id, confirmed_at, expires_at) values (%L, %L, %L, array['streams'], %L, now(), now() + interval '1 day')$q$,
         tests.id('school_a'), tests.id('padmin'), tests.id('m_admin_a'), tests.id('m_head_a')), 'row-level security');
select tests.ok('T14.3 the school administrator grants access to the structure tables and approved counts for one day',
  format($q$insert into public.support_grants (school_id, grantee_profile_id, granted_by_membership_id, scopes, expires_at) values (%L, %L, %L, array['streams','holidays','attendance_summaries'], now() + interval '1 day')$q$,
         tests.id('school_a'), tests.id('padmin'), tests.id('m_admin_a')));
select tests.keep('grant1', (select id from public.support_grants limit 1));
select tests.act('ct_a1');
select tests.err('T14.4 a class teacher cannot grant access',
  format($q$insert into public.support_grants (school_id, grantee_profile_id, granted_by_membership_id, scopes, expires_at) values (%L, %L, %L, array['streams'], now() + interval '1 day')$q$,
         tests.id('school_a'), tests.id('padmin'), tests.id('m_ct_a1')), 'row-level security');
select tests.act('padmin', 'aal2');
select tests.rows('T14.5 an unconfirmed grant gives the supporter nothing (single school_admin is not enough)', 'select 1 from public.streams', 0);
select tests.act('admin_a', 'aal2');
select tests.err('T14.5a the school administrator cannot confirm the own grant', format($q$select public.confirm_support_grant(%L, %L)$q$, gen_random_uuid(), tests.id('grant1')), 'not_allowed');
select tests.err('T14.5b nor write the confirmation columns', format($q$update public.support_grants set confirmed_at = now(), confirmed_by_membership_id = %L$q$, tests.id('m_head_a')), 'permission denied');
select tests.act('ct_a1');
select tests.err('T14.5c a class teacher cannot confirm', format($q$select public.confirm_support_grant(%L, %L)$q$, gen_random_uuid(), tests.id('grant1')), 'not_allowed');
select tests.act('head_a');
select tests.jfield('T14.5d the head teacher confirms the grant', format($q$select public.confirm_support_grant(%L, %L)$q$, gen_random_uuid(), tests.id('grant1')), 'confirmed', 'true');
select tests.err('T14.5e a grant is confirmed once', format($q$select public.confirm_support_grant(%L, %L)$q$, gen_random_uuid(), tests.id('grant1')), 'invalid_state');
select tests.act('padmin', 'aal1');
select tests.rows('T14.5f without a two-factor session the supporter still reads nothing', 'select 1 from public.streams', 0);
select tests.act('padmin', 'aal2');
select tests.rows('T14.6 a confirmed grant lets the supporter read the named structure table', 'select 1 from public.streams', 3);
select tests.rows('T14.6a and the holidays', 'select 1 from public.holidays', 1);
select tests.is_true('T14.6b and approved counts', (select count(*) from public.attendance_summaries) > 10);
select tests.rows('T14.6c but not a structure table that was not named (levels)', 'select 1 from public.levels', 0);
select tests.rows('T14.6d not students', 'select 1 from public.students', 0);
select tests.rows('T14.6e not attendance marks', 'select 1 from public.attendance_marks', 0);
select tests.rows('T14.6f not staff attendance', 'select 1 from public.staff_attendance', 0);
select tests.rows('T14.6g not memberships (staff identities)', 'select 1 from public.memberships', 0);
select tests.rows('T14.6h not lesson records, documents or absentee names', 'select 1 from (select id from public.lesson_records union all select id from public.documents union all select id from public.absentee_followups) x', 0);
select tests.err('T14.7 and cannot write',
  format($q$insert into public.holidays (school_id, on_date, name) values (%L, current_date + 31, 'Nope')$q$, tests.id('school_a')), 'row-level security');
select tests.affected('T14.8 or update', $q$update public.streams set name = 'Changed'$q$, 0);
select tests.rows('T14.9 and does not see another school', format($q$select 1 from public.streams where school_id = %L$q$, tests.id('school_b')), 0);
select tests.rows('T14.10 nor notifications', 'select 1 from public.notifications', 0);
reset role;
select tests.is_true('T14.11 confirmation is audited', exists (select 1 from public.audit_log where event = 'support.confirmed' and entity_id = tests.id('grant1')));
update public.support_grants set starts_at = now() - interval '2 hours', expires_at = now() - interval '1 hour';
select tests.act('padmin', 'aal2');
select tests.rows('T14.12 after expiry the supporter reads nothing', 'select 1 from public.streams', 0);
reset role;
update public.support_grants set starts_at = now() - interval '1 hour', expires_at = now() + interval '1 hour';
delete from public.platform_admins where profile_id = tests.id('padmin');
select tests.act('padmin', 'aal2');
select tests.rows('T14.13 a supporter who is no longer platform staff reads nothing, whatever the grant says', 'select 1 from public.streams', 0);
reset role;
insert into public.platform_admins (profile_id) values (tests.id('padmin'));
select tests.act('admin_a', 'aal2');
select tests.affected('T14.14 the school administrator revokes the grant', $q$update public.support_grants set revoked_at = now()$q$, 1);
select tests.act('padmin', 'aal2');
select tests.rows('T14.15 a revoked grant gives nothing', 'select 1 from public.streams', 0);
reset role;
select tests.is_true('T14.16 the support_read policies exist for exactly the tables a grant can name',
  (select array_agg(c.relname::text order by c.relname) from pg_policy p join pg_class c on c.oid = p.polrelid
    where p.polname = 'support_read')
  = (select array_agg(x order by x) from unnest(array['school_settings','academic_years','terms','levels','streams','subjects','class_subjects',
       'periods','timetable_slots','holidays','attendance_summaries']) x));
select tests.is_true('T14.17 no "using (true)" select policy is left on a school table (it would admit a support grantee)',
  not exists (select 1 from pg_policy p join pg_class c on c.oid = p.polrelid join pg_namespace n on n.oid = c.relnamespace
              where n.nspname = 'public' and p.polcmd = 'r' and pg_get_expr(p.polqual, p.polrelid) = 'true'
                and exists (select 1 from pg_attribute a where a.attrelid = c.oid and a.attname = 'school_id')));

-- =============================================================================
-- T15. Constraints that keep the data honest (owner)
-- =============================================================================
reset role;
select tests.err('T15.1 enrolments of one student cannot overlap',
  format($q$insert into public.enrolments (school_id, student_id, stream_id, academic_year_id, valid_from) values (%L, %L, %L, %L, current_date - 10)$q$,
         tests.id('school_a'), tests.id('A1-01'), tests.id('str_a2'), tests.id('year_a')), 'exclusion constraint');
select tests.ok('T15.2 closing the old enrolment and starting a new one keeps the history',
  format($q$update public.enrolments set valid_to = current_date - 10 where student_id = %L;
            insert into public.enrolments (school_id, student_id, stream_id, academic_year_id, valid_from, reason) values (%L, %L, %L, %L, current_date - 10, 'stream_change')$q$,
         tests.id('A1-01'), tests.id('school_a'), tests.id('A1-01'), tests.id('str_a2'), tests.id('year_a')));
select tests.is_true('T15.3 the roll on an old day still shows the old stream',
  exists (select 1 from private.roll_on(tests.id('school_a'), tests.id('str_a1'), current_date - 30) r where r = tests.id('A1-01'))
  and not exists (select 1 from private.roll_on(tests.id('school_a'), tests.id('str_a1'), current_date) r where r = tests.id('A1-01')));
select tests.err('T15.4 a teacher cannot be in two places (timetable clash)',
  format($q$insert into public.timetable_slots (school_id, term_id, stream_id, subject_id, teacher_membership_id, period_id, weekday, valid_from)
            values (%L, %L, %L, %L, %L, %L, %s, current_date - 100)$q$, tests.id('school_a'), tests.id('term_a'), tests.id('str_a3'), tests.id('subj_math'), tests.id('m_st_a1'), tests.id('period_1'), extract(isodow from tests.d(0))::int),
  'exclusion constraint');
select tests.err('T15.5 a stream cannot have two lessons in one period',
  format($q$insert into public.timetable_slots (school_id, term_id, stream_id, subject_id, teacher_membership_id, period_id, weekday, valid_from)
            values (%L, %L, %L, %L, %L, %L, %s, current_date - 100)$q$, tests.id('school_a'), tests.id('term_a'), tests.id('str_a1'), tests.id('subj_phys'), tests.id('m_st_a2'), tests.id('period_1'), extract(isodow from tests.d(0))::int),
  'exclusion constraint');
select tests.err('T15.6 a term must lie inside its academic year',
  format($q$insert into public.terms (school_id, academic_year_id, term_no, starts_on, ends_on) values (%L, %L, 2, current_date + 150, current_date + 300)$q$, tests.id('school_a'), tests.id('year_a')), 'term_outside_year');
select tests.err('T15.7 terms cannot overlap',
  format($q$insert into public.terms (school_id, academic_year_id, term_no, starts_on, ends_on) values (%L, %L, 2, current_date + 100, current_date + 150)$q$, tests.id('school_a'), tests.id('year_a')), 'exclusion constraint');
select tests.err('T15.8 an unknown time zone is refused', $q$insert into public.schools (name, short_code, timezone) values ('Zed School', 'zed', 'Mars/Phobos')$q$, 'time zone');
select tests.err('T15.9 only Tanzania in R1 to R3', $q$insert into public.schools (name, short_code, country) values ('Zed School', 'zed', 'KE')$q$, 'violates check constraint');
select tests.err('T15.10 sex is M or F (BR-016)', $q$select 'X'::public.sex_code$q$, 'invalid input value');
select tests.err('T15.11 a lesson cannot be keyed twice for one period and day',
  format($q$insert into public.lesson_records (school_id, slot_id, occurrence_date, outcome, topic_id, teacher_membership_id, entered_by_membership_id)
            values (%L, %L, %L, 'taught', %L, %L, %L)$q$, tests.id('school_a'), tests.id('slot1'), tests.d(0), tests.id('topic_math'), tests.id('m_st_a1'), tests.id('m_st_a1')), 'duplicate key');
select tests.err('T15.12 only one approved document version at a time',
  format($q$update public.document_versions set status = 'approved' where document_id = %L and version_no = 1$q$, tests.id('doc1')), 'duplicate key');
select tests.ok('T15.13 a deactivated member loses all roles in the same transaction',
  format($q$insert into public.role_assignments (school_id, membership_id, role, scope_kind, valid_from) values (%L, %L, 'school_admin', 'school', current_date - 1);
            update public.memberships set status = 'deactivated' where id = %L$q$, tests.id('school_a'), tests.id('m_plain_a'), tests.id('m_plain_a')));
select tests.is_true('T15.14 assignments were closed, deactivated_at is set, the audit row exists',
  (select bool_and(valid_to is not null and valid_to <= tests.today()) from public.role_assignments where membership_id = tests.id('m_plain_a'))
  and (select deactivated_at is not null from public.memberships where id = tests.id('m_plain_a'))
  and exists (select 1 from public.audit_log where event = 'membership.deactivated' and entity_id = tests.id('m_plain_a')));

-- =============================================================================
-- T16. Retention functions (ADR-0011)
-- =============================================================================
select tests.act('admin_a', 'aal2');
select tests.err('T16.1 users cannot run the archive job', format($q$select * from private.archive_attendance_before(%L, current_date + 1, false)$q$, tests.id('school_a')), 'permission denied');
select tests.err('T16.2 users cannot delete sessions', 'delete from public.attendance_sessions', 'permission denied');
reset role;
select tests.is_true('T16.3 dry run: every approved session is provable from its summary and nothing is deleted',
  (select sessions_archived = sessions_checked and sessions_checked >= 7 and marks_deleted = 0 from private.archive_attendance_before(tests.id('school_a'), current_date + 1, true))
  and (select count(*) from public.attendance_marks) > 0);
update public.schools set legal_hold = true where id = tests.id('school_a');
select tests.is_true('T16.4 a legal hold suspends the archive job', (select sessions_checked = 0 from private.archive_attendance_before(tests.id('school_a'), current_date + 1, false)) and (select count(*) from public.attendance_marks) > 0);
update public.schools set legal_hold = false where id = tests.id('school_a');
delete from public.attendance_summaries where session_id = tests.id('sess_a3_d0') and sex = 'M';
select tests.is_true('T16.5 a session whose summary does not reproduce the marks is not archived',
  (select sessions_archived = sessions_checked - 1 from private.archive_attendance_before(tests.id('school_a'), current_date + 1, true)));
select private.write_attendance_summary(tests.id('school_a'), tests.id('sess_a3_d0'));
select tests.keeptxt('summ_before', (select count(*)::text from public.attendance_summaries));
select tests.is_true('T16.6 the real run deletes per-student marks of approved sessions',
  (select marks_deleted > 0 from private.archive_attendance_before(tests.id('school_a'), current_date + 1, false)));
select tests.is_true('T16.7 marks of approved sessions are gone and the summaries remain unchanged',
  not exists (select 1 from public.attendance_marks m join public.attendance_sessions s on s.id = m.session_id and s.school_id = m.school_id where s.status = 'approved')
  and (select count(*)::text from public.attendance_summaries) = tests.txt('summ_before'));
select tests.is_true('T16.8 the archive run is audited with a count only',
  exists (select 1 from public.audit_log where event = 'retention.attendance_archived' and detail ? 'count' and not (detail ? 'student')));
select private.pseudonymise_student(tests.id('school_a'), tests.id('A1-01'));
select private.pseudonymise_student(tests.id('school_a'), tests.id('A1-02'));
select tests.is_true('T16.9a pseudonymising a student clears the free note of a follow-up',
  (select note is null from public.absentee_followups where student_id = tests.id('A1-02')));
select tests.is_true('T16.9 a pseudonymised student loses the name and the admission number',
  (select full_name not like '%ZZMARKER%' and full_name like 'Student %' and admission_no <> 'A1-01' and pseudonymised_at is not null from public.students where id = tests.id('A1-01')));

-- =============================================================================
-- T17. Follow-up paths not covered above: rejected report, confirmation without a teacher report
-- =============================================================================
reset role;
insert into public.periods (school_id, period_no, label, starts_at, ends_at) values
  (tests.id('school_a'), 9, 'P9', '16:00', '16:40'), (tests.id('school_a'), 10, 'P10', '16:40', '17:20');
select tests.keep('period_9', (select id from public.periods where school_id = tests.id('school_a') and period_no = 9));
select tests.keep('period_10', (select id from public.periods where school_id = tests.id('school_a') and period_no = 10));
select tests.mk_slot('slot9', 'str_a1', 'subj_math', 'st_a1', 'period_9');
select tests.mk_slot('slot10', 'str_a2', 'subj_math', 'st_a2', 'period_10');
select tests.act('asstacad_a');
select tests.ok('T17.1 a missed lesson of the first teacher', $q$select tests.mk_lesson('lr9', 'slot9', 0, 'st_a1', 'not_taught', null, 'exam', 'Exam hall in use')$q$);
select tests.ok('T17.2 a missed lesson of the second teacher', $q$select tests.mk_lesson('lr10', 'slot10', 0, 'st_a2', 'not_taught', null, 'no_room', 'No classroom free')$q$);
select public.submit_lesson_record(gen_random_uuid(), tests.id('lr9'));
select public.submit_lesson_record(gen_random_uuid(), tests.id('lr10'));
select tests.act('chief_a');
select public.review_lesson_record(gen_random_uuid(), tests.id('lr9'), 'approve', null, 1);
select public.review_lesson_record(gen_random_uuid(), tests.id('lr10'), 'approve', null, 1);
reset role;
select tests.keep('fu3', (select id from public.lesson_followups where lesson_record_id = tests.id('lr9')));
select tests.keep('fu4', (select id from public.lesson_followups where lesson_record_id = tests.id('lr10')));
select tests.act('asstacad_a');
select public.followup_act(gen_random_uuid(), tests.id('fu3'), 'explanation', null, 'letter');
select public.followup_act(gen_random_uuid(), tests.id('fu3'), 'promise', now() + interval '1 day');
select public.followup_act(gen_random_uuid(), tests.id('fu4'), 'explanation', null, 'verbal');
select public.followup_act(gen_random_uuid(), tests.id('fu4'), 'promise', now() + interval '1 day');
select tests.act('chief_a');
select tests.err('T17.3 a report cannot be rejected before it exists', format($q$select public.followup_act(%L, %L, 'reject_report', null, 'There is no report yet')$q$, gen_random_uuid(), tests.id('fu3')), 'invalid_state');
select tests.act('st_a1');
select tests.jfield('T17.4 the first teacher reports a make-up lesson', format($q$select public.followup_act(%L, %L, 'report_makeup', null, null, %L)$q$, gen_random_uuid(), tests.id('fu3'), tests.id('lr7')), 'state', 'makeup_reported');
select tests.act('chief_a');
select tests.err('T17.5 rejecting a report needs a reason', format($q$select public.followup_act(%L, %L, 'reject_report', null, 'no')$q$, gen_random_uuid(), tests.id('fu3')), 'reason_required');
select tests.jfield('T17.6 the chief rejects the report: back to promised', format($q$select public.followup_act(%L, %L, 'reject_report', null, 'Date does not match the register')$q$, gen_random_uuid(), tests.id('fu3')), 'state', 'promised');
select tests.err('T17.7 confirmation without a report is refused while the teacher has an account',
  format($q$select public.followup_act(%L, %L, 'confirm_without_report', null, 'Teacher cannot sign in today', %L)$q$, gen_random_uuid(), tests.id('fu4'), tests.id('lr7')), 'teacher_has_working_account');
reset role;
update public.memberships set status = 'suspended' where id = tests.id('m_st_a2');
select tests.act('asstacad_a');
select tests.err('T17.8 the assistant academic master cannot confirm without a report', format($q$select public.followup_act(%L, %L, 'confirm_without_report', null, 'Teacher has no account now', %L)$q$, gen_random_uuid(), tests.id('fu4'), tests.id('lr7')), 'not_allowed');
select tests.act('chief_a');
select tests.err('T17.9 a reason is required', format($q$select public.followup_act(%L, %L, 'confirm_without_report', null, 'short', %L)$q$, gen_random_uuid(), tests.id('fu4'), tests.id('lr7')), 'reason_required');
select tests.jfield('T17.10 the chief confirms for a teacher without a working account', format($q$select public.followup_act(%L, %L, 'confirm_without_report', null, 'Teacher left the school', %L)$q$, gen_random_uuid(), tests.id('fu4'), tests.id('lr7')), 'state', 'compensated');
select tests.is_true('T17.11 the case is flagged "confirmed without teacher report"',
  (select confirmed_without_teacher_report from public.lesson_followups where id = tests.id('fu4')));

-- =============================================================================
-- T18. School-time deadlines (findings 7 and 15): the same rule in the docs and in the schema
-- =============================================================================
reset role;
select tests.keeptxt('fri', (select d::date::text from generate_series(current_date - 25, current_date - 12, interval '1 day') d where extract(isodow from d) = 5 limit 1));
create function tests.at(p_day text, p_time text) returns timestamptz language sql stable as $$
  select ((p_day::date + p_time::time) at time zone 'Africa/Dar_es_Salaam') $$;
create function tests.local(p_ts timestamptz) returns text language sql stable as $$
  select to_char(p_ts at time zone 'Africa/Dar_es_Salaam', 'Dy HH24:MI') $$;
select tests.is_true('T18.1 a Friday 14:00 submission with 3 school hours ends Monday 09:00 (not Friday 17:00, not Saturday)',
  tests.local(private.school_deadline(tests.id('school_a'), tests.at(tests.txt('fri'), '14:00'), 180)) = 'Mon 09:00');
select tests.is_true('T18.2 one school day (8 school hours) after Friday 14:00 is Monday 14:00',
  tests.local(private.school_deadline(tests.id('school_a'), tests.at(tests.txt('fri'), '14:00'), 480)) = 'Mon 14:00');
select tests.is_true('T18.3 two school days (16 school hours) after Friday 14:00 is Tuesday 14:00',
  tests.local(private.school_deadline(tests.id('school_a'), tests.at(tests.txt('fri'), '14:00'), 960)) = 'Tue 14:00');
select tests.is_true('T18.4 a submission on Friday evening starts counting on Monday morning',
  tests.local(private.school_deadline(tests.id('school_a'), tests.at(tests.txt('fri'), '20:00'), 180)) = 'Mon 10:30');
select tests.is_true('T18.5 a submission on Saturday starts counting on Monday morning',
  tests.local(private.school_deadline(tests.id('school_a'), tests.at((tests.txt('fri')::date + 1)::text, '10:00'), 180)) = 'Mon 10:30');
insert into public.holidays (school_id, on_date, name) values (tests.id('school_a'), tests.txt('fri')::date + 3, 'Test Monday holiday');
select tests.is_true('T18.6 a holiday is skipped: the same submission ends Tuesday 09:00',
  tests.local(private.school_deadline(tests.id('school_a'), tests.at(tests.txt('fri'), '14:00'), 180)) = 'Tue 09:00');
delete from public.holidays where name = 'Test Monday holiday';
select tests.is_true('T18.7 Saturday is not a school day by default', not private.is_school_day(tests.id('school_a'), tests.txt('fri')::date + 1));
update public.school_settings set working_days = array[1,2,3,4,5,6] where school_id = tests.id('school_a');
select tests.is_true('T18.8 a school with Saturday classes sets working_days (OQ-018): Saturday is a school day',
  private.is_school_day(tests.id('school_a'), tests.txt('fri')::date + 1));
select tests.is_true('T18.9 and the deadline follows: Friday 14:00 plus 3 school hours ends Saturday 09:00',
  tests.local(private.school_deadline(tests.id('school_a'), tests.at(tests.txt('fri'), '14:00'), 180)) = 'Sat 09:00');
update public.school_settings set working_days = array[1,2,3,4,5] where school_id = tests.id('school_a');
select tests.err('T18.10 working days must be valid ISO weekdays', format($q$update public.school_settings set working_days = array[1,8] where school_id = %L$q$, tests.id('school_a')), 'violates check constraint');
select tests.err('T18.11 the school day must end after it starts', format($q$update public.school_settings set day_end = '07:00' where school_id = %L$q$, tests.id('school_a')), 'violates check constraint');
select tests.is_true('T18.12 past the end of the calendar the function still ends and counts the rest as elapsed time',
  private.school_deadline(tests.id('school_a'), now() + interval '2000 days', 180) = now() + interval '2000 days' + interval '3 hours'
  or abs(extract(epoch from private.school_deadline(tests.id('school_a'), now() + interval '2000 days', 180) - (now() + interval '2000 days' + interval '3 hours'))) < 5);
select tests.is_true('T18.13 default chain values are one rule in school hours: attendance 3, 8, 16; lesson and document 8, 16; staff attendance 8',
  (select string_agg(record_type || ':' || level || '=' || default_sla_hours, ',' order by record_type::text, level) from public.review_chains where default_sla_hours is not null)
  = 'attendance:2=3,attendance:3=8,attendance:4=16,document:2=8,document:3=16,lesson:2=8,lesson:3=16,staff_attendance:2=8');
-- the Friday case of finding 7: with calendar counting the deputy is NOT eligible on Saturday or Sunday, only on Monday afternoon
select tests.is_true('T18.14 a Friday 14:00 attendance is not open to level 3 on Saturday 14:00',
  not (select eligible from private.review_eligibility(tests.id('school_a'), 'attendance', '{}', tests.at(tests.txt('fri'), '14:00'), tests.at((tests.txt('fri')::date + 1)::text, '14:00')) where lvl = 3));
select tests.is_true('T18.15 nor level 2 (3 school hours end Monday 09:00)',
  not (select eligible from private.review_eligibility(tests.id('school_a'), 'attendance', '{}', tests.at(tests.txt('fri'), '14:00'), tests.at((tests.txt('fri')::date + 2)::text, '14:00')) where lvl = 2));
select tests.is_true('T18.16 level 2 opens Monday 09:00 and level 3 opens Monday 14:00',
  (select eligible from private.review_eligibility(tests.id('school_a'), 'attendance', '{}', tests.at(tests.txt('fri'), '14:00'), tests.at((tests.txt('fri')::date + 3)::text, '09:00')) where lvl = 2)
  and not (select eligible from private.review_eligibility(tests.id('school_a'), 'attendance', '{}', tests.at(tests.txt('fri'), '14:00'), tests.at((tests.txt('fri')::date + 3)::text, '13:59')) where lvl = 3)
  and (select eligible from private.review_eligibility(tests.id('school_a'), 'attendance', '{}', tests.at(tests.txt('fri'), '14:00'), tests.at((tests.txt('fri')::date + 3)::text, '14:00')) where lvl = 3));
select tests.is_true('T18.17 a lesson record reaches the deputy head after 1 school day and the head after 2',
  not (select eligible from private.review_eligibility(tests.id('school_a'), 'lesson', '{}', tests.at(tests.txt('fri'), '14:00'), tests.at((tests.txt('fri')::date + 2)::text, '14:00')) where lvl = 2)
  and (select eligible from private.review_eligibility(tests.id('school_a'), 'lesson', '{}', tests.at(tests.txt('fri'), '14:00'), tests.at((tests.txt('fri')::date + 3)::text, '14:00')) where lvl = 2)
  and (select eligible from private.review_eligibility(tests.id('school_a'), 'lesson', '{}', tests.at(tests.txt('fri'), '14:00'), tests.at((tests.txt('fri')::date + 4)::text, '14:00')) where lvl = 3));
select tests.is_true('T18.18 staff attendance reaches the head after 1 school day',
  not (select eligible from private.review_eligibility(tests.id('school_a'), 'staff_attendance', '{}', tests.at(tests.txt('fri'), '14:00'), tests.at((tests.txt('fri')::date + 2)::text, '14:00')) where lvl = 2)
  and (select eligible from private.review_eligibility(tests.id('school_a'), 'staff_attendance', '{}', tests.at(tests.txt('fri'), '14:00'), tests.at((tests.txt('fri')::date + 3)::text, '14:00')) where lvl = 2));

-- =============================================================================
-- T20. Follow-up fixes (findings 8 and 9): waiver after a promise, self-exclusion, deputy only when the chief is unavailable
-- =============================================================================
reset role;
insert into public.periods (school_id, period_no, label, starts_at, ends_at) values
  (tests.id('school_a'), 11, 'P11', '18:00', '18:40'), (tests.id('school_a'), 12, 'P12', '18:40', '19:20');
select tests.keep('period_11', (select id from public.periods where school_id = tests.id('school_a') and period_no = 11));
select tests.keep('period_12', (select id from public.periods where school_id = tests.id('school_a') and period_no = 12));
insert into public.timetable_slots (school_id, term_id, stream_id, subject_id, teacher_membership_id, period_id, weekday, valid_from) values
  (tests.id('school_a'), tests.id('term_a'), tests.id('str_a2'), tests.id('subj_phys'), tests.id('m_chief_a'), tests.id('period_11'), extract(isodow from tests.d(1))::int, tests.today() - 100),
  (tests.id('school_a'), tests.id('term_a'), tests.id('str_a2'), tests.id('subj_math'), tests.id('m_st_a2'), tests.id('period_12'), extract(isodow from tests.d(1))::int, tests.today() - 100);
select tests.keep('slot11', (select id from public.timetable_slots where period_id = tests.id('period_11')));
select tests.keep('slot12', (select id from public.timetable_slots where period_id = tests.id('period_12')));
select tests.act('asstacad_a');
select tests.ok('T20.1 a missed lesson of the chief, who teaches Physics', $q$select tests.mk_lesson('lr11', 'slot11', 1, 'chief_a', 'not_taught', null, 'event', 'Sports event')$q$);
select tests.ok('T20.2 a missed lesson of a teacher who has left', $q$select tests.mk_lesson('lr12', 'slot12', 1, 'st_a2', 'not_taught', null, 'teacher_absent', 'Left the school')$q$);
select public.submit_lesson_record(gen_random_uuid(), tests.id('lr11'));
select public.submit_lesson_record(gen_random_uuid(), tests.id('lr12'));
select tests.act('deputy_a');
select public.review_lesson_record(gen_random_uuid(), tests.id('lr11'), 'approve', null, 1);
select tests.act('chief_a');
select public.review_lesson_record(gen_random_uuid(), tests.id('lr12'), 'approve', null, 1);
reset role;
select tests.keep('fu5', (select id from public.lesson_followups where lesson_record_id = tests.id('lr11')));
select tests.keep('fu6', (select id from public.lesson_followups where lesson_record_id = tests.id('lr12')));
-- self-exclusion
select tests.act('chief_a');
select tests.err('T20.3 the chief cannot request the waiver of a case about the chief own missed lesson',
  format($q$select public.followup_act(%L, %L, 'waive', null, 'Sports event cancelled the period')$q$, gen_random_uuid(), tests.id('fu5')), 'no_self_review');
select tests.act('deputy_a');
select tests.jfield('T20.4 the deputy head may request it', format($q$select public.followup_act(%L, %L, 'waive', null, 'Sports event cancelled the period')$q$, gen_random_uuid(), tests.id('fu5')), 'state', 'recorded');
select tests.act('chief_a');
select tests.err('T20.5 and the chief cannot be the second party either', format($q$select public.followup_act(%L, %L, 'waive')$q$, gen_random_uuid(), tests.id('fu5')), 'no_self_review');
-- waiver after a promise: the teacher left, no make-up will ever exist
select tests.act('asstacad_a');
select public.followup_act(gen_random_uuid(), tests.id('fu6'), 'explanation', null, 'letter');
select public.followup_act(gen_random_uuid(), tests.id('fu6'), 'promise', now() + interval '1 day');
reset role;
update public.lesson_followups set promised_at = now() - interval '2 days' where id = tests.id('fu6');
select tests.is_true('T20.6 the case is promised and overdue', (select state = 'promised' and is_overdue from public.lesson_followup_status where id = tests.id('fu6')));
select tests.act('chief_a');
select tests.jfield('T20.7 the chief requests a waiver of the overdue case', format($q$select public.followup_act(%L, %L, 'waive', null, 'Teacher left, no make-up possible')$q$, gen_random_uuid(), tests.id('fu6')), 'state', 'promised');
select tests.act('deputy_a');
select tests.jfield('T20.8 the deputy head completes it: waived, not compensated', format($q$select public.followup_act(%L, %L, 'waive')$q$, gen_random_uuid(), tests.id('fu6')), 'state', 'waived');
select tests.act('head_a');
select tests.jfield('T20.9 the head closes the waived case', format($q$select public.followup_act(%L, %L, 'close', null, 'Teacher left the school')$q$, gen_random_uuid(), tests.id('fu6')), 'state', 'closed');
-- deputy confirms only when the chief is unavailable
select tests.act('st_a1');
select tests.jfield('T20.10 the teacher reports a make-up again (case fu3)', format($q$select public.followup_act(%L, %L, 'report_makeup', null, null, %L)$q$, gen_random_uuid(), tests.id('fu3'), tests.id('lr7')), 'state', 'makeup_reported');
select tests.act('deputy_a');
select tests.err('T20.11 the deputy head cannot confirm while the chief is available', format($q$select public.followup_act(%L, %L, 'confirm')$q$, gen_random_uuid(), tests.id('fu3')), 'chief_available');
select tests.act('chief_a');
insert into public.delegations (school_id, delegator_membership_id, delegate_membership_id, declared_by_membership_id, record_types, valid_from, valid_to)
select tests.id('school_a'), tests.id('m_chief_a'), null, tests.id('m_chief_a'), array['lesson']::public.review_record_type[], tests.today() - 1, tests.today() + 1;
select tests.act('deputy_a');
select tests.jfield('T20.12 once the chief has declared unavailability the deputy head confirms', format($q$select public.followup_act(%L, %L, 'confirm')$q$, gen_random_uuid(), tests.id('fu3')), 'state', 'compensated');
reset role;
delete from public.delegations;

-- =============================================================================
-- T21. Student entity (ADR-0018): status events, guardians, derived measures, thresholds per school
-- =============================================================================
-- Fixtures (owner): stream D of school A with a class teacher and six students, 40 approved school days with marks built
-- to trigger one rule each, and one flagged student in school B. Expected flags under the default thresholds:
--   D-01 four unexcused days in a row (consecutive, and the trend drops 20 points), D-02 always present, D-03 absent on every Monday (pattern),
--   D-04 ten excused days (low rate, only when excused days count), D-05 sick on six of the last eighteen days (trend).
reset role;
create function tests.dids() returns uuid[] language sql stable as $$ select array_agg(id) from tests.ids where name like 'D-%' $$;
do $$
declare sa uuid := tests.id('school_a'); sb uuid := tests.id('school_b'); f2 uuid; pid uuid; k int; a text; sess uuid; st text;
begin
  select id into f2 from public.levels where school_id = sa and code = 'F2';
  insert into public.streams (school_id, level_id, academic_year_id, name) values (sa, f2, tests.id('year_a'), 'D') returning id into pid;
  perform tests.keep('str_a4', pid);
  perform tests.mk_user('ct_a4');
  perform tests.mk_role('school_a', 'ct_a4', 'class_teacher', 'str_a4');
  perform tests.mk_student('school_a', 'D-01', 'Dina Mosha', 'F', 'str_a4', 'year_a');
  perform tests.mk_student('school_a', 'D-02', 'Emmanuel Lyimo', 'M', 'str_a4', 'year_a');
  perform tests.mk_student('school_a', 'D-03', 'Fatuma Hassan Juma', 'F', 'str_a4', 'year_a');
  perform tests.mk_student('school_a', 'D-04', 'George Kimaro', 'M', 'str_a4', 'year_a');
  perform tests.mk_student('school_a', 'D-05', 'Halima Rajabu', 'F', 'str_a4', 'year_a');
  perform tests.mk_student('school_a', 'D-06', 'Ibrahim Mwakyusa', 'M', 'str_a4', 'year_a');
  for k in 0..39 loop
    insert into public.attendance_sessions (school_id, stream_id, day, status, revision_no, approved_revision_no, entered_by_membership_id, submitted_at, approved_at)
    values (sa, pid, tests.d(k), 'approved', 1, 1, tests.id('m_ct_a4'), now(), now()) returning id into sess;
    foreach a in array array['D-01','D-02','D-03','D-04','D-05'] loop
      st := case a
        when 'D-01' then case when k < 4 then 'truant' else 'present' end
        when 'D-03' then case when extract(isodow from tests.d(k)) = 1 then 'truant' else 'present' end
        when 'D-04' then case when k >= 30 then 'permitted' else 'present' end
        when 'D-05' then case when k < 18 and k % 3 = 2 then 'sick' else 'present' end
        else 'present' end;
      insert into public.attendance_marks (school_id, session_id, revision_no, student_id, status) values (sa, sess, 1, tests.id(a), st::public.attendance_status);
    end loop;
  end loop;
  -- school B: one student absent on the four latest days
  for k in 0..3 loop
    insert into public.attendance_sessions (school_id, stream_id, day, status, revision_no, approved_revision_no, entered_by_membership_id, submitted_at, approved_at)
    values (sb, tests.id('str_b1'), tests.d(k), 'approved', 1, 1, tests.id('m_admin_b'), now(), now()) returning id into sess;
    insert into public.attendance_marks (school_id, session_id, revision_no, student_id, status)
    values (sb, sess, 1, tests.id('B1-01'), 'truant'), (sb, sess, 1, tests.id('B1-02'), 'present');
  end loop;
  -- guardians: G1 of D-01, G2 of A1-03, G3 of D-06, GB of B1-01
  insert into public.guardians (school_id, full_name, phone_e164) values (sa, 'Mama Dina', '+255700000001') returning id into pid; perform tests.keep('g1', pid);
  insert into public.guardians (school_id, full_name, phone_e164) values (sa, 'Baba Asha', '+255700000002') returning id into pid; perform tests.keep('g2', pid);
  insert into public.guardians (school_id, full_name, phone_e164) values (sa, 'Mama Ibrahim', '+255700000003') returning id into pid; perform tests.keep('g3', pid);
  insert into public.guardians (school_id, full_name, phone_e164) values (sb, 'Baba Juma', '+255700000004') returning id into pid; perform tests.keep('gb', pid);
  insert into public.student_guardians (school_id, student_id, guardian_id, relationship, is_primary, consent_ref, consent_on) values
    (sa, tests.id('D-01'), tests.id('g1'), 'mother', true, 'FORM-2027-014', tests.today() - 30),
    (sa, tests.id('A1-03'), tests.id('g2'), 'father', true, null, null),
    (sa, tests.id('D-06'), tests.id('g3'), 'mother', true, 'FORM-2027-020', tests.today() - 30),
    (sb, tests.id('B1-01'), tests.id('gb'), 'father', true, null, null);
  insert into public.student_flag_dismissals (school_id, student_id, dismissed_on, reason, dismissed_by_membership_id)
  values (sb, tests.id('B1-01'), tests.today(), 'Parent visited the school today', tests.id('m_admin_b'));
end $$;
select tests.pass('T21.0 fixtures built: stream D, 6 students, 40 approved days of marks, guardians, a flagged student in school B');

-- Structure
select tests.is_true('T21.1 the full name is generated from the name parts (first, optional middle, last)',
  (select full_name = 'Fatuma Hassan Juma' and middle_name = 'Hassan' from public.students where id = tests.id('D-03'))
  and (select full_name = 'Dina Mosha' and middle_name is null from public.students where id = tests.id('D-01')));
select tests.err('T21.2 a student cannot be created as already transferred', format($q$insert into public.students (school_id, admission_no, first_name, last_name, sex, status) values (%L, 'Z-1', 'Zed', 'Zuri', 'M', 'transferred')$q$, tests.id('school_a')), 'new_student_must_be_active');
select tests.err('T21.3 a student without a first event cannot be committed',
  format($q$do $d$ begin insert into public.students (school_id, admission_no, first_name, last_name, sex) values (%L, 'Z-2', 'Zed', 'Zuri', 'M'); set constraints students_need_first_event immediate; end $d$$q$, tests.id('school_a')), 'student_without_first_event');
select tests.is_true('T21.4 the settings row of every school exists, created with the school',
  (select count(*) from public.student_measure_settings) = (select count(*) from public.schools));
select tests.is_true('T21.5 punctuality is not measured: the student attendance status has no late value (decision in derived-student-measures.md)',
  (select array_agg(e.enumlabel::text order by e.enumsortorder) from pg_enum e where e.enumtypid = 'public.attendance_status'::regtype) = array['present','truant','permitted','sick']);
select tests.is_true('T21.6 derived data is computed, not stored: no materialized view and no measure column in a base table',
  not exists (select 1 from pg_matviews)
  and not exists (select 1 from information_schema.columns c join information_schema.tables t using (table_schema, table_name)
                  where c.table_schema = 'public' and t.table_type = 'BASE TABLE'
                    and c.column_name ~ '(attendance_rate|at_risk|streak|_flag$|rate_pct)' and c.table_name <> 'student_measure_settings'));
select tests.is_true('T21.7 thresholds are read from the settings table, not typed in the views',
  pg_get_viewdef('public.student_attendance_signals'::regclass) like '%consecutive_absence_days%'
  and pg_get_viewdef('public.student_attendance_signals'::regclass) like '%pattern_share_pct%'
  and pg_get_viewdef('public.student_attendance_signals'::regclass) like '%trend_drop_points%'
  and pg_get_viewdef('public.student_at_risk'::regclass) like '%rate_floor_pct%'
  and pg_get_viewdef('public.student_term_attendance'::regclass) like '%rate_excludes_excused%');

-- Who reads students: the class teacher sees only the own stream
select tests.act('ct_a4');
select tests.rows('T21.8 the class teacher of stream D reads the five students of stream D and the sixth', $q$select 1 from public.students where admission_no like 'D-%'$q$, 6);
select tests.rows('T21.9 and no student of another stream', $q$select 1 from public.students where admission_no not like 'D-%'$q$, 0);
select tests.act('ct_a1');
select tests.rows('T21.10 the class teacher of stream A reads none of stream D', $q$select 1 from public.students where admission_no like 'D-%'$q$, 0);
select tests.act('st_a2');
select tests.rows('T21.11 a subject teacher reads no student of a stream where they do not teach', $q$select 1 from public.students where admission_no like 'D-%'$q$, 0);

-- Guardians: role restricted
select tests.act('admin_a', 'aal2');
select tests.rows('T21.12 the school admin reads the three guardians of school A', 'select 1 from public.guardians', 3);
select tests.act('senior_a');
select tests.rows('T21.13 a discipline master reads guardian contact (follow-up of absent students)', 'select 1 from public.guardians', 3);
select tests.act('ct_a4');
select tests.rows('T21.14 the class teacher reads the guardians of the own students only', 'select 1 from public.guardians', 2);
select tests.rows('T21.14b and the links of the own students only', 'select 1 from public.student_guardians', 2);
select tests.act('ct_a1');
select tests.is_true('T21.15 another class teacher reads only the guardian of the own stream', (select array_agg(full_name) = array['Baba Asha'] from public.guardians));
select tests.act('st_a1');
select tests.rows('T21.16 a subject teacher reads no guardian even in the stream they teach', 'select 1 from public.guardians', 0);
select tests.rows('T21.16b nor the guardian links', 'select 1 from public.student_guardians', 0);
select tests.act('chief_a');
select tests.rows('T21.17 the chief academic master reads no guardian contact', 'select 1 from public.guardians', 0);
select tests.act('plain_a');
select tests.rows('T21.18 the storekeeper reads no guardian contact', 'select 1 from public.guardians', 0);
select tests.act('ct_a4');
select tests.err('T21.19 a class teacher cannot add a guardian', format($q$insert into public.guardians (school_id, full_name, phone_e164) values (%L, 'Mama Mpya', '+255700000009')$q$, tests.id('school_a')), 'row-level security');
select tests.affected('T21.20 nor change a phone number', $q$update public.guardians set phone_e164 = '+255700000099'$q$, 0);
select tests.act('admin_a', 'aal2');
select tests.err('T21.21 a malformed phone number is refused (BR-037)', format($q$insert into public.guardians (school_id, full_name, phone_e164) values (%L, 'Mama Bad', '0700000000')$q$, tests.id('school_a')), 'violates check constraint');
select tests.err('T21.22 a student has one primary guardian at a time',
  format($q$insert into public.student_guardians (school_id, student_id, guardian_id, relationship, is_primary) values (%L, %L, %L, 'father', true)$q$, tests.id('school_a'), tests.id('D-01'), tests.id('g2')), 'duplicate key');
select tests.err('T21.23 a consent reference needs its date',
  format($q$insert into public.student_guardians (school_id, student_id, guardian_id, relationship, consent_ref) values (%L, %L, %L, 'father', 'FORM-1')$q$, tests.id('school_a'), tests.id('D-02'), tests.id('g2')), 'violates check constraint');
select tests.err('T21.24 a guardian of school B cannot be linked to a student of school A (composite key)',
  format($q$insert into public.student_guardians (school_id, student_id, guardian_id, relationship) values (%L, %L, %L, 'father')$q$, tests.id('school_a'), tests.id('D-02'), tests.id('gb')), 'violates foreign key');
select tests.err('T21.25 a guardian cannot be deleted by a user', 'delete from public.guardians', 'permission denied');

-- Status events: state machine, enrolment, audit
select tests.ok('T21.26 admission history: the school admin records a promotion of an active student',
  format($q$insert into public.student_status_events (school_id, student_id, kind, effective_on, recorded_by_membership_id) values (%L, %L, 'promoted', %L, %L)$q$,
         tests.id('school_a'), tests.id('D-06'), tests.today(), tests.id('m_admin_a')));
select tests.err('T21.27 a readmission of a student who never left is illegal',
  format($q$insert into public.student_status_events (school_id, student_id, kind, effective_on, recorded_by_membership_id) values (%L, %L, 'readmitted', %L, %L)$q$,
         tests.id('school_a'), tests.id('D-06'), tests.today(), tests.id('m_admin_a')), 'illegal_transition');
select tests.err('T21.28 a second admission is illegal',
  format($q$insert into public.student_status_events (school_id, student_id, kind, effective_on, recorded_by_membership_id) values (%L, %L, 'admission', %L, %L)$q$,
         tests.id('school_a'), tests.id('D-06'), tests.today(), tests.id('m_admin_a')), 'illegal_transition');
select tests.err('T21.29 an event dated in the future is refused',
  format($q$insert into public.student_status_events (school_id, student_id, kind, effective_on, recorded_by_membership_id) values (%L, %L, 'transfer_out', %L, %L)$q$,
         tests.id('school_a'), tests.id('D-06'), tests.today() + 3, tests.id('m_admin_a')), 'future_event');
select tests.err('T21.30 an event dated before the last one is refused',
  format($q$insert into public.student_status_events (school_id, student_id, kind, effective_on, recorded_by_membership_id) values (%L, %L, 'repeated', %L, %L)$q$,
         tests.id('school_a'), tests.id('D-06'), tests.today() - 5, tests.id('m_admin_a')), 'event_out_of_order');
select tests.ok('T21.31 a transfer out records the other school by name only',
  format($q$insert into public.student_status_events (school_id, student_id, kind, effective_on, other_school_name, reason, recorded_by_membership_id) values (%L, %L, 'transfer_out', %L, 'Tumaini Secondary', 'Family moved to Arusha', %L)$q$,
         tests.id('school_a'), tests.id('D-06'), tests.today(), tests.id('m_admin_a')));
select tests.is_true('T21.32 the student is now transferred and the enrolment ended on the event date',
  (select status = 'transferred' from public.students where id = tests.id('D-06'))
  and (select valid_to = tests.today() from public.enrolments where student_id = tests.id('D-06')));
select tests.err('T21.33 a transferred student cannot be promoted',
  format($q$insert into public.student_status_events (school_id, student_id, kind, effective_on, recorded_by_membership_id) values (%L, %L, 'promoted', %L, %L)$q$,
         tests.id('school_a'), tests.id('D-06'), tests.today(), tests.id('m_admin_a')), 'illegal_transition');
select tests.act('ct_a4');
select tests.is_true('T21.34 once the student left the roll the class teacher no longer reads that guardian',
  (select array_agg(full_name order by full_name) = array['Mama Dina'] from public.guardians));
select tests.is_true('T21.34b documented limit: the student row is not roll-dated, so the class teacher of the former stream still reads it, with the status transferred',
  (select count(*) = 1 and bool_and(status = 'transferred') from public.students where id = tests.id('D-06')));
select tests.act('admin_a', 'aal2');
select tests.err('T21.35 a reason is required for a discontinuation',
  format($q$insert into public.student_status_events (school_id, student_id, kind, effective_on, recorded_by_membership_id) values (%L, %L, 'readmitted', %L, %L), (%L, %L, 'discontinued', %L, %L)$q$,
         tests.id('school_a'), tests.id('D-06'), tests.today(), tests.id('m_admin_a'), tests.id('school_a'), tests.id('D-06'), tests.today(), tests.id('m_admin_a')), 'reason_required');
select tests.is_true('T21.35b the failed statement left the student as it was', (select status = 'transferred' from public.students where id = tests.id('D-06')));
select tests.ok('T21.36 a transferred student can be readmitted, and the history keeps both events',
  format($q$insert into public.student_status_events (school_id, student_id, kind, effective_on, recorded_by_membership_id) values (%L, %L, 'readmitted', %L, %L)$q$,
         tests.id('school_a'), tests.id('D-06'), tests.today(), tests.id('m_admin_a')));
select tests.is_true('T21.36a a readmitted student is active with no open enrolment until the school admin enrols them',
  (select status = 'active' from public.students where id = tests.id('D-06'))
  and not exists (select 1 from public.enrolments where student_id = tests.id('D-06') and valid_to is null));
select tests.ok('T21.36b readmission does not reopen the roll by itself: the school admin enrols the student again (reason readmission)',
  format($q$insert into public.enrolments (school_id, student_id, stream_id, academic_year_id, valid_from, reason) values (%L, %L, %L, %L, %L, 'readmission')$q$,
         tests.id('school_a'), tests.id('D-06'), tests.id('str_a4'), tests.id('year_a'), tests.today()));
select tests.rows('T21.37 the history of the student has admission, promotion, transfer out and readmission', format($q$select 1 from public.student_status_events where student_id = %L$q$, tests.id('D-06')), 4);
select tests.err('T21.38 events cannot be edited', $q$update public.student_status_events set reason = 'changed'$q$, 'permission denied');
select tests.err('T21.39 events cannot be deleted', 'delete from public.student_status_events', 'permission denied');
select tests.err('T21.40 the status of a student cannot be written directly', $q$update public.students set status = 'graduated'$q$, 'permission denied');
select tests.err('T21.41 the generated full name cannot be written', $q$update public.students set full_name = 'Someone Else'$q$, 'can only be updated to default');
select tests.act('ct_a4');
select tests.err('T21.42 a class teacher cannot record a status event',
  format($q$insert into public.student_status_events (school_id, student_id, kind, effective_on, recorded_by_membership_id) values (%L, %L, 'repeated', %L, %L)$q$,
         tests.id('school_a'), tests.id('D-02'), tests.today(), tests.id('m_ct_a4')), 'row-level security');
select tests.rows('T21.43 but reads the history of the own students', format($q$select 1 from public.student_status_events where student_id = %L$q$, tests.id('D-06')), 4);
select tests.act('st_a1');
select tests.rows('T21.44 a subject teacher reads no status history', 'select 1 from public.student_status_events', 0);
select tests.act('senior_a');
select tests.rows('T21.45 a discipline master reads no status history (reasons for leaving are not theirs)', 'select 1 from public.student_status_events', 0);
reset role;
select tests.is_true('T21.46 status changes are audited with kind and states only, never a name',
  exists (select 1 from public.audit_log where event = 'student.status_changed' and detail ->> 'kind' = 'transfer_out' and detail ->> 'to' = 'transferred')
  and not exists (select 1 from public.audit_log where event = 'student.status_changed' and detail ? 'student'));
select tests.err('T21.47 the enrolment overlap rule still holds (BR-017)',
  format($q$insert into public.enrolments (school_id, student_id, stream_id, academic_year_id, valid_from, reason) values (%L, %L, %L, %L, %L, 'stream_change')$q$,
         tests.id('school_a'), tests.id('D-02'), tests.id('str_a1'), tests.id('year_a'), tests.today() - 10), 'exclusion');
select tests.act('admin_a', 'aal2');
select tests.is_true('T21.48 the term and the form of an enrolment are derived from its stream and dates',
  (select level_code = 'F2' and term_no = 1 and stream_name = 'D' from public.student_enrolment_terms where student_id = tests.id('D-02')));

-- Derived measures
select tests.act('deputy_a');
select tests.is_true('T21.49 default thresholds flag the expected rules per fixture student (D-01 also trends down: 80.0 against 100.0)',
  (select string_agg(i.name || ':' || array_to_string(r.reasons, ','), ';' order by i.name)
   from public.student_at_risk r join tests.ids i on i.id = r.student_id where i.name like 'D-%')
  = 'D-01:consecutive_absence,declining_trend;D-03:truancy_pattern;D-04:low_rate;D-05:declining_trend');
select tests.is_true('T21.50 term attendance rate is present days over marked days: 30 of 40 is 75.0',
  (select attendance_rate_pct = 75.0 and marked_days = 40 and excused_days = 10 and unexcused_days = 0 from public.student_term_attendance where student_id = tests.id('D-04')));
select tests.is_true('T21.51 the current absence streak is counted from the latest marked day: 4',
  (select current_absence_streak_days = 4 and consecutive_flag from public.student_attendance_signals where student_id = tests.id('D-01')));
select tests.is_true('T21.52 a student who is always present has a streak of 0 and no flag',
  (select current_absence_streak_days = 0 and not consecutive_flag and not pattern_flag and not trend_flag from public.student_attendance_signals where student_id = tests.id('D-02'))
  and not exists (select 1 from public.student_at_risk where student_id = tests.id('D-02')));
select tests.is_true('T21.53 weekday clustering: 8 unexcused Mondays, 100 percent on weekday 1',
  (select pattern_unexcused_days = 8 and top_weekday = 1 and top_weekday_share_pct = 100 from public.student_attendance_signals where student_id = tests.id('D-03')));
select tests.is_true('T21.54 trend: 70.0 in the last 20 days against 100.0 before, a drop of 30.0',
  (select recent_rate_pct = 70.0 and previous_rate_pct = 100.0 and rate_drop_points = 30.0 from public.student_attendance_signals where student_id = tests.id('D-05')));
select tests.rows('T21.55 the deputy head reads the four flags of school A', $q$select 1 from public.student_at_risk where student_id = any (tests.dids())$q$, 4);
select tests.act('head_a');
select tests.rows('T21.56 the head teacher reads them too (approved marks)', $q$select 1 from public.student_at_risk where student_id = any (tests.dids())$q$, 4);
select tests.act('ct_a4');
select tests.rows('T21.57 the class teacher of stream D reads the flags of the own stream', $q$select 1 from public.student_at_risk where student_id = any (tests.dids())$q$, 4);
select tests.act('ct_a1');
select tests.rows('T21.58 the class teacher of another stream reads none of them', $q$select 1 from public.student_at_risk where student_id = any (tests.dids())$q$, 0);
select tests.rows('T21.58b nor the term rates', $q$select 1 from public.student_term_attendance where student_id = any (tests.dids())$q$, 0);
select tests.act('st_a1');
select tests.rows('T21.59 a subject teacher reads no derived measure', $q$select 1 from public.student_at_risk$q$, 0);
select tests.rows('T21.59b nor the signals', $q$select 1 from public.student_attendance_signals$q$, 0);
select tests.act('chief_a');
select tests.rows('T21.60 the chief academic master reads no derived measure', $q$select 1 from public.student_attendance_days$q$, 0);
select tests.act('senior_b');
select tests.is_true('T21.61 school B sees its own flag and nothing of school A',
  (select count(*) = 1 and bool_and(student_id = tests.id('B1-01')) from public.student_at_risk));
select tests.act('senior_a');
select tests.rows('T21.62 school A sees no flag of school B', format($q$select 1 from public.student_at_risk where student_id = %L$q$, tests.id('B1-01')), 0);

-- Thresholds per school
select tests.act('admin_a', 'aal2');
select tests.rows('T21.63 the school admin reads the thresholds of the own school only', 'select 1 from public.student_measure_settings', 1);
select tests.affected('T21.64 and raises the consecutive days limit to 5', $q$update public.student_measure_settings set consecutive_absence_days = 5$q$, 1);
select tests.act('deputy_a');
select tests.is_true('T21.65 the same data no longer flags D-01 as consecutive in school A (the trend reason stays)',
  (select reasons = array['declining_trend'] from public.student_at_risk where student_id = tests.id('D-01')));
select tests.act('senior_b');
select tests.is_true('T21.66 while school B keeps its own threshold and its flag (consecutive, 4 days against the default of 3)', (select reasons = array['consecutive_absence'] from public.student_at_risk));
select tests.act('admin_a', 'aal2');
select tests.affected('T21.67 the limit goes back to 3', $q$update public.student_measure_settings set consecutive_absence_days = 3$q$, 1);
select tests.affected('T21.68 counting excused days out of the rate', $q$update public.student_measure_settings set rate_excludes_excused = true$q$, 1);
select tests.act('deputy_a');
select tests.is_true('T21.69 D-04 is no longer low rate: 30 of 30 is 100.0',
  (select attendance_rate_pct = 100.0 from public.student_term_attendance where student_id = tests.id('D-04'))
  and not exists (select 1 from public.student_at_risk where student_id = tests.id('D-04')));
select tests.affected('T21.70 a deputy head cannot change thresholds', $q$update public.student_measure_settings set rate_floor_pct = 60$q$, 0);
select tests.act('admin_a', 'aal2');
select tests.affected('T21.71 the rate setting goes back', $q$update public.student_measure_settings set rate_excludes_excused = false$q$, 1);
select tests.err('T21.72 a threshold outside its range is refused', $q$update public.student_measure_settings set consecutive_absence_days = 1$q$, 'violates check constraint');
select tests.err('T21.73 a window smaller than its count is refused', $q$update public.student_measure_settings set repeated_absence_count = 30$q$, 'violates check constraint');
select tests.affected('T21.74 the school admin of A cannot change the thresholds of school B', format($q$update public.student_measure_settings set rate_floor_pct = 60 where school_id = %L$q$, tests.id('school_b')), 0);
reset role;
select tests.is_true('T21.75 a threshold change is audited by field name', exists (select 1 from public.audit_log where event = 'school.settings_changed' and detail -> 'fields' ? 'consecutive_absence_days'));

-- Dismissal
select tests.act('st_a1');
select tests.err('T21.76 a subject teacher cannot dismiss a flag',
  format($q$insert into public.student_flag_dismissals (school_id, student_id, dismissed_on, reason, dismissed_by_membership_id) values (%L, %L, current_date, 'Family has informed the school', %L)$q$,
         tests.id('school_a'), tests.id('D-01'), tests.id('m_st_a1')), 'row-level security');
select tests.act('ct_a4');
select tests.err('T21.77 a dismissal needs a real reason',
  format($q$insert into public.student_flag_dismissals (school_id, student_id, dismissed_on, reason, dismissed_by_membership_id) values (%L, %L, current_date, 'ok', %L)$q$,
         tests.id('school_a'), tests.id('D-01'), tests.id('m_ct_a4')), 'violates check constraint');
select tests.ok('T21.78 the class teacher dismisses the flag with a reason (the date is set by the database)',
  format($q$insert into public.student_flag_dismissals (school_id, student_id, dismissed_on, reason, dismissed_by_membership_id) values (%L, %L, date '2000-01-01', 'Family has informed the school', %L)$q$,
         tests.id('school_a'), tests.id('D-01'), tests.id('m_ct_a4')));
select tests.is_true('T21.79 the flag is marked dismissed, the others are not',
  (select bool_and(is_dismissed = (student_id = tests.id('D-01'))) from public.student_at_risk where student_id = any (tests.dids())));
select tests.act('ct_a1');
select tests.rows('T21.80 another class teacher reads no dismissal', 'select 1 from public.student_flag_dismissals', 0);

-- Cross-school isolation on every new table and view
do $$
declare t text; p text; n bigint; total bigint := 0;
begin
  foreach p in array array['admin_a','head_a','deputy_a','senior_a','ct_a4','st_a1','chief_a','plain_a'] loop
    perform tests.act(p, 'aal2');
    foreach t in array array['student_status_events','guardians','student_guardians','student_flag_dismissals','student_measure_settings',
                             'student_attendance_days','student_term_attendance','student_attendance_signals','student_at_risk','student_enrolment_terms'] loop
      execute format('select count(*) from public.%I where school_id = %L', t, tests.id('school_b')) into n;
      if n <> 0 then raise exception 'TEST FAILED: % sees % rows of school B in %', p, n, t; end if;
      total := total + 1;
    end loop;
  end loop;
  perform tests.pass('T21.81 eight personas of school A read zero rows of school B in the five new tables and five new views (' || total || ' reads)');
end $$;
select tests.act('admin_b', 'aal2');
select tests.is_true('T21.82 the school B admin does read the school B rows (the isolation check is not vacuous)',
  (select count(*) from public.guardians) = 1 and (select count(*) from public.student_status_events) = 2
  and (select count(*) from public.student_guardians) = 1 and (select count(*) from public.student_measure_settings) = 1);

-- Leaving the school: the student stops being flagged, pseudonymisation removes the guardians
select tests.act('admin_a', 'aal2');
select tests.ok('T21.83 D-03 transfers out',
  format($q$insert into public.student_status_events (school_id, student_id, kind, effective_on, recorded_by_membership_id) values (%L, %L, 'transfer_out', %L, %L)$q$,
         tests.id('school_a'), tests.id('D-03'), tests.today(), tests.id('m_admin_a')));
select tests.act('deputy_a');
select tests.is_true('T21.84 a student who left is no longer flagged (active students only)',
  not exists (select 1 from public.student_at_risk where student_id = tests.id('D-03')));
reset role;
select private.pseudonymise_student(tests.id('school_a'), tests.id('D-06'));
select tests.is_true('T21.85 pseudonymising a student removes the guardian link and the guardian who has no other child',
  not exists (select 1 from public.student_guardians where student_id = tests.id('D-06'))
  and not exists (select 1 from public.guardians where id = tests.id('g3'))
  and exists (select 1 from public.guardians where id = tests.id('g1')));
select tests.is_true('T21.86 the events of the student keep kind and dates but lose reason and the other school name',
  (select count(*) = 4 and bool_and(reason is null and other_school_name is null) from public.student_status_events where student_id = tests.id('D-06'))
  and (select first_name = 'Student' and full_name like 'Student %' from public.students where id = tests.id('D-06')));

-- Other readers (policy coverage): head, deputy, chief academic and a duty teacher who holds no other role
reset role;
do $$
declare m uuid;
begin
  perform tests.mk_user('duty_c');
  insert into public.memberships (school_id, profile_id, job_title) values (tests.id('school_a'), tests.id('duty_c'), 'Staff') returning id into m;
  perform tests.keep('m_duty_c', m);
  insert into public.duty_roster (school_id, membership_id, starts_on, ends_on) values (tests.id('school_a'), m, tests.today() - 1, tests.today() + 1);
end $$;
select tests.act('head_a');
select tests.rows('T21.87 the head teacher reads the six students of stream D', $q$select 1 from public.students where id = any (tests.dids())$q$, 6);
select tests.rows('T21.87b the guardians of school A (two are left after the pseudonymisation)', 'select 1 from public.guardians', 2);
select tests.rows('T21.87c and the four events of student D-06', format($q$select 1 from public.student_status_events where student_id = %L$q$, tests.id('D-06')), 4);
select tests.act('deputy_a');
select tests.rows('T21.88 the deputy head reads the six students of stream D', $q$select 1 from public.students where id = any (tests.dids())$q$, 6);
select tests.rows('T21.88b the guardians of school A', 'select 1 from public.guardians', 2);
select tests.rows('T21.88c and the four events of student D-06', format($q$select 1 from public.student_status_events where student_id = %L$q$, tests.id('D-06')), 4);
select tests.act('chief_a');
select tests.rows('T21.89 the chief academic master reads the six students of stream D (academic need)', $q$select 1 from public.students where id = any (tests.dids())$q$, 6);
select tests.rows('T21.89b but no guardian', 'select 1 from public.guardians', 0);
select tests.rows('T21.89c and no status event', 'select 1 from public.student_status_events', 0);
select tests.act('duty_c');
select tests.is_true('T21.90 the duty role alone is on duty today (the persona is not vacuous)', private.is_on_duty(tests.id('school_a')));
select tests.rows('T21.90b a duty teacher with no other role reads no student of school A', 'select 1 from public.students', 0);
select tests.rows('T21.90c no guardian, status event or at-risk row', $q$select 1 from (select 1 from public.guardians union all select 1 from public.student_status_events union all select 1 from public.student_at_risk) x$q$, 0);
select tests.act('plain_a');
select tests.rows('T21.90d a storekeeper reads no student of school A', 'select 1 from public.students', 0);

-- Only approved marks count: submitted sessions and the newest, unapproved revision of a revising session are excluded
reset role;
do $$
declare sa uuid := tests.id('school_a'); f2 uuid; pid uuid; k int; sess uuid; st text; n int;
begin
  select id into f2 from public.levels where school_id = sa and code = 'F2';
  insert into public.streams (school_id, level_id, academic_year_id, name) values (sa, f2, tests.id('year_a'), 'E') returning id into pid;
  perform tests.keep('str_a5', pid);
  perform tests.mk_student('school_a', 'E-01', 'Juma Kweka', 'M', 'str_a5', 'year_a');
  for k in 0..9 loop
    st := case when k <= 2 then 'submitted' when k = 3 then 'revising' else 'approved' end;
    insert into public.attendance_sessions (school_id, stream_id, day, status, revision_no, approved_revision_no, revision_reason, entered_by_membership_id, submitted_at, approved_at)
    values (sa, pid, tests.d(k), st::public.review_status, case when k = 3 then 2 else 1 end, case when k <= 2 then null else 1 end,
            case when k = 3 then 'Teacher corrected one mark' end, tests.id('m_admin_a'), now(), case when k <= 2 then null else now() end) returning id into sess;
    insert into public.attendance_marks (school_id, session_id, revision_no, student_id, status)
    values (sa, sess, 1, tests.id('E-01'), case when k <= 2 then 'truant' else 'present' end::public.attendance_status);
    if k = 3 then
      insert into public.attendance_marks (school_id, session_id, revision_no, student_id, status) values (sa, sess, 2, tests.id('E-01'), 'truant');
    end if;
  end loop;
  select count(*) into n from public.attendance_marks where student_id = tests.id('E-01') and status = 'truant';
  if n <> 4 then raise exception 'TEST FAILED: fixture has % truant marks, expected 4', n; end if;
  perform tests.pass('T21.91 fixtures built: student E-01 has three submitted days and a revising day, all four with a truant mark that no reviewer approved');
end $$;
select tests.act('deputy_a');
select tests.is_true('T21.92 derived days hold only approved marks: seven days, none truant (three submitted days and the revising revision 2 are out)',
  (select count(*) = 7 and count(*) filter (where status = 'truant') = 0 from public.student_attendance_days where student_id = tests.id('E-01')));
select tests.is_true('T21.93 so the streak is 0, the rate is 100.0 over seven marked days and the student is not flagged',
  (select current_absence_streak_days = 0 from public.student_attendance_signals where student_id = tests.id('E-01'))
  and (select attendance_rate_pct = 100.0 and marked_days = 7 from public.student_term_attendance where student_id = tests.id('E-01'))
  and not exists (select 1 from public.student_at_risk where student_id = tests.id('E-01')));
reset role;
update public.attendance_sessions set status = 'approved', approved_revision_no = 2, approved_at = now() where stream_id = tests.id('str_a5') and day = tests.d(3);
select tests.act('deputy_a');
select tests.is_true('T21.94 once the revision is approved its truant mark counts: one truant day and a streak of 1',
  (select count(*) = 7 and count(*) filter (where status = 'truant') = 1 from public.student_attendance_days where student_id = tests.id('E-01'))
  and (select current_absence_streak_days = 1 from public.student_attendance_signals where student_id = tests.id('E-01')));

-- A dismissed flag returns when a later absence is approved (BR-046)
select tests.is_true('T21.95 the flag of D-01 is dismissed (T21.78) and its dismissal is kept',
  (select is_dismissed from public.student_at_risk where student_id = tests.id('D-01'))
  and (select count(*) = 1 from public.student_flag_dismissals where student_id = tests.id('D-01')));
-- A session cannot be dated in the future (future_day), so the later absence is simulated the other way round: the dismissal
-- is moved to the day before the newest approved absence of D-01, as if it had been made before that absence was approved.
reset role;
update public.student_flag_dismissals set dismissed_on = tests.d(0) - 1 where student_id = tests.id('D-01');
select tests.act('deputy_a');
select tests.is_true('T21.96 an absence approved after the dismissal brings the flag back: not dismissed, reason consecutive_absence, streak 4',
  (select not is_dismissed and 'consecutive_absence' = any (reasons) from public.student_at_risk where student_id = tests.id('D-01'))
  and (select current_absence_streak_days = 4 from public.student_attendance_signals where student_id = tests.id('D-01')));
select tests.is_true('T21.97 the earlier dismissal and its reason are still on file', (select count(*) = 1 and bool_and(reason = 'Family has informed the school') from public.student_flag_dismissals where student_id = tests.id('D-01')));

reset role; select tests.summary();
