-- Hardening after Supabase's security check.
-- 1. Everyone using the app is signed in (guests sign in anonymously, which is the
--    "authenticated" role), so the signed-out "anon" role needs none of the app's functions.
--    is_admin and show_visible stay callable because table rules use them.
-- 2. Internal helpers that only run inside other functions or triggers are not callable at all.
-- 3. Fixed search_path on the small helper functions.

do $$
declare f record;
begin
  for f in
    select p.oid::regprocedure as sig, p.proname
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.prokind = 'f'
      and p.proname not in ('is_admin', 'show_visible')
      and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')
  loop
    execute format('revoke execute on function %s from public, anon', f.sig);
  end loop;

  for f in
    select p.oid::regprocedure as sig
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.proname in ('episode_card', 'show_card', 'family_ok', 'handle_auth_user',
                        'require_admin', 'require_user', 'show_defaults', 'episode_defaults')
  loop
    execute format('revoke execute on function %s from authenticated', f.sig);
  end loop;
end $$;

-- New functions made later should not be callable by signed-out visitors either.
alter default privileges in schema public revoke execute on functions from public, anon;

alter function public.show_visible(public.shows) set search_path = public;
alter function public.ist_today() set search_path = public;
alter function public.ist_month_start() set search_path = public;
alter function public.days_until_cap_reset() set search_path = public;
alter function public.require_user() set search_path = public;
