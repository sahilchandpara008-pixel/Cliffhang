// Returns a signed Bunny Stream link for one episode, but only if the server rule
// (start_episode) says this viewer may watch it. Never spends coins itself.
import { handle, HttpError, json, userClient } from "../_shared/util.ts";
import { playbackUrls } from "../_shared/bunny.ts";

Deno.serve(handle(async (req) => {
  const { episode_id } = await req.json().catch(() => ({}));
  if (!episode_id) throw new HttpError(400, "episode_id required");
  const db = userClient(req);
  const { data, error } = await db.rpc("start_episode", { p_episode_id: episode_id, p_charge: false });
  if (error) throw new HttpError(401, error.message);
  if (data?.status !== "ok") return json({ status: data?.status ?? "error", reason: data?.reason ?? null }, 403);
  if (!data.playback_id) return json({ status: "not_ready" }, 409);

  const { data: cfg } = await db.from("app_config").select("value").eq("key", "playback_token_ttl_sec").maybeSingle();
  const ttl = Number(cfg?.value ?? 21600);
  const urls = await playbackUrls(data.playback_id as string, ttl);
  return json({ status: "ok", hls_url: urls.hls, thumbnail_url: urls.thumb, expires_in: ttl });
}));
