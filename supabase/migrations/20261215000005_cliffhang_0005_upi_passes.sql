-- Cliffhang 0005: UPI passes (for the direct-APK build only; the Play Store build uses Google Play Billing).
-- A pass is paid once: Weekly = 7 days, Monthly = 30 days. Buying again adds days.
-- The app can only CREATE an order and REPORT what the UPI app said. Only an admin
-- (activate_payment) can turn an order into a pass, after checking the money arrived.

create table public.pass_plans (
  code text primary key check (code in ('weekly','monthly')),
  title text not null,
  days int not null check (days > 0),
  price_inr numeric(10,2) check (price_inr is null or price_inr > 0),   -- null = price not set yet
  active boolean not null default true,
  sort int not null default 0
);
insert into public.pass_plans (code, title, days, price_inr, sort) values
  ('weekly', 'Weekly pass', 7, null, 2),
  ('monthly', 'Monthly pass', 30, null, 1);

create table public.payment_settings (
  id int primary key default 1 check (id = 1),
  upi_enabled boolean not null default false,
  upi_id text not null default '',
  payee_name text not null default '',
  order_prefix text not null default 'CH',
  updated_at timestamptz not null default now()
);
insert into public.payment_settings (id) values (1);

create table public.payment_orders (
  id uuid primary key default gen_random_uuid(),
  ref text not null unique,
  user_id uuid not null references public.users(id) on delete cascade,
  plan_code text not null references public.pass_plans(code),
  days int not null,
  amount_inr numeric(10,2) not null,
  status text not null default 'created'
    check (status in ('created','submitted','failed','cancelled','paid','revoked')),
  app_reported text,            -- what the UPI app told the phone (not trusted)
  upi_txn_id text,
  utr text,
  admin_note text,
  decided_by uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  paid_at timestamptz
);
create index payment_orders_user_idx on public.payment_orders (user_id, created_at desc);
create index payment_orders_status_idx on public.payment_orders (status, created_at desc);

create table public.payment_events (
  id bigint generated always as identity primary key,
  order_id uuid not null references public.payment_orders(id) on delete cascade,
  kind text not null,
  detail jsonb,
  actor uuid,
  created_at timestamptz not null default now()
);

alter table public.pass_plans enable row level security;
alter table public.payment_settings enable row level security;
alter table public.payment_orders enable row level security;
alter table public.payment_events enable row level security;

create policy plans_read on public.pass_plans for select using (true);
create policy plans_admin on public.pass_plans for all using (public.is_admin()) with check (public.is_admin());
create policy paysettings_admin on public.payment_settings for all using (public.is_admin()) with check (public.is_admin());
create policy orders_read on public.payment_orders for select using (user_id = auth.uid() or public.is_admin());
create policy payevents_admin on public.payment_events for select using (public.is_admin());

-- What the Plans screen needs (UPI build): passes with prices, and whether UPI is on.
create or replace function public.get_pass_options() returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'upi_enabled', (select upi_enabled and upi_id <> '' from payment_settings where id = 1),
    'payee_name', (select payee_name from payment_settings where id = 1),
    'plans', coalesce((select jsonb_agg(jsonb_build_object('code', code, 'title', title, 'days', days, 'price_inr', price_inr) order by sort)
                       from pass_plans where active), '[]'));
$$;

create or replace function public.create_upi_order(p_plan text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := require_user();
  v_plan pass_plans%rowtype;
  v_set payment_settings%rowtype;
  v_ref text;
  v_id uuid;
begin
  select * into v_set from payment_settings where id = 1;
  if not v_set.upi_enabled or v_set.upi_id = '' then raise exception 'UPI payments are switched off'; end if;
  select * into v_plan from pass_plans where code = p_plan and active;
  if not found then raise exception 'unknown pass'; end if;
  if v_plan.price_inr is null then raise exception 'price not set'; end if;
  if (select count(*) from payment_orders where user_id = v_uid and created_at > now() - interval '1 hour') >= 10 then
    raise exception 'too many payment attempts, try again later';
  end if;
  v_ref := v_set.order_prefix || to_char(now() at time zone 'Asia/Kolkata', 'YYMMDD')
           || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 12));
  insert into payment_orders (ref, user_id, plan_code, days, amount_inr)
  values (v_ref, v_uid, v_plan.code, v_plan.days, v_plan.price_inr) returning id into v_id;
  insert into payment_events (order_id, kind, actor) values (v_id, 'created', v_uid);
  return jsonb_build_object(
    'order_id', v_id, 'ref', v_ref, 'amount', v_plan.price_inr, 'plan', v_plan.title, 'days', v_plan.days,
    'pa', v_set.upi_id, 'pn', v_set.payee_name, 'tn', 'Cliffhang ' || v_plan.title);
end $$;

-- The app reports what the UPI app returned. This can never activate a pass.
create or replace function public.report_upi_result(p_order_id uuid, p_result text, p_txn_id text default null, p_raw text default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare v_uid uuid := require_user(); o payment_orders%rowtype; v_new text;
begin
  select * into o from payment_orders where id = p_order_id and user_id = v_uid for update;
  if not found then raise exception 'order not found'; end if;
  if o.status in ('created','cancelled','failed') then
    v_new := case upper(coalesce(p_result, ''))
               when 'SUCCESS' then 'submitted' when 'SUBMITTED' then 'submitted'
               when 'FAILURE' then 'failed' when 'FAILED' then 'failed'
               else 'cancelled' end;
    update payment_orders set status = v_new, app_reported = left(p_result, 40),
      upi_txn_id = coalesce(left(p_txn_id, 100), upi_txn_id), updated_at = now() where id = o.id;
    insert into payment_events (order_id, kind, detail, actor)
    values (o.id, 'app_report', jsonb_build_object('result', left(p_result, 40), 'txn', left(p_txn_id, 100), 'raw', left(p_raw, 500)), v_uid);
    o.status := v_new;
  end if;
  return jsonb_build_object('order_id', o.id, 'ref', o.ref, 'status', o.status);
end $$;

-- The viewer can type the 12-digit UTR from their UPI app to speed up the check.
create or replace function public.submit_utr(p_order_id uuid, p_utr text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_uid uuid := require_user(); o payment_orders%rowtype; v text := regexp_replace(coalesce(p_utr, ''), '\s', '', 'g');
begin
  if v !~ '^[0-9]{12}$' then raise exception 'UTR must be 12 digits'; end if;
  select * into o from payment_orders where id = p_order_id and user_id = v_uid for update;
  if not found then raise exception 'order not found'; end if;
  if o.status in ('paid','revoked') then return jsonb_build_object('status', o.status); end if;
  update payment_orders set utr = v, status = 'submitted', updated_at = now() where id = o.id;
  insert into payment_events (order_id, kind, detail, actor) values (o.id, 'utr', jsonb_build_object('utr', v), v_uid);
  return jsonb_build_object('status', 'submitted');
end $$;

create or replace function public.my_orders() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', id, 'ref', ref, 'plan_code', plan_code, 'days', days,
           'amount', amount_inr, 'status', status, 'created_at', created_at, 'paid_at', paid_at) order by created_at desc), '[]')
  from (select * from payment_orders where user_id = auth.uid() order by created_at desc limit 20) o;
$$;

-- THE only way a UPI order becomes a pass. Admin checks the money arrived first.
create or replace function public.activate_payment(p_order_id uuid, p_note text default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_admin uuid := require_admin(); o payment_orders%rowtype; v_end timestamptz; v_cur subscriptions%rowtype;
begin
  select * into o from payment_orders where id = p_order_id for update;
  if not found then raise exception 'order not found'; end if;
  if o.status = 'paid' then return jsonb_build_object('status', 'already_paid'); end if;
  if o.status = 'revoked' then raise exception 'a revoked order cannot be marked paid'; end if;
  select * into v_cur from subscriptions where user_id = o.user_id for update;
  v_end := greatest(now(), case when v_cur.status in ('active','grace','cancelled') then coalesce(v_cur.current_period_end, now()) else now() end)
           + make_interval(days => o.days);
  insert into subscriptions (user_id, product_id, status, current_period_end, store_transaction_id, updated_at)
  values (o.user_id, 'upi_' || o.plan_code, 'active', v_end, o.ref, now())
  on conflict (user_id) do update set product_id = excluded.product_id, status = 'active',
    current_period_end = excluded.current_period_end, store_transaction_id = excluded.store_transaction_id, updated_at = now();
  update payment_orders set status = 'paid', paid_at = now(), decided_by = v_admin,
    admin_note = coalesce(p_note, admin_note), updated_at = now() where id = o.id;
  insert into payment_events (order_id, kind, detail, actor) values (o.id, 'activated', jsonb_build_object('pass_until', v_end, 'note', p_note), v_admin);
  return jsonb_build_object('status', 'paid', 'pass_until', v_end);
end $$;

-- Undo a pass (e.g. the money never arrived or was refunded). Takes the days back off.
create or replace function public.admin_revoke_payment(p_order_id uuid, p_note text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_admin uuid := require_admin(); o payment_orders%rowtype; v_end timestamptz;
begin
  if length(trim(coalesce(p_note, ''))) < 3 then raise exception 'a reason is required'; end if;
  select * into o from payment_orders where id = p_order_id for update;
  if not found then raise exception 'order not found'; end if;
  if o.status <> 'paid' then
    update payment_orders set status = 'revoked', admin_note = p_note, decided_by = v_admin, updated_at = now() where id = o.id;
  else
    update subscriptions set current_period_end = current_period_end - make_interval(days => o.days), updated_at = now()
      where user_id = o.user_id returning current_period_end into v_end;
    update subscriptions set status = 'expired' where user_id = o.user_id and current_period_end <= now();
    update payment_orders set status = 'revoked', admin_note = p_note, decided_by = v_admin, updated_at = now() where id = o.id;
  end if;
  insert into payment_events (order_id, kind, detail, actor) values (o.id, 'revoked', jsonb_build_object('note', p_note), v_admin);
  return jsonb_build_object('status', 'revoked', 'pass_until', v_end);
end $$;

create or replace function public.admin_payment_totals(p_days int default 30) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  perform require_admin();
  return (select jsonb_build_object(
    'paid_count', count(*) filter (where status = 'paid'),
    'paid_amount', coalesce(sum(amount_inr) filter (where status = 'paid'), 0),
    'waiting_count', count(*) filter (where status = 'submitted'),
    'waiting_amount', coalesce(sum(amount_inr) filter (where status = 'submitted'), 0),
    'unfinished_count', count(*) filter (where status in ('created','cancelled','failed')),
    'revoked_count', count(*) filter (where status = 'revoked'))
  from payment_orders where created_at > now() - make_interval(days => greatest(p_days, 1)));
end $$;
