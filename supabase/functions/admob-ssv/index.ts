// AdMob rewarded-ad server-side verification callback.
// Google signs every callback; we check the signature with Google's public keys before adding coins.
import { handle, json, serviceClient } from "../_shared/util.ts";
import { b64urlToBytes, derToRaw } from "./der.ts";

const KEYS_URL = "https://www.gstatic.com/admob/reward/verifier-keys.json";
let keyCache: { at: number; keys: Map<string, CryptoKey> } | null = null;

async function googleKeys(): Promise<Map<string, CryptoKey>> {
  if (keyCache && Date.now() - keyCache.at < 6 * 3600_000) return keyCache.keys;
  const res = await fetch(KEYS_URL);
  const body = await res.json();
  const keys = new Map<string, CryptoKey>();
  for (const k of body.keys ?? []) {
    const der = Uint8Array.from(atob(k.base64), (c) => c.charCodeAt(0));
    keys.set(String(k.keyId), await crypto.subtle.importKey("spki", der, { name: "ECDSA", namedCurve: "P-256" }, false, ["verify"]));
  }
  keyCache = { at: Date.now(), keys };
  return keys;
}

Deno.serve(handle(async (req) => {
  const url = new URL(req.url);
  const query = url.search.slice(1);
  const sigAt = query.indexOf("&signature=");
  // AdMob's "verify URL" test sends a request without parameters: answer 200.
  if (sigAt < 0) return json({ ok: true, note: "no signature" });
  const message = query.slice(0, sigAt);
  const signature = url.searchParams.get("signature")!;
  const keyId = url.searchParams.get("key_id")!;
  const key = (await googleKeys()).get(keyId);
  if (!key) return json({ error: "unknown key" }, 400);
  const ok = await crypto.subtle.verify(
    { name: "ECDSA", hash: "SHA-256" }, key, derToRaw(b64urlToBytes(signature)), new TextEncoder().encode(message));
  if (!ok) return json({ error: "bad signature" }, 400);

  const userId = url.searchParams.get("user_id");
  const tx = url.searchParams.get("transaction_id");
  if (!userId || !tx) return json({ error: "missing user or transaction" }, 400);
  const { data, error } = await serviceClient().rpc("credit_ad_reward", {
    p_user: userId, p_transaction_id: tx, p_ad_unit: url.searchParams.get("ad_unit"),
  });
  if (error) throw error;
  return json(data);
}));
