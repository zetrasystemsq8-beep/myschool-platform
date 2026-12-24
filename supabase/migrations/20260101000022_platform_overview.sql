-- 22: the platform ("super") admin can oversee every school WITHOUT reading student records or private messages.
-- They get per-school summary figures and a plain activity log (what happened and when, no names, no details).
create or replace function myschool.platform_overview()
returns table (school_id uuid, school_code text, name text, city text, state text, is_active boolean, is_listed boolean,
               created_at timestamptz, admins integer, teachers integer, parents integer, students integer,
               results_waiting integer, results_shared integer, open_reports integer, last_activity timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not ms_private.is_platform_admin() then raise exception 'not allowed' using errcode = '42501'; end if;
  return query
  select s.id, s.school_code, s.name, s.city, s.state, s.is_active, s.is_listed, s.created_at,
         (select count(*)::int from myschool.school_members m where m.school_id = s.id and m.role = 'school_admin' and m.status = 'active'),
         (select count(*)::int from myschool.school_members m where m.school_id = s.id and m.role = 'teacher' and m.status = 'active'),
         (select count(*)::int from myschool.school_members m where m.school_id = s.id and m.role = 'parent' and m.status = 'active'),
         (select count(*)::int from myschool.students st where st.school_id = s.id and st.status = 'active'),
         (select count(*)::int from myschool.result_sheets r where r.school_id = s.id and r.status = 'submitted'),
         (select count(*)::int from myschool.result_sheets r where r.school_id = s.id and r.status = 'published'),
         (select count(*)::int from myschool.message_reports mr where mr.school_id = s.id and mr.status = 'open'),
         (select max(a.created_at) from myschool.audit_logs a where a.school_id = s.id)
    from myschool.schools s
   order by s.name;
end $$;

create or replace function myschool.platform_school_activity(p_school uuid, p_limit integer default 60)
returns table (created_at timestamptz, actor_role text, action text, entity_type text)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not ms_private.is_platform_admin() then raise exception 'not allowed' using errcode = '42501'; end if;
  return query
  select a.created_at, a.actor_role, a.action, a.entity_type
    from myschool.audit_logs a
   where a.school_id = p_school
   order by a.created_at desc
   limit least(greatest(coalesce(p_limit, 60), 1), 200);
end $$;

revoke all on function myschool.platform_overview(), myschool.platform_school_activity(uuid, integer) from public, anon, authenticated;
grant execute on function myschool.platform_overview(), myschool.platform_school_activity(uuid, integer) to authenticated;

notify pgrst, 'reload schema';
