-- COPY of the migration already applied on the live project (by the earlier chat). Do not re-run.
-- Cliffhang: server functions. All coin, unlock and plan logic lives here, never in the app.

create or replace function public.cfg_int(p_key text, p_default int) returns int
language sql stable security definer set search_path = public as $$
  select coalesce((select (value #>> '{}')::int from app_config where key = p_key), p_default);
$$;

create or replace function public.cfg_bool(p_key text, p_default boolean) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select (value #>> '{}')::boolean from app_config where key = p_key), p_default);
$$;

create or replace function public.ist_today() returns date
language sql stable as $$ select (now() at time zone 'Asia/Kolkata')::date; $$;

create or replace function public.ist_month_start() returns timestamptz
language sql stable as $$
  select date_trunc('month', now() at time zone 'Asia/Kolkata') at time zone 'Asia/Kolkata';
$$;

create or replace function public.days_until_cap_reset() returns int
language sql stable as $$
  select ((date_trunc('month', now() at time zone 'Asia/Kolkata') + interval '1 month')::date - public.ist_today());
$$;

create or replace function public.coin_balance(p_user uuid) returns int
language sql stable security definer set search_path = public as $$
  select coalesce(sum(delta), 0)::int from coin_ledger where user_id = p_user;
$$;

create or replace function public.has_active_plan(p_user uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from subscriptions
    where user_id = p_user and status in ('active','grace','cancelled')
      and current_period_end is not null and current_period_end > now());
$$;

create or replace function public.unlocks_this_month(p_user uuid) returns int
language sql stable security definer set search_path = public as $$
  select count(*)::int from episode_unlocks
  where user_id = p_user and method = 'coins' and created_at >= public.ist_month_start();
$$;

create or replace function public.require_user() returns uuid
language plpgsql stable as $$
declare v uuid := auth.uid();
begin
  if v is null then raise exception 'not signed in' using errcode = '28000'; end if;
  return v;
end $$;

create or replace function public.handle_auth_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_type text;
begin
  v_type := case when coalesce(new.is_anonymous, false) then 'guest'
                 when new.phone is not null and new.phone <> '' then 'phone'
                 else 'google' end;
  insert into users (id, auth_type, phone, email)
  values (new.id, v_type, nullif(new.phone, ''), new.email)
  on conflict (id) do update set auth_type = excluded.auth_type, phone = excluded.phone, email = excluded.email;
  return new;
end $$;

drop trigger if exists on_auth_user_change on auth.users;
create trigger on_auth_user_change after insert or update of is_anonymous, phone, email on auth.users
  for each row execute function public.handle_auth_user();

create or replace function public.get_me() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
  v_uid uuid := require_user();
  v_user users%rowtype;
  v_sub subscriptions%rowtype;
  v_cap int := cfg_int('monthly_unlock_cap', 10);
  v_used int := unlocks_this_month(v_uid);
  v_last checkins%rowtype;
  v_today date := ist_today();
  v_next int;
  v_done boolean := false;
begin
  select * into v_user from users where id = v_uid;
  select * into v_sub from subscriptions where user_id = v_uid;
  select * into v_last from checkins where user_id = v_uid order by date desc limit 1;
  if v_last.date = v_today then
    v_done := true; v_next := v_last.streak_day;
  elsif v_last.date = v_today - 1 or (v_last.date is not null and not cfg_bool('checkin_reset_on_miss', true)) then
    v_next := (v_last.streak_day % 7) + 1;
  else
    v_next := 1;
  end if;
  return jsonb_build_object(
    'user_id', v_uid,
    'auth_type', coalesce(v_user.auth_type, 'guest'),
    'phone', v_user.phone, 'email', v_user.email,
    'family_safe', coalesce(v_user.family_safe, false),
    'is_admin', is_admin(),
    'balance', coin_balance(v_uid),
    'plan', jsonb_build_object(
      'active', has_active_plan(v_uid),
      'product_id', v_sub.product_id, 'status', v_sub.status,
      'current_period_end', v_sub.current_period_end),
    'cap', jsonb_build_object('limit', v_cap, 'used', v_used, 'left', greatest(v_cap - v_used, 0),
                              'resets_in_days', days_until_cap_reset()),
    'checkin', jsonb_build_object('done_today', v_done, 'day', v_next,
                                  'rewards', (select value from app_config where key = 'checkin_rewards')),
    'config', (select jsonb_object_agg(key, value) from app_config));
end $$;

create or replace function public.ensure_guest_user(p_device_id text default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_uid uuid := require_user();
begin
  insert into users (id, device_id) values (v_uid, p_device_id)
  on conflict (id) do update set last_seen_at = now(), device_id = coalesce(excluded.device_id, users.device_id);
  insert into analytics_events (user_id, name) values (v_uid, 'app_open');
  return get_me();
end $$;

create or replace function public.set_family_safe(p_on boolean) returns void
language sql security definer set search_path = public as $$
  update users set family_safe = p_on where id = public.require_user();
$$;

create or replace function public.register_push_token(p_token text) returns void
language sql security definer set search_path = public as $$
  insert into push_tokens (token, user_id) values (p_token, public.require_user())
  on conflict (token) do update set user_id = excluded.user_id, updated_at = now();
$$;

create or replace function public.episode_defaults() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_free int;
begin
  if new.is_locked is null then
    select default_free_count into v_free from shows where id = new.show_id;
    new.is_locked := new.number > coalesce(v_free, cfg_int('default_free_episodes', 10));
  end if;
  if new.coin_price is null then new.coin_price := cfg_int('episode_price', 20); end if;
  return new;
end $$;
create trigger episodes_defaults before insert on public.episodes
  for each row execute function public.episode_defaults();

create or replace function public.show_defaults() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' and new.default_free_count is null then
    new.default_free_count := cfg_int('default_free_episodes', 10);
  end if;
  new.updated_at := now();
  return new;
end $$;
create trigger shows_defaults before insert or update on public.shows
  for each row execute function public.show_defaults();

-- p_charge = false is used to preload the next episode: it never spends coins.
create or replace function public.start_episode(p_episode_id uuid, p_charge boolean default true) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := require_user();
  v_ep episodes%rowtype;
  v_show shows%rowtype;
  v_plan boolean;
  v_cap int; v_used int; v_balance int;
  v_charged boolean := false;
  v_method text;
  v_base jsonb;
begin
  select * into v_ep from episodes where id = p_episode_id;
  if not found then return jsonb_build_object('status', 'not_found'); end if;
  select * into v_show from shows where id = v_ep.show_id;
  if not is_admin() and (v_ep.status <> 'ready' or not show_visible(v_show)
       or (v_ep.release_at is not null and v_ep.release_at > now())) then
    return jsonb_build_object('status', 'not_found');
  end if;

  v_plan := has_active_plan(v_uid);
  v_base := jsonb_build_object(
    'episode_id', v_ep.id, 'show_id', v_ep.show_id, 'number', v_ep.number,
    'is_locked_episode', v_ep.is_locked, 'price', v_ep.coin_price,
    'ads_enabled', not v_plan);

  if not v_ep.is_locked then
    v_method := 'free';
  elsif v_plan then
    v_method := 'plan';
  elsif exists (select 1 from episode_unlocks where user_id = v_uid and episode_id = v_ep.id) then
    v_method := 'unlocked';
  else
    perform 1 from users where id = v_uid for update;
    if exists (select 1 from episode_unlocks where user_id = v_uid and episode_id = v_ep.id) then
      v_method := 'unlocked';
    else
      v_cap := cfg_int('monthly_unlock_cap', 10);
      v_used := unlocks_this_month(v_uid);
      v_balance := coin_balance(v_uid);
      v_base := v_base || jsonb_build_object(
        'balance', v_balance, 'cap_limit', v_cap, 'cap_used', v_used,
        'cap_left', greatest(v_cap - v_used, 0), 'resets_in_days', days_until_cap_reset());
      if v_used >= v_cap then
        return v_base || jsonb_build_object('status', 'locked', 'reason', 'cap_reached');
      elsif v_balance < v_ep.coin_price then
        return v_base || jsonb_build_object('status', 'locked', 'reason', 'no_coins');
      elsif not p_charge then
        return v_base || jsonb_build_object('status', 'locked', 'reason', 'needs_charge');
      end if;
      if v_ep.coin_price > 0 then
        insert into coin_ledger (user_id, delta, reason, ref_id, idempotency_key)
        values (v_uid, -v_ep.coin_price, 'unlock', v_ep.id::text, 'unlock:' || v_uid || ':' || v_ep.id);
      end if;
      insert into episode_unlocks (user_id, episode_id, method) values (v_uid, v_ep.id, 'coins');
      v_charged := true;
      v_method := 'coins';
      v_base := v_base || jsonb_build_object(
        'balance', v_balance - v_ep.coin_price, 'cap_used', v_used + 1,
        'cap_left', greatest(v_cap - v_used - 1, 0));
    end if;
  end if;

  if p_charge then
    insert into analytics_events (user_id, name, show_id, episode_id, props)
    values (v_uid, 'episode_start', v_ep.show_id, v_ep.id, jsonb_build_object('method', v_method, 'number', v_ep.number));
  end if;

  return v_base || jsonb_build_object(
    'status', 'ok', 'method', v_method, 'charged', v_charged,
    'playback_id', v_ep.playback_id, 'duration_sec', v_ep.duration_sec);
end $$;
