-- 20: app update control. One row that you edit in Supabase to ask phones to update, give a grace period, or lock the app.
create table myschool.app_config (
  id             integer primary key default 1 check (id = 1),     -- exactly one row
  min_version    text not null default '0.0.0',   -- versions below this must update (after the grace period)
  latest_version text not null default '0.0.0',   -- newest version: older ones get a gentle "update available" note
  grace_until    timestamptz,                     -- until then, old versions only get a warning
  store_url      text not null default '',        -- Google Play link
  locked         boolean not null default false,  -- emergency lock / maintenance: nobody can use the app
  lock_message   text,
  update_message text,
  updated_at     timestamptz not null default now()
);
insert into myschool.app_config (id) values (1);
alter table myschool.app_config enable row level security;      -- no policies: edit it from the Supabase dashboard
revoke all on myschool.app_config from anon, authenticated;
create trigger touch_updated_at before update on myschool.app_config
  for each row execute function ms_private.touch_updated_at();

-- The app reads this before sign-in, so it is open to everyone. server_time stops a changed phone clock from skipping the grace period.
create or replace function myschool.get_app_config()
returns table (min_version text, latest_version text, grace_until timestamptz, store_url text,
               locked boolean, lock_message text, update_message text, server_time timestamptz)
language sql stable security definer set search_path = '' as $$
  select c.min_version, c.latest_version, c.grace_until, c.store_url, c.locked, c.lock_message, c.update_message, now()
    from myschool.app_config c where c.id = 1
$$;
revoke all on function myschool.get_app_config() from public, anon, authenticated;
grant execute on function myschool.get_app_config() to anon, authenticated;

notify pgrst, 'reload schema';
