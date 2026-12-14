// RevenueCat sends plan events here. The Authorization header must equal REVENUECAT_WEBHOOK_AUTH.
import { env, handle, HttpError, json, serviceClient, timingSafeEqual } from "../_shared/util.ts";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

Deno.serve(handle(async (req) => {
  const auth = req.headers.get("Authorization") ?? "";
  if (!timingSafeEqual(auth, env("REVENUECAT_WEBHOOK_AUTH"))) throw new HttpError(401, "unauthorised");
  const { event } = await req.json();
  if (!event?.id) throw new HttpError(400, "no event");
  // The app logs in to RevenueCat with the Supabase user id, so app_user_id is our user id.
  const candidates = [event.app_user_id, event.original_app_user_id, ...(event.aliases ?? [])];
  const userId = candidates.find((x: string) => typeof x === "string" && UUID.test(x)) ?? null;
  const { data, error } = await serviceClient().rpc("apply_subscription_event", {
    p_event_id: event.id,
    p_user: userId,
    p_type: event.type,
    p_product_id: event.product_id ?? null,
    p_period_end: event.expiration_at_ms ? new Date(event.expiration_at_ms).toISOString() : null,
    p_price: event.price_in_purchased_currency ?? event.price ?? null,
    p_currency: event.currency ?? null,
    p_store_tx: event.transaction_id ?? null,
  });
  if (error) throw error;
  return json(data);
}));
