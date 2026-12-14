// Admin only: permanently deletes a user who asked for account deletion.
// Removing the login also removes every row that belongs to the user (cascade).
import { handle, HttpError, json, requireAdmin, serviceClient } from "../_shared/util.ts";

Deno.serve(handle(async (req) => {
  await requireAdmin(req);
  const { user_id } = await req.json().catch(() => ({}));
  if (!user_id) throw new HttpError(400, "user_id required");
  const svc = serviceClient();
  const { data: reqRow } = await svc.from("deletion_requests").select("user_id").eq("user_id", user_id).maybeSingle();
  if (!reqRow) throw new HttpError(404, "no deletion request for this user");
  const { error } = await svc.auth.admin.deleteUser(user_id);
  if (error) throw error;
  return json({ deleted: true });
}));
