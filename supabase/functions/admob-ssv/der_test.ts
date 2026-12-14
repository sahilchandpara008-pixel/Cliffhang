import { derToRaw } from "./der.ts";

function rawToDer(raw: Uint8Array): Uint8Array {
  const int = (b: Uint8Array) => {
    let i = 0;
    while (i < b.length - 1 && b[i] === 0) i++;
    let v = b.slice(i);
    if (v[0] & 0x80) v = new Uint8Array([0, ...v]);
    return [0x02, v.length, ...v];
  };
  const body = [...int(raw.slice(0, 32)), ...int(raw.slice(32))];
  return new Uint8Array([0x30, body.length, ...body]);
}

Deno.test("Google-style DER signature verifies after conversion", async () => {
  const kp = await crypto.subtle.generateKey({ name: "ECDSA", namedCurve: "P-256" }, true, ["sign", "verify"]);
  const msg = new TextEncoder().encode("ad_network=1&ad_unit=2&reward_amount=20&transaction_id=abc&user_id=u1&key_id=3");
  for (let n = 0; n < 20; n++) {
    const raw = new Uint8Array(await crypto.subtle.sign({ name: "ECDSA", hash: "SHA-256" }, kp.privateKey, msg));
    const ok = await crypto.subtle.verify({ name: "ECDSA", hash: "SHA-256" }, kp.publicKey, derToRaw(rawToDer(raw)), msg);
    if (!ok) throw new Error("signature did not verify");
  }
});
