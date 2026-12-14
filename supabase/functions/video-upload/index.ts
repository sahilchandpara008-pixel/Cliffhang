// Admin only: creates the video at Bunny Stream for one episode and returns
// pre-signed details so the admin panel can upload the file straight to Bunny (TUS).
import { handle, HttpError, json, requireAdmin, serviceClient } from "../_shared/util.ts";
import { bunnyApi, libraryId, tusSignature } from "../_shared/bunny.ts";

Deno.serve(handle(async (req) => {
  await requireAdmin(req);
  const { episode_id } = await req.json().catch(() => ({}));
  if (!episode_id) throw new HttpError(400, "episode_id required");
  const svc = serviceClient();
  const { data: ep } = await svc.from("episodes").select("id, number, shows(title)").eq("id", episode_id).maybeSingle();
  if (!ep) throw new HttpError(404, "episode not found");

  // deno-lint-ignore no-explicit-any
  const title = `${(ep as any).shows?.title ?? "Show"} - Episode ${ep.number}`;
  const video = await bunnyApi(`/library/${libraryId()}/videos`, { method: "POST", body: JSON.stringify({ title }) });
  const guid = video.guid as string;
  const expires = Math.floor(Date.now() / 1000) + 24 * 3600;

  await svc.from("episodes").update({
    video_upload_id: guid, video_asset_id: guid, playback_id: null, status: "uploading",
  }).eq("id", episode_id);

  return json({
    endpoint: "https://video.bunnycdn.com/tusupload",
    video_id: guid,
    headers: {
      AuthorizationSignature: await tusSignature(guid, expires),
      AuthorizationExpire: String(expires),
      VideoId: guid,
      LibraryId: libraryId(),
    },
  });
}));
