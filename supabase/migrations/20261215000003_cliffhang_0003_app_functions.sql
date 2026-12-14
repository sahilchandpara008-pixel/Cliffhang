-- Cliffhang 0003: the rest of the server functions the app and admin panel call.
-- NOT YET APPLIED to the live project. Apply only after the other chat has stopped.
-- All coin, unlock and plan writes stay on the server.

-- ---------- lock down internal helpers (only server functions call these) ----------
revoke execute on function public.coin_balance(uuid)        from public, anon, authenticated;
revoke execute on function public.has_active_plan(uuid)     from public, anon, authenticated;
revoke execute on function public.unlocks_this_month(uuid)  from public, anon, authenticated;
revoke execute on function public.cfg_int(text, int)        from public, anon, authenticated;
revoke execute on function public.cfg_bool(text, boolean)   from public, anon, authenticated;

-- Hide grown-up shows when "family safe" is on
create or replace function public.family_ok(s public.shows) returns boolean
language sql stable security definer set search_path = public as $$
  select not coalesce((select family_safe from users where id = auth.uid()), false)
      or s.age_rating not in ('U/A 16+', 'A');
$$;

-- One episode, as the app needs it, with this user's state
create or replace function public.episode_card(p_ep public.episodes, p_uid uuid, p_plan boolean)
returns jsonb language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'id', p_ep.id, 'show_id', p_ep.show_id, 'number', p_ep.number, 'title', p_ep.title,
    'duration_sec', p_ep.duration_sec, 'thumbnail_url', p_ep.thumbnail_url,
    'is_locked', p_ep.is_locked, 'price', p_ep.coin_price,
    'access', case
      when not p_ep.is_locked then 'free'
      when p_plan then 'plan'
      when exists (select 1 from episode_unlocks u where u.user_id = p_uid and u.episode_id = p_ep.id) then 'unlocked'
      else 'locked' end,
    'liked', exists (select 1 from likes l where l.user_id = p_uid and l.episode_id = p_ep.id),
    'like_count', (select count(*) from likes l where l.episode_id = p_ep.id));
$$;

create or replace function public.show_card(p_show public.shows, p_uid uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'id', p_show.id, 'title', p_show.title, 'slug', p_show.slug, 'synopsis', p_show.synopsis,
    'genres', to_jsonb(p_show.genres), 'content_warnings', to_jsonb(p_show.content_warnings),
    'age_rating', p_show.age_rating, 'language', p_show.language_tag,
    'poster_url', p_show.poster_url, 'banner_url', p_show.banner_url,
    'episode_count', (select count(*) from episodes e where e.show_id = p_show.id and e.status = 'ready'
                        and (e.release_at is null or e.release_at <= now())),
    'bookmarked', exists (select 1 from bookmarks b where b.user_id = p_uid and b.show_id = p_show.id));
$$;

-- ---------- daily check-in ----------
create or replace function public.claim_checkin() returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := require_user();
  v_last checkins%rowtype;
  v_today date := ist_today();
  v_day int;
  v_rewards jsonb := coalesce((select value from app_config where key = 'checkin_rewards'), '[20,20,20,20,20,20,100]');
  v_coins int;
begin
  perform 1 from users where id = v_uid for update;
  if not found then raise exception 'user row missing: call ensure_guest_user first'; end if;
  select * into v_last from checkins where user_id = v_uid order by date desc limit 1;
  if v_last.date = v_today then
    return jsonb_build_object('status', 'already', 'day', v_last.streak_day, 'coins', 0, 'balance', coin_balance(v_uid));
  end if;
  if v_last.date = v_today - 1 or (v_last.date is not null and not cfg_bool('checkin_reset_on_miss', true)) then
    v_day := (v_last.streak_day % 7) + 1;
  else
    v_day := 1;
  end if;
  v_coins := coalesce((v_rewards ->> (v_day - 1))::int, 0);
  insert into checkins (user_id, date, streak_day, coins_awarded) values (v_uid, v_today, v_day, v_coins);
  if v_coins > 0 then
    insert into coin_ledger (user_id, delta, reason, ref_id, idempotency_key)
    values (v_uid, v_coins, 'checkin', v_today::text, 'checkin:' || v_uid || ':' || v_today);
  end if;
  insert into analytics_events (user_id, name, props) values (v_uid, 'checkin', jsonb_build_object('day', v_day));
  return jsonb_build_object('status', 'ok', 'day', v_day, 'coins', v_coins, 'balance', coin_balance(v_uid));
end $$;

-- ---------- likes, bookmarks, progress ----------
create or replace function public.toggle_like(p_episode_id uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_uid uuid := require_user(); v_liked boolean;
begin
  if not exists (select 1 from episodes where id = p_episode_id) then raise exception 'episode not found'; end if;
  delete from likes where user_id = v_uid and episode_id = p_episode_id;
  if found then v_liked := false;
  else insert into likes (user_id, episode_id) values (v_uid, p_episode_id); v_liked := true;
  end if;
  return jsonb_build_object('liked', v_liked, 'like_count', (select count(*) from likes where episode_id = p_episode_id));
end $$;

create or replace function public.toggle_bookmark(p_show_id uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_uid uuid := require_user(); v_on boolean;
begin
  if not exists (select 1 from shows where id = p_show_id) then raise exception 'show not found'; end if;
  delete from bookmarks where user_id = v_uid and show_id = p_show_id;
  if found then v_on := false;
  else insert into bookmarks (user_id, show_id) values (v_uid, p_show_id); v_on := true;
  end if;
  return jsonb_build_object('bookmarked', v_on);
end $$;

create or replace function public.save_progress(p_episode_id uuid, p_position_sec int, p_completed boolean default false)
returns void language plpgsql security definer set search_path = public as $$
declare v_uid uuid := require_user(); v_show uuid;
begin
  select show_id into v_show from episodes where id = p_episode_id;
  if v_show is null then return; end if;
  insert into watch_progress (user_id, show_id, episode_id, position_sec, completed, updated_at)
  values (v_uid, v_show, p_episode_id, greatest(coalesce(p_position_sec, 0), 0), coalesce(p_completed, false), now())
  on conflict (user_id, show_id) do update
    set episode_id = excluded.episode_id, position_sec = excluded.position_sec,
        completed = excluded.completed, updated_at = now();
  if p_completed then
    insert into analytics_events (user_id, name, show_id, episode_id) values (v_uid, 'episode_complete', v_show, p_episode_id);
  end if;
end $$;

-- Small allow-list of app events the dashboard counts
create or replace function public.log_event(p_name text, p_show_id uuid default null, p_episode_id uuid default null, p_props jsonb default null)
returns void language plpgsql security definer set search_path = public as $$
declare v_uid uuid := require_user();
begin
  if p_name not in ('paywall_view','plan_view','plan_purchase_start','rewarded_ad_start','rewarded_ad_done',
                    'interstitial_shown','share','search','show_open','feed_view') then
    raise exception 'unknown event %', p_name;
  end if;
  insert into analytics_events (user_id, name, show_id, episode_id, props)
  values (v_uid, p_name, p_show_id, p_episode_id, case when pg_column_size(p_props) < 2000 then p_props end);
end $$;

-- ---------- browsing ----------
-- Reels-style "For you" feed: one card per show, at the episode this user should watch next.
create or replace function public.get_feed(p_limit int default 10, p_offset int default 0) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare v_uid uuid := require_user(); v_plan boolean := has_active_plan(v_uid);
begin
  return coalesce((
    select jsonb_agg(x.card order by x.ord1, x.ord2, x.ord3 desc)
    from (
      select s.trending_rank is null as ord1, coalesce(s.trending_rank, s.featured_rank, 0) as ord2,
             coalesce(s.release_at, s.created_at) as ord3,
             show_card(s, v_uid) || jsonb_build_object('episode', episode_card(e, v_uid, v_plan)) as card
      from shows s
      cross join lateral (
        select e.* from episodes e
        left join watch_progress wp on wp.user_id = v_uid and wp.show_id = s.id
        left join episodes cur on cur.id = wp.episode_id
        where e.show_id = s.id and e.status = 'ready' and (e.release_at is null or e.release_at <= now())
          and e.number >= case when cur.id is null then 1
                               when wp.completed then cur.number + 1 else cur.number end
        order by e.number limit 1
      ) e
      where show_visible(s) and family_ok(s)
      order by 1, 2, 3 desc
      limit least(greatest(p_limit, 1), 30) offset greatest(p_offset, 0)
    ) x), '[]'::jsonb);
end $$;

create or replace function public.get_home() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare v_uid uuid := require_user(); v_rows jsonb := '[]'; r home_rows%rowtype; v_items jsonb;
begin
  for r in select * from home_rows where enabled order by position loop
    if r.kind = 'continue' then
      select jsonb_agg(show_card(s, v_uid) || jsonb_build_object(
                'resume_episode_id', wp.episode_id,
                'resume_number', (select number from episodes where id = wp.episode_id),
                'position_sec', wp.position_sec) order by wp.updated_at desc)
        into v_items
        from watch_progress wp join shows s on s.id = wp.show_id
        where wp.user_id = v_uid and show_visible(s) and family_ok(s);
    else
      select jsonb_agg(c order by o1, o2 desc) into v_items from (
        select show_card(s, v_uid) as c,
               case r.kind when 'featured' then s.featured_rank when 'trending' then s.trending_rank else 0 end as o1,
               coalesce(s.release_at, s.created_at) as o2
        from shows s
        where show_visible(s) and family_ok(s)
          and case r.kind
                when 'featured' then s.featured_rank is not null
                when 'trending' then s.trending_rank is not null
                when 'genre' then r.genre = any (s.genres)
                else true end
        order by 2, 3 desc limit 20) t;
    end if;
    if v_items is not null and jsonb_array_length(v_items) > 0 then
      v_rows := v_rows || jsonb_build_object('kind', r.kind, 'title', r.title, 'items', v_items);
    end if;
  end loop;
  return v_rows;
end $$;

create or replace function public.get_show(p_show_id uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare v_uid uuid := require_user(); v_plan boolean := has_active_plan(v_uid); s shows%rowtype;
begin
  select * into s from shows where id = p_show_id;
  if not found or not (show_visible(s) or is_admin()) then return null; end if;
  return show_card(s, v_uid) || jsonb_build_object(
    'progress', (select jsonb_build_object('episode_id', episode_id, 'position_sec', position_sec, 'completed', completed)
                 from watch_progress where user_id = v_uid and show_id = s.id),
    'episodes', coalesce((select jsonb_agg(episode_card(e, v_uid, v_plan) order by e.number)
                          from episodes e where e.show_id = s.id and e.status = 'ready'
                            and (e.release_at is null or e.release_at <= now())), '[]'));
end $$;

create or replace function public.search_shows(p_q text) returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(show_card(s, auth.uid()) order by s.title), '[]')
  from (select * from shows s
        where show_visible(s) and family_ok(s) and length(trim(coalesce(p_q, ''))) >= 2
          and (s.title ilike '%' || trim(p_q) || '%' or trim(p_q) ilike any (s.genres))
        limit 30) s;
$$;

create or replace function public.my_list() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(show_card(s, auth.uid()) order by b.created_at desc), '[]')
  from bookmarks b join shows s on s.id = b.show_id
  where b.user_id = auth.uid() and show_visible(s);
$$;

create or replace function public.my_coin_history(p_limit int default 50) returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('delta', delta, 'reason', reason, 'at', created_at) order by created_at desc), '[]')
  from (select * from coin_ledger where user_id = auth.uid() order by created_at desc limit least(p_limit, 200)) c;
$$;

-- ---------- help and privacy ----------
create or replace function public.create_support_ticket(p_message text, p_contact text default null) returns bigint
language plpgsql security definer set search_path = public as $$
declare v_uid uuid := require_user(); v_id bigint;
begin
  if length(trim(coalesce(p_message, ''))) < 5 then raise exception 'message too short'; end if;
  if (select count(*) from support_tickets where user_id = v_uid and created_at > now() - interval '1 day') >= 5 then
    raise exception 'too many tickets today';
  end if;
  insert into support_tickets (user_id, message, contact)
  values (v_uid, left(trim(p_message), 4000), left(p_contact, 200)) returning id into v_id;
  return v_id;
end $$;

create or replace function public.request_account_deletion() returns void
language sql security definer set search_path = public as $$
  insert into deletion_requests (user_id) values (public.require_user())
  on conflict (user_id) do update set requested_at = now(), done_at = null;
$$;

-- ---------- called only by server webhooks (service role) ----------
-- AdMob server-side verification has already checked the signature before this runs.
create or replace function public.credit_ad_reward(p_user uuid, p_transaction_id text, p_ad_unit text default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare v_coins int := cfg_int('coins_per_ad', 20); v_id bigint;
begin
  if not exists (select 1 from users where id = p_user) then
    return jsonb_build_object('status', 'unknown_user');
  end if;
  insert into ad_reward_events (user_id, admob_transaction_id, ad_unit, reward_amount)
  values (p_user, p_transaction_id, p_ad_unit, v_coins)
  on conflict (admob_transaction_id) do nothing returning id into v_id;
  if v_id is null then return jsonb_build_object('status', 'duplicate'); end if;
  insert into coin_ledger (user_id, delta, reason, ref_id, idempotency_key)
  values (p_user, v_coins, 'ad_reward', p_transaction_id, 'ad:' || p_transaction_id);
  return jsonb_build_object('status', 'ok', 'coins', v_coins, 'balance', coin_balance(p_user));
end $$;

-- RevenueCat webhook: one event in, subscription row updated. Same event twice is ignored.
create or replace function public.apply_subscription_event(
  p_event_id text, p_user uuid, p_type text, p_product_id text, p_period_end timestamptz,
  p_price numeric default null, p_currency text default null, p_store_tx text default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare v_status text; v_id text;
begin
  insert into subscription_events (id, user_id, type, product_id, price, currency)
  values (p_event_id, p_user, p_type, p_product_id, p_price, p_currency)
  on conflict (id) do nothing returning id into v_id;
  if v_id is null then return jsonb_build_object('status', 'duplicate'); end if;
  if p_user is null or not exists (select 1 from users where id = p_user) then
    return jsonb_build_object('status', 'unknown_user');
  end if;
  v_status := case p_type
    when 'INITIAL_PURCHASE' then 'active' when 'RENEWAL' then 'active' when 'PRODUCT_CHANGE' then 'active'
    when 'UNCANCELLATION' then 'active' when 'SUBSCRIPTION_EXTENDED' then 'active'
    when 'CANCELLATION' then 'cancelled' when 'BILLING_ISSUE' then 'grace'
    when 'EXPIRATION' then 'expired' else null end;
  if v_status is null then return jsonb_build_object('status', 'ignored'); end if;
  insert into subscriptions (user_id, product_id, status, current_period_end, store_transaction_id, updated_at)
  values (p_user, coalesce(p_product_id, 'unknown'), v_status, p_period_end, p_store_tx, now())
  on conflict (user_id) do update set
    product_id = coalesce(excluded.product_id, subscriptions.product_id),
    status = excluded.status,
    current_period_end = coalesce(excluded.current_period_end, subscriptions.current_period_end),
    store_transaction_id = coalesce(excluded.store_transaction_id, subscriptions.store_transaction_id),
    updated_at = now();
  return jsonb_build_object('status', 'ok', 'plan_status', v_status);
end $$;

revoke execute on function public.credit_ad_reward(uuid, text, text) from public, anon, authenticated;
revoke execute on function public.apply_subscription_event(text, uuid, text, text, timestamptz, numeric, text, text) from public, anon, authenticated;
grant execute on function public.credit_ad_reward(uuid, text, text) to service_role;
grant execute on function public.apply_subscription_event(text, uuid, text, text, timestamptz, numeric, text, text) to service_role;

-- ---------- admin panel ----------
create or replace function public.require_admin() returns uuid
language plpgsql stable security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admins only' using errcode = '42501'; end if;
  return auth.uid();
end $$;

create or replace function public.admin_dashboard(p_days int default 7) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare v_from timestamptz;
begin
  perform require_admin();
  v_from := (ist_today() - (greatest(p_days, 1) - 1))::timestamp at time zone 'Asia/Kolkata';
  return jsonb_build_object(
    'users_total', (select count(*) from users),
    'active_plans', (select count(*) from subscriptions where status in ('active','grace','cancelled') and current_period_end > now()),
    'open_tickets', (select count(*) from support_tickets where status = 'open'),
    'pending_deletions', (select count(*) from deletion_requests where done_at is null),
    'coins_in_wallets', (select coalesce(sum(delta), 0) from coin_ledger),
    'daily', coalesce((
      select jsonb_agg(jsonb_build_object(
        'day', d.day,
        'new_users', (select count(*) from users u where (u.created_at at time zone 'Asia/Kolkata')::date = d.day),
        'active_users', (select count(distinct user_id) from analytics_events a where a.name = 'app_open' and (a.created_at at time zone 'Asia/Kolkata')::date = d.day),
        'episode_starts', (select count(*) from analytics_events a where a.name = 'episode_start' and (a.created_at at time zone 'Asia/Kolkata')::date = d.day),
        'coin_unlocks', (select count(*) from episode_unlocks e where e.method = 'coins' and (e.created_at at time zone 'Asia/Kolkata')::date = d.day),
        'ad_rewards', (select count(*) from ad_reward_events r where (r.verified_at at time zone 'Asia/Kolkata')::date = d.day),
        'checkins', (select count(*) from checkins c where c.date = d.day),
        'new_plans', (select count(*) from subscription_events s where s.type = 'INITIAL_PURCHASE' and (s.event_at at time zone 'Asia/Kolkata')::date = d.day)
      ) order by d.day)
      from (select generate_series(ist_today() - (greatest(p_days, 1) - 1), ist_today(), interval '1 day')::date as day) d), '[]'),
    'top_shows', coalesce((
      select jsonb_agg(jsonb_build_object('show_id', s.id, 'title', s.title, 'starts', t.n) order by t.n desc)
      from (select show_id, count(*) n from analytics_events where name = 'episode_start' and created_at >= v_from
            and show_id is not null group by show_id order by n desc limit 10) t
      join shows s on s.id = t.show_id), '[]'));
end $$;

-- How many people started each episode of a show (shows where viewers drop off)
create or replace function public.admin_show_funnel(p_show_id uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  perform require_admin();
  return coalesce((
    select jsonb_agg(jsonb_build_object('number', e.number, 'episode_id', e.id, 'is_locked', e.is_locked,
      'viewers', (select count(distinct a.user_id) from analytics_events a where a.episode_id = e.id and a.name = 'episode_start'),
      'completed', (select count(distinct a.user_id) from analytics_events a where a.episode_id = e.id and a.name = 'episode_complete'),
      'unlocks', (select count(*) from episode_unlocks u where u.episode_id = e.id)) order by e.number)
    from episodes e where e.show_id = p_show_id), '[]');
end $$;

create or replace function public.admin_find_users(p_q text) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  perform require_admin();
  return coalesce((
    select jsonb_agg(jsonb_build_object('id', u.id, 'auth_type', u.auth_type, 'phone', u.phone, 'email', u.email,
             'created_at', u.created_at, 'last_seen_at', u.last_seen_at, 'balance', coin_balance(u.id),
             'plan_active', has_active_plan(u.id)) order by u.last_seen_at desc)
    from (select * from users u
          where coalesce(p_q, '') = '' or u.id::text like lower(trim(p_q)) || '%'
             or u.phone ilike '%' || trim(p_q) || '%' or u.email ilike '%' || trim(p_q) || '%'
          order by u.last_seen_at desc limit 50) u), '[]');
end $$;

create or replace function public.admin_user_detail(p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  perform require_admin();
  return jsonb_build_object(
    'user', (select to_jsonb(u) from users u where u.id = p_user),
    'balance', coin_balance(p_user),
    'plan_active', has_active_plan(p_user),
    'subscription', (select to_jsonb(s) from subscriptions s where s.user_id = p_user),
    'unlocks_this_month', unlocks_this_month(p_user),
    'ledger', coalesce((select jsonb_agg(to_jsonb(c) order by c.created_at desc)
                        from (select * from coin_ledger where user_id = p_user order by created_at desc limit 100) c), '[]'),
    'unlocks', coalesce((select jsonb_agg(jsonb_build_object('episode_id', x.episode_id, 'method', x.method, 'at', x.created_at,
                          'show', s.title, 'number', e.number) order by x.created_at desc)
                        from episode_unlocks x join episodes e on e.id = x.episode_id join shows s on s.id = e.show_id
                        where x.user_id = p_user), '[]'),
    'tickets', coalesce((select jsonb_agg(to_jsonb(t) order by t.created_at desc) from support_tickets t where t.user_id = p_user), '[]'));
end $$;

-- Give (or take back, with a negative number) coins, for support cases. Always leaves a note in the ledger.
create or replace function public.admin_grant_coins(p_user uuid, p_amount int, p_note text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_admin uuid := require_admin();
begin
  if p_amount = 0 or abs(p_amount) > 10000 then raise exception 'amount must be between -10000 and 10000, not 0'; end if;
  if length(trim(coalesce(p_note, ''))) < 3 then raise exception 'a note is required'; end if;
  insert into coin_ledger (user_id, delta, reason, note, created_by, idempotency_key)
  values (p_user, p_amount, 'admin_grant', trim(p_note), v_admin, 'admin:' || gen_random_uuid());
  return jsonb_build_object('balance', coin_balance(p_user));
end $$;

-- Unlock one episode for a user without coins and without counting toward their monthly cap
create or replace function public.admin_unlock_episode(p_user uuid, p_episode_id uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform require_admin();
  insert into episode_unlocks (user_id, episode_id, method) values (p_user, p_episode_id, 'admin')
  on conflict (user_id, episode_id) do nothing;
end $$;

-- Lock or unlock a range of episodes in one go (e.g. "free up to 12")
create or replace function public.admin_set_free_count(p_show_id uuid, p_free_count int) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform require_admin();
  update shows set default_free_count = greatest(p_free_count, 0) where id = p_show_id;
  update episodes set is_locked = number > greatest(p_free_count, 0) where show_id = p_show_id;
end $$;
