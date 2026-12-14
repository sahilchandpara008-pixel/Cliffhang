-- COPY of the migration already applied on the live project (by the earlier chat). Do not re-run.
-- Cliffhang: tables, indexes and security rules

create table public.app_config (
  key text primary key,
  value jsonb not null,
  description text,
  updated_at timestamptz not null default now()
);

insert into public.app_config (key, value, description) values
  ('coins_per_ad',            '20',  'Coins credited for one rewarded ad'),
  ('episode_price',           '20',  'Default coin price of a locked episode'),
  ('monthly_unlock_cap',      '10',  'Max coin unlocks per user per calendar month (IST). Counts every coin unlock'),
  ('checkin_rewards',         '[20,20,20,20,20,20,100]', 'Coins for check-in days 1 to 7'),
  ('checkin_reset_on_miss',   'true','Missing a day sends the streak back to day 1'),
  ('default_free_episodes',   '10',  'First N episodes of a new show are free'),
  ('interstitial_every_n',    '1',   'Show a between-episode ad every N locked episodes (free users)'),
  ('skip_interstitial_after_rewarded', 'true', 'No between-episode ad right after a rewarded ad'),
  ('playback_token_ttl_sec',  '21600', 'How long a signed video link works (seconds)'),
  ('plan_weekly',  '{"product_id":"cliffhang_weekly","display_price":"PRICE NOT SET"}',  'Weekly plan (placeholder price)'),
  ('plan_monthly', '{"product_id":"cliffhang_monthly","display_price":"PRICE NOT SET"}', 'Monthly plan (placeholder price)'),
  ('support_email', '"support@example.com"', 'Shown in Help'),
  ('grievance_officer', '{"name":"","email":"","address":""}', 'IT Rules 2021 grievance officer shown in the app');

create table public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  auth_type text not null default 'guest' check (auth_type in ('guest','phone','google')),
  device_id text,
  phone text,
  email text,
  family_safe boolean not null default false,
  created_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  merged_into_user_id uuid references public.users(id)
);

create table public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null default 'admin',
  created_at timestamptz not null default now()
);

create table public.push_tokens (
  token text primary key,
  user_id uuid not null references public.users(id) on delete cascade,
  updated_at timestamptz not null default now()
);

create table public.shows (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  slug text not null unique,
  synopsis text not null default '',
  language_tag text not null default 'Hindi',
  genres text[] not null default '{}',
  content_warnings text[] not null default '{}',
  age_rating text not null default 'U/A 13+',
  poster_url text,
  banner_url text,
  trailer_episode_id uuid,
  status text not null default 'draft' check (status in ('draft','scheduled','live','unpublished')),
  release_at timestamptz,
  default_free_count int not null default 10,
  featured_rank int,
  trending_rank int,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.episodes (
  id uuid primary key default gen_random_uuid(),
  show_id uuid not null references public.shows(id) on delete cascade,
  number int not null check (number > 0),
  title text,
  video_asset_id text,
  video_upload_id text,
  playback_id text,
  thumbnail_url text,
  duration_sec int,
  is_locked boolean not null,
  coin_price int not null check (coin_price >= 0),
  status text not null default 'uploading' check (status in ('uploading','processing','ready','error')),
  release_at timestamptz,
  created_at timestamptz not null default now(),
  unique (show_id, number)
);
alter table public.shows add constraint shows_trailer_fk
  foreign key (trailer_episode_id) references public.episodes(id) on delete set null;

create table public.home_rows (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('continue','featured','new','trending','genre')),
  title text not null,
  genre text,
  position int not null default 0,
  enabled boolean not null default true
);
insert into public.home_rows (kind, title, position) values
  ('continue','Continue Watching',0), ('featured','Featured',1), ('new','New',2), ('trending','Trending',3);

create table public.likes (
  user_id uuid not null references public.users(id) on delete cascade,
  episode_id uuid not null references public.episodes(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, episode_id)
);
create table public.bookmarks (
  user_id uuid not null references public.users(id) on delete cascade,
  show_id uuid not null references public.shows(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, show_id)
);
create table public.watch_progress (
  user_id uuid not null references public.users(id) on delete cascade,
  show_id uuid not null references public.shows(id) on delete cascade,
  episode_id uuid not null references public.episodes(id) on delete cascade,
  position_sec int not null default 0,
  completed boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (user_id, show_id)
);

create table public.coin_ledger (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.users(id) on delete cascade,
  delta int not null check (delta <> 0),
  reason text not null check (reason in ('ad_reward','checkin','unlock','admin_grant','refund')),
  ref_id text,
  note text,
  created_by uuid,
  idempotency_key text not null unique,
  created_at timestamptz not null default now()
);
create index coin_ledger_user_idx on public.coin_ledger (user_id, created_at desc);

create table public.episode_unlocks (
  user_id uuid not null references public.users(id) on delete cascade,
  episode_id uuid not null references public.episodes(id) on delete cascade,
  method text not null default 'coins' check (method in ('coins','admin')),
  created_at timestamptz not null default now(),
  primary key (user_id, episode_id)
);
create index episode_unlocks_user_month_idx on public.episode_unlocks (user_id, created_at);

create table public.ad_reward_events (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.users(id) on delete cascade,
  admob_transaction_id text not null unique,
  ad_unit text,
  reward_amount int not null,
  verified_at timestamptz not null default now()
);

create table public.checkins (
  user_id uuid not null references public.users(id) on delete cascade,
  date date not null,
  streak_day int not null check (streak_day between 1 and 7),
  coins_awarded int not null,
  created_at timestamptz not null default now(),
  primary key (user_id, date)
);

create table public.subscriptions (
  user_id uuid primary key references public.users(id) on delete cascade,
  product_id text not null,
  status text not null check (status in ('active','grace','cancelled','expired')),
  current_period_end timestamptz,
  store_transaction_id text,
  updated_at timestamptz not null default now()
);
create table public.subscription_events (
  id text primary key,
  user_id uuid,
  type text not null,
  product_id text,
  price numeric,
  currency text,
  event_at timestamptz not null default now()
);

create table public.analytics_events (
  id bigint generated always as identity primary key,
  user_id uuid,
  name text not null,
  show_id uuid,
  episode_id uuid,
  props jsonb,
  created_at timestamptz not null default now()
);
create index analytics_events_name_time_idx on public.analytics_events (name, created_at);
create index analytics_events_show_idx on public.analytics_events (show_id, name);

create table public.support_tickets (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.users(id) on delete cascade,
  message text not null,
  contact text,
  status text not null default 'open' check (status in ('open','answered','closed')),
  reply text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.deletion_requests (
  user_id uuid primary key references public.users(id) on delete cascade,
  requested_at timestamptz not null default now(),
  done_at timestamptz
);

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.admins where user_id = auth.uid());
$$;

create or replace function public.show_visible(s public.shows) returns boolean
language sql stable as $$
  select (s.status = 'live' and (s.release_at is null or s.release_at <= now()))
      or (s.status = 'scheduled' and s.release_at is not null and s.release_at <= now());
$$;

alter table public.app_config        enable row level security;
alter table public.users             enable row level security;
alter table public.admins            enable row level security;
alter table public.push_tokens       enable row level security;
alter table public.shows             enable row level security;
alter table public.episodes          enable row level security;
alter table public.home_rows         enable row level security;
alter table public.likes             enable row level security;
alter table public.bookmarks         enable row level security;
alter table public.watch_progress    enable row level security;
alter table public.coin_ledger       enable row level security;
alter table public.episode_unlocks   enable row level security;
alter table public.ad_reward_events  enable row level security;
alter table public.checkins          enable row level security;
alter table public.subscriptions     enable row level security;
alter table public.subscription_events enable row level security;
alter table public.analytics_events  enable row level security;
alter table public.support_tickets   enable row level security;
alter table public.deletion_requests enable row level security;

create policy config_read  on public.app_config for select using (true);
create policy config_admin on public.app_config for all using (public.is_admin()) with check (public.is_admin());
create policy shows_read  on public.shows for select using (public.show_visible(shows) or public.is_admin());
create policy shows_admin on public.shows for all using (public.is_admin()) with check (public.is_admin());
create policy episodes_read on public.episodes for select using (
  public.is_admin() or (
    status = 'ready' and (release_at is null or release_at <= now())
    and exists (select 1 from public.shows s where s.id = show_id and public.show_visible(s))
  ));
create policy episodes_admin on public.episodes for all using (public.is_admin()) with check (public.is_admin());
create policy home_rows_read  on public.home_rows for select using (true);
create policy home_rows_admin on public.home_rows for all using (public.is_admin()) with check (public.is_admin());
create policy users_read   on public.users for select using (id = auth.uid() or public.is_admin());
create policy admins_read  on public.admins for select using (user_id = auth.uid() or public.is_admin());
create policy ledger_read  on public.coin_ledger for select using (user_id = auth.uid() or public.is_admin());
create policy unlocks_read on public.episode_unlocks for select using (user_id = auth.uid() or public.is_admin());
create policy adev_read    on public.ad_reward_events for select using (user_id = auth.uid() or public.is_admin());
create policy checkins_read on public.checkins for select using (user_id = auth.uid() or public.is_admin());
create policy subs_read    on public.subscriptions for select using (user_id = auth.uid() or public.is_admin());
create policy subev_admin  on public.subscription_events for select using (public.is_admin());
create policy events_admin on public.analytics_events for select using (public.is_admin());
create policy likes_read   on public.likes for select using (user_id = auth.uid());
create policy marks_read   on public.bookmarks for select using (user_id = auth.uid());
create policy prog_read    on public.watch_progress for select using (user_id = auth.uid());
create policy tickets_read on public.support_tickets for select using (user_id = auth.uid() or public.is_admin());
create policy tickets_admin on public.support_tickets for update using (public.is_admin()) with check (public.is_admin());
create policy deletion_read on public.deletion_requests for select using (user_id = auth.uid() or public.is_admin());
create policy deletion_admin on public.deletion_requests for update using (public.is_admin()) with check (public.is_admin());
create policy push_own     on public.push_tokens for select using (user_id = auth.uid());
