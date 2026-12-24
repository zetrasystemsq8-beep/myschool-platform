-- pgTAP: platform admin oversight (summaries only).
begin;
create extension if not exists pgtap with schema extensions;
select * from no_plan();

create schema if not exists tests;
grant usage on schema tests to anon, authenticated;
create or replace function tests.act_as(p_uid uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', p_uid, 'role', 'authenticated')::text, true);
  perform set_config('request.jwt.claim.sub', p_uid::text, true);
  perform set_config('role', 'authenticated', true);
end $$;
create or replace function tests.act_anon() returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', '{"role":"anon"}', true);
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('role', 'anon', true);
end $$;
grant execute on function tests.act_as(uuid), tests.act_anon() to anon, authenticated;

select tests.act_as('cccccccc-0000-0000-0000-000000000001');   -- platform admin
select is((select count(*)::int from myschool.platform_overview()), 2, 'the platform admin sees every school');
select is((select students from myschool.platform_overview() where school_code = 'DEMO-A'), 2, 'with student counts');
select is((select teachers from myschool.platform_overview() where school_code = 'DEMO-A'), 1, 'teacher counts');
select is((select parents from myschool.platform_overview() where school_code = 'DEMO-A'), 1, 'parent counts');
select is((select results_shared from myschool.platform_overview() where school_code = 'DEMO-A'), 1, 'and how many result sheets are shared');
select ok((select count(*)::int from myschool.platform_school_activity('aaaaaaaa-0000-0000-0000-000000000001')) > 0, 'and the recent activity of a school');
select is(pg_get_function_result('myschool.platform_school_activity(uuid,integer)'::regprocedure),
  'TABLE(created_at timestamp with time zone, actor_role text, action text, entity_type text)', 'the activity log carries no names or details');
select is((select count(*)::int from myschool.students), 0, 'oversight does not open the student records themselves');
select is((select count(*)::int from myschool.messages), 0, 'or private messages');
reset role;

select tests.act_as('aaaaaaaa-1000-0000-0000-000000000001');   -- a school admin
select throws_ok($$select * from myschool.platform_overview()$$, '42501', null, 'a school admin cannot use the platform overview');
select throws_ok($$select * from myschool.platform_school_activity('bbbbbbbb-0000-0000-0000-000000000001')$$, '42501', null, 'or read another school''s activity');
reset role;
select tests.act_anon();
select throws_ok($$select * from myschool.platform_overview()$$, '42501', null, 'anonymous visitors cannot either');
reset role;

select * from finish();
rollback;
