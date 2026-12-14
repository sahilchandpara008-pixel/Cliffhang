-- Local rule checks for migration 0003 (run after 00_fake_supabase.sql and all migrations).
\set ON_ERROR_STOP 1
create or replace function public.t_ok(c boolean, msg text) returns void language plpgsql as $$
begin if c is not true then raise exception 'FAIL: %', msg; end if; raise notice 'ok  %', msg; end $$;
grant execute on function public.t_ok(boolean, text) to anon, authenticated, service_role;

-- people
insert into auth.users (id, is_anonymous) values
  ('00000000-0000-0000-0000-0000000000a1', false),   -- admin
  ('00000000-0000-0000-0000-0000000000b1', true),    -- guest 1
  ('00000000-0000-0000-0000-0000000000b2', true);    -- guest 2
insert into public.admins (user_id) values ('00000000-0000-0000-0000-0000000000a1');
select t_ok((select count(*) from public.users) = 3, 'auth trigger creates public.users rows');

-- admin creates content through RLS
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
insert into shows (id, title, slug, status, trending_rank) values ('10000000-0000-0000-0000-000000000001', 'Pehla Pyaar', 'pehla-pyaar', 'live', 1);
insert into shows (id, title, slug, status, age_rating) values ('10000000-0000-0000-0000-000000000002', 'Raat Ka Raaz', 'raat-ka-raaz', 'live', 'A');
insert into shows (id, title, slug, status) values ('10000000-0000-0000-0000-000000000003', 'Draft Show', 'draft-show', 'draft');
insert into episodes (show_id, number, status, playback_id)
  select '10000000-0000-0000-0000-000000000001', g, 'ready', 'pb' || g from generate_series(1, 15) g;
insert into episodes (show_id, number, status) select '10000000-0000-0000-0000-000000000002', g, 'ready' from generate_series(1, 3) g;
insert into episodes (show_id, number, status) values ('10000000-0000-0000-0000-000000000003', 1, 'ready');
select t_ok((select count(*) from episodes where show_id = '10000000-0000-0000-0000-000000000001' and not is_locked) = 10, 'first 10 episodes free by default');
select t_ok((select bool_and(coin_price = 20) from episodes), 'default price 20');
select t_ok((select (admin_dashboard(7)->>'users_total')::int) = 3, 'admin dashboard works for admin');

-- guest 1
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
select t_ok((ensure_guest_user('dev-1')->>'balance')::int = 0, 'guest starts with 0 coins');
select t_ok(jsonb_array_length(get_feed(10, 0)) = 2, 'feed shows only live shows');
select t_ok((get_feed(10,0)->0->>'title') = 'Pehla Pyaar', 'trending show first');
select t_ok((get_feed(10,0)->0->'episode'->>'number')::int = 1, 'feed starts at episode 1');
select t_ok(get_show('10000000-0000-0000-0000-000000000003') is null, 'draft show hidden');
select t_ok((select count(*) from shows) = 2, 'RLS hides draft show from guests');

do $$ begin
  begin perform admin_dashboard(7); raise exception 'FAIL: guest reached admin dashboard';
  exception when insufficient_privilege then raise notice 'ok  guest blocked from admin dashboard'; end;
  begin insert into coin_ledger (user_id, delta, reason, idempotency_key) values (auth.uid(), 999, 'admin_grant', 'x');
        raise exception 'FAIL: guest wrote coins directly';
  exception when insufficient_privilege then raise notice 'ok  guest cannot write coin_ledger'; end;
  begin perform coin_balance(auth.uid()); raise exception 'FAIL: helper callable';
  exception when insufficient_privilege then raise notice 'ok  internal helpers not callable from app'; end;
  begin perform credit_ad_reward(auth.uid(), 'fake', null); raise exception 'FAIL: guest credited own ad reward';
  exception when insufficient_privilege then raise notice 'ok  app cannot credit ad rewards'; end;
  begin perform admin_grant_coins(auth.uid(), 500, 'cheat'); raise exception 'FAIL: guest granted coins';
  exception when insufficient_privilege then raise notice 'ok  guest cannot grant coins'; end;
end $$;

-- check-in
select t_ok((claim_checkin()->>'coins')::int = 20, 'check-in day 1 gives 20');
select t_ok((claim_checkin()->>'status') = 'already', 'second check-in same day gives nothing');
select t_ok((get_me()->>'balance')::int = 20, 'balance 20 after check-in');
select t_ok((get_me()->'checkin'->>'done_today')::boolean, 'get_me shows checked in today');

-- free vs locked
select t_ok((start_episode((select id from episodes where show_id='10000000-0000-0000-0000-000000000001' and number=3))->>'method') = 'free', 'free episode plays');
select t_ok((start_episode((select id from episodes where show_id='10000000-0000-0000-0000-000000000001' and number=11), false)->>'reason') = 'needs_charge', 'preload never charges');
select t_ok((get_me()->>'balance')::int = 20, 'preload left balance alone');
select t_ok((start_episode((select id from episodes where show_id='10000000-0000-0000-0000-000000000001' and number=11))->>'method') = 'coins', 'locked episode unlocks with 20 coins');
select t_ok((start_episode((select id from episodes where show_id='10000000-0000-0000-0000-000000000001' and number=11))->>'method') = 'unlocked', 'second play is free');
select t_ok((get_me()->>'balance')::int = 0, 'charged once only');
select t_ok((start_episode((select id from episodes where show_id='10000000-0000-0000-0000-000000000001' and number=12))->>'reason') = 'no_coins', 'no coins -> locked');
select t_ok((get_show('10000000-0000-0000-0000-000000000001')->'episodes'->10->>'access') = 'unlocked', 'show page marks ep 11 unlocked');
select t_ok((get_show('10000000-0000-0000-0000-000000000001')->'episodes'->11->>'access') = 'locked', 'show page marks ep 12 locked');

-- progress moves the feed forward
select save_progress((select id from episodes where show_id='10000000-0000-0000-0000-000000000001' and number=1), 120, true);
select t_ok((get_feed(10,0)->0->'episode'->>'number')::int = 2, 'feed resumes at next episode after finishing ep 1');
select t_ok((get_home()->0->>'kind') = 'continue', 'home has continue-watching row');

-- likes, bookmarks
select t_ok((toggle_like((select id from episodes where show_id='10000000-0000-0000-0000-000000000001' and number=2))->>'liked')::boolean, 'like on');
select t_ok(not (toggle_like((select id from episodes where show_id='10000000-0000-0000-0000-000000000001' and number=2))->>'liked')::boolean, 'like off');
select t_ok((toggle_bookmark('10000000-0000-0000-0000-000000000001')->>'bookmarked')::boolean, 'bookmark on');
select t_ok(jsonb_array_length(my_list()) = 1, 'my list has the show');
select t_ok(jsonb_array_length(search_shows('pehla')) = 1, 'search finds show');

-- family safe hides the A-rated show
select set_family_safe(true);
select t_ok(jsonb_array_length(get_feed(10,0)) = 1, 'family safe hides A-rated show');
select set_family_safe(false);

-- support and deletion
select t_ok(create_support_ticket('Coins did not arrive', null) > 0, 'support ticket created');
select request_account_deletion();
select t_ok((select count(*) from deletion_requests) = 1, 'deletion request saved');

-- server-side ad reward
reset role;
set role service_role;
select t_ok((credit_ad_reward('00000000-0000-0000-0000-0000000000b1', 'tx-1', 'unit')->>'coins')::int = 20, 'verified ad gives 20 coins');
select t_ok((credit_ad_reward('00000000-0000-0000-0000-0000000000b1', 'tx-1', 'unit')->>'status') = 'duplicate', 'same ad never pays twice');
reset role;

-- streak: day 7 pays 100, a missed day resets
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b2';
select ensure_guest_user(null);
reset role;
insert into checkins (user_id, date, streak_day, coins_awarded) values ('00000000-0000-0000-0000-0000000000b2', ist_today() - 1, 6, 20);
set role authenticated;
select t_ok((claim_checkin()->>'coins')::int = 100, 'day 7 of streak gives 100');
reset role;
delete from checkins where user_id = '00000000-0000-0000-0000-0000000000b2';
delete from coin_ledger where user_id = '00000000-0000-0000-0000-0000000000b2';
insert into checkins (user_id, date, streak_day, coins_awarded) values ('00000000-0000-0000-0000-0000000000b2', ist_today() - 2, 4, 20);
set role authenticated;
select t_ok((claim_checkin()->>'day')::int = 1, 'missed day resets streak to day 1');

-- monthly cap: 10 coin unlocks, then locked even with coins
reset role;
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select admin_grant_coins('00000000-0000-0000-0000-0000000000b2', 1000, 'test grant');
insert into episodes (show_id, number, status) select '10000000-0000-0000-0000-000000000001', g, 'ready' from generate_series(16, 30) g;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b2';
do $$ declare n int; r jsonb; begin
  for n in 11..20 loop
    r := start_episode((select id from episodes where show_id='10000000-0000-0000-0000-000000000001' and number=n));
    if r->>'method' <> 'coins' then raise exception 'FAIL: unlock % gave %', n, r; end if;
  end loop;
  r := start_episode((select id from episodes where show_id='10000000-0000-0000-0000-000000000001' and number=21));
  perform t_ok(r->>'reason' = 'cap_reached', '11th coin unlock in a month is blocked by the cap');
end $$;

-- plan: everything opens, no ads
reset role;
set role service_role;
select t_ok((apply_subscription_event('ev-1', '00000000-0000-0000-0000-0000000000b2', 'INITIAL_PURCHASE', 'cliffhang_weekly', now() + interval '7 days')->>'plan_status') = 'active', 'plan purchase recorded');
select t_ok((apply_subscription_event('ev-1', '00000000-0000-0000-0000-0000000000b2', 'INITIAL_PURCHASE', 'cliffhang_weekly', now() + interval '7 days')->>'status') = 'duplicate', 'same webhook event ignored');
reset role;
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b2';
select t_ok((start_episode((select id from episodes where show_id='10000000-0000-0000-0000-000000000001' and number=25))->>'method') = 'plan', 'plan opens locked episode after cap');
select t_ok(not (start_episode((select id from episodes where show_id='10000000-0000-0000-0000-000000000001' and number=25))->>'ads_enabled')::boolean, 'no ads on a plan');
reset role;
set role service_role;
select apply_subscription_event('ev-2', '00000000-0000-0000-0000-0000000000b2', 'EXPIRATION', 'cliffhang_weekly', now() - interval '1 minute');
reset role;
set role authenticated;
select t_ok((start_episode((select id from episodes where show_id='10000000-0000-0000-0000-000000000001' and number=26))->>'reason') = 'cap_reached', 'expired plan locks again');

-- admin tools
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select admin_set_free_count('10000000-0000-0000-0000-000000000001', 12);
select t_ok((select count(*) from episodes where show_id='10000000-0000-0000-0000-000000000001' and not is_locked) = 12, 'admin can change free count');
select t_ok(jsonb_array_length(admin_show_funnel('10000000-0000-0000-0000-000000000001')) = 30, 'funnel lists all episodes');
select t_ok(jsonb_array_length(admin_find_users('')) = 3, 'admin user search');
select t_ok((admin_user_detail('00000000-0000-0000-0000-0000000000b1')->>'balance')::int = 20, 'admin sees user balance');
reset role;
\echo ALL RULE CHECKS PASSED
