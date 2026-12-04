-- pgTAP: app update / lock settings.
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

select tests.act_anon();
select is((select count(*)::int from myschool.get_app_config()), 1, 'anyone can read the update settings before signing in');
select is((select locked from myschool.get_app_config()), false, 'the app is not locked by default');
select is((select min_version from myschool.get_app_config()), '0.0.0', 'no update is forced by default');
select ok((select server_time from myschool.get_app_config()) is not null, 'the server time is included');
select throws_ok($$select * from myschool.app_config$$, '42501', null, 'the table itself is closed to visitors');
reset role;

select tests.act_as('aaaaaaaa-1000-0000-0000-000000000001');   -- even a school admin
select throws_ok($$update myschool.app_config set locked = true$$, '42501', null, 'a school admin cannot lock the app');
select throws_ok($$select * from myschool.app_config$$, '42501', null, 'or read the table directly');
reset role;

update myschool.app_config set locked = true, lock_message = 'Back soon', min_version = '2.0.0';
select tests.act_anon();
select is((select locked from myschool.get_app_config()), true, 'a lock set in the dashboard reaches everyone');
select is((select lock_message from myschool.get_app_config()), 'Back soon', 'with its message');
reset role;

select * from finish();
rollback;
