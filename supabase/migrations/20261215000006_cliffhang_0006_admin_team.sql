-- Cliffhang 0006: let admins see and manage the admin team from the panel.
create policy admins_insert on public.admins for insert with check (public.is_admin());
create policy admins_delete on public.admins for delete using (public.is_admin() and user_id <> auth.uid());

create or replace function public.admin_list_admins() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  perform require_admin();
  return coalesce((select jsonb_agg(jsonb_build_object('user_id', a.user_id, 'email', u.email, 'role', a.role, 'created_at', a.created_at,
                    'is_me', a.user_id = auth.uid()) order by a.created_at)
                   from admins a left join auth.users u on u.id = a.user_id), '[]');
end $$;

-- The person must first have a login (Supabase > Authentication > Add user).
create or replace function public.admin_add_admin(p_email text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_id uuid;
begin
  perform require_admin();
  select id into v_id from auth.users where lower(email) = lower(trim(p_email)) limit 1;
  if v_id is null then raise exception 'No login with that email. Create it in Supabase > Authentication first.'; end if;
  insert into admins (user_id) values (v_id) on conflict (user_id) do nothing;
  return jsonb_build_object('user_id', v_id);
end $$;
