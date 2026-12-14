// Bunny Stream calls this when a video's state changes. Signed with the library's
// Read-Only API key (HMAC-SHA256 of the raw body, lowercase hex).
import { env, handle, hmacSha256Hex, HttpError, json, serviceClient, timingSafeEqual } from "../_shared/util.ts";
import { bunnyApi, libraryId } from "../_shared/bunny.ts";

Deno.serve(handle(async (req) => {
  const raw = await req.text();
  const sig = (req.headers.get("x-bunnystream-signature") ?? "").toLowerCase();
  if ((req.headers.get("x-bunnystream-signature-algorithm") ?? "").toLowerCase() !== "hmac-sha256" || !sig) {
    throw new HttpError(401, "missing signature");
  }
  const expected = await hmacSha256Hex(env("BUNNY_READONLY_API_KEY"), raw);
  if (!timingSafeEqual(expected, sig)) throw new HttpError(401, "bad signature");

  const evt = JSON.parse(raw);
  if (String(evt.VideoLibraryId) !== String(libraryId())) return json({ ignored: "other library" });
  const guid = evt.VideoGuid as string;
  const status = Number(evt.Status);
  const svc = serviceClient();

  if (status === 3 || status === 4) {
    // 4 = first resolution ready (playable), 3 = all done. Read the length from Bunny.
    let duration: number | null = null;
    try {
      const v = await bunnyApi(`/library/${libraryId()}/videos/${guid}`);
      duration = v.length ? Math.round(Number(v.length)) : null;
    } catch (_) { /* length is optional */ }
    await svc.from("episodes").update({ playback_id: guid, status: "ready", ...(duration ? { duration_sec: duration } : {}) })
      .eq("video_asset_id", guid);
  } else if (status === 0 || status === 1 || status === 2 || status === 7) {
    await svc.from("episodes").update({ status: "processing" }).eq("video_asset_id", guid).neq("status", "ready");
  } else if (status === 5 || status === 8) {
    await svc.from("episodes").update({ status: "error" }).eq("video_asset_id", guid);
  }
  return json({ received: true });
}));
