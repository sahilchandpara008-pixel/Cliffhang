\set ON_ERROR_STOP 1
-- UPI pass rules (run after 10_rules_test.sql)
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
do $$ begin
  begin perform create_upi_order('weekly'); raise exception 'FAIL: order created while UPI off';
  exception when others then if sqlerrm like 'FAIL%' then raise; end if; raise notice 'ok  no orders while UPI is off'; end;
end $$;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
update payment_settings set upi_enabled = true, upi_id = 'test@upi', payee_name = 'Test Payee';
do $$ begin
  begin perform create_upi_order('weekly'); raise exception 'FAIL: order with no price';
  exception when others then if sqlerrm like 'FAIL%' then raise; end if; raise notice 'ok  no orders until a price is set'; end;
end $$;
update pass_plans set price_inr = 49 where code = 'weekly';
update pass_plans set price_inr = 149 where code = 'monthly';
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
select t_ok((get_pass_options()->>'upi_enabled')::boolean, 'pass options show UPI on');
create temp table o as select create_upi_order('weekly') j;
grant select on o to authenticated;
select t_ok((select (j->>'amount')::numeric = 49 and j->>'pa' = 'test@upi' and j->>'ref' like 'CH%' from o), 'order has amount, UPI id and reference');
select t_ok((report_upi_result((select (j->>'order_id')::uuid from o), 'SUCCESS', 'T123')->>'status') = 'submitted', 'UPI success report only marks submitted');
select t_ok(not (get_me()->'plan'->>'active')::boolean, 'app report never grants a pass');
do $$ begin
  update payment_orders set status = 'paid';
  perform t_ok(not exists (select 1 from payment_orders where status = 'paid'), 'app cannot edit orders directly');
  begin perform activate_payment((select (j->>'order_id')::uuid from o)); raise exception 'FAIL: guest activated';
  exception when insufficient_privilege then raise notice 'ok  app cannot activate a pass'; end;
end $$;
select t_ok((submit_utr((select (j->>'order_id')::uuid from o), '123456789012')->>'status') = 'submitted', 'UTR accepted');
do $$ begin
  begin perform submit_utr((select (j->>'order_id')::uuid from o), '12ab'); raise exception 'FAIL: bad utr';
  exception when others then if sqlerrm like 'FAIL%' then raise; end if; raise notice 'ok  bad UTR rejected'; end;
end $$;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select t_ok((activate_payment((select (j->>'order_id')::uuid from o), 'seen in bank')->>'status') = 'paid', 'admin marks paid');
select t_ok((activate_payment((select (j->>'order_id')::uuid from o))->>'status') = 'already_paid', 'marking paid twice does nothing');
reset role;
select t_ok((select current_period_end between now() + interval '6 days 23 hours' and now() + interval '7 days 1 hour' from subscriptions where user_id = '00000000-0000-0000-0000-0000000000b1'), 'weekly pass = 7 days');
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
select t_ok((get_me()->'plan'->>'active')::boolean, 'pass makes plan active');
create temp table o2 as select create_upi_order('monthly') j;
grant select on o2 to authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select activate_payment((select (j->>'order_id')::uuid from o2), null);
reset role;
select t_ok((select current_period_end between now() + interval '36 days 23 hours' and now() + interval '37 days 1 hour' from subscriptions where user_id = '00000000-0000-0000-0000-0000000000b1'), 'buying again adds days (7 + 30)');
set role authenticated;
select t_ok((admin_revoke_payment((select (j->>'order_id')::uuid from o2), 'refunded')->>'status') = 'revoked', 'admin can revoke');
reset role;
select t_ok((select current_period_end < now() + interval '7 days 1 hour' from subscriptions where user_id = '00000000-0000-0000-0000-0000000000b1'), 'revoke takes the 30 days back');
set role authenticated;
select t_ok((admin_payment_totals(30)->>'paid_count')::int = 1, 'totals count paid orders');
reset role;
\echo ALL UPI CHECKS PASSED
-- admin team
reset role;
update auth.users set email = 'owner@test.in' where id = '00000000-0000-0000-0000-0000000000a1';
insert into auth.users (id, email) values ('00000000-0000-0000-0000-0000000000a2', 'editor@test.in');
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select t_ok((admin_add_admin('Editor@test.in')->>'user_id') = '00000000-0000-0000-0000-0000000000a2', 'admin adds a teammate by email');
select t_ok(jsonb_array_length(admin_list_admins()) = 2, 'admin team listed');
delete from admins where user_id = '00000000-0000-0000-0000-0000000000a1';
select t_ok((select count(*) from admins) = 2, 'admin cannot remove themselves');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
do $$ begin
  begin perform admin_add_admin('x@y.z'); raise exception 'FAIL: guest added admin';
  exception when insufficient_privilege then raise notice 'ok  guest cannot add admins'; end;
end $$;
reset role;
\echo ALL ADMIN TEAM CHECKS PASSED
