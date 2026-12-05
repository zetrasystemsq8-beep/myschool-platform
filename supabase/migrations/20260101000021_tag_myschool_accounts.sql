-- 21: mark every account that MySchool created, so MySchool accounts can always be told apart from other apps
-- sharing the same Supabase project. The mark is invisible to users and never changes anyone's email:
--   auth.users.raw_app_meta_data = {"myschool": true}
-- (Student sign-in addresses also end in @students.myschool.local.)
create or replace function ms_private.tag_auth_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update auth.users
     set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb) || jsonb_build_object('myschool', true)
   where id = new.id and not coalesce(raw_app_meta_data @> '{"myschool": true}'::jsonb, false);
  return null;
end $$;
revoke all on function ms_private.tag_auth_user() from public, anon, authenticated;

create trigger tag_auth_user after insert on myschool.profiles
  for each row execute function ms_private.tag_auth_user();

-- mark the accounts that already exist
update auth.users u
   set raw_app_meta_data = coalesce(u.raw_app_meta_data, '{}'::jsonb) || jsonb_build_object('myschool', true)
 where exists (select 1 from myschool.profiles p where p.id = u.id)
   and not coalesce(u.raw_app_meta_data @> '{"myschool": true}'::jsonb, false);
