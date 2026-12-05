-- pgTAP: every MySchool account is tagged; other apps' accounts are not.
begin;
create extension if not exists pgtap with schema extensions;
select * from no_plan();

select ok((select raw_app_meta_data @> '{"myschool": true}'::jsonb from auth.users where id = 'aaaaaaaa-1000-0000-0000-000000000001'),
  'an account created for MySchool carries the MySchool mark');

insert into auth.users (id, instance_id, aud, role, email)
values ('dddddddd-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'someone@other-app.example');
select ok(not coalesce((select raw_app_meta_data @> '{"myschool": true}'::jsonb from auth.users where id = 'dddddddd-0000-0000-0000-000000000001'), false),
  'an account from another app is not marked');

insert into myschool.profiles (id, full_name) values ('dddddddd-0000-0000-0000-000000000001', 'Shared Person');
select ok((select raw_app_meta_data @> '{"myschool": true}'::jsonb from auth.users where id = 'dddddddd-0000-0000-0000-000000000001'),
  'the moment someone gets a MySchool profile they are marked');
select is((select count(*)::int from auth.users where raw_app_meta_data @> '{"myschool": true}'::jsonb and email like '%@other-app.example'), 1,
  'and can then be found with the mark');

select * from finish();
rollback;
