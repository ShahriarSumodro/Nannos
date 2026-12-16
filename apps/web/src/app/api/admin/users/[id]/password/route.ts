import { hashPassword, requireAdmin } from "@/lib/server/auth";
import { audit, getDB } from "@/lib/server/db";
import { body, handle, HttpError, json, password } from "@/lib/server/http";

/** Admin sets a new password for a user and signs them out everywhere. */
export const POST = handle(async (req: Request, ctx: { params: Promise<{ id: string }> }) => {
  const admin = await requireAdmin(req);
  const { id } = await ctx.params;
  const b = await body(req);
  const db = await getDB();
  const r = await db.prepare("UPDATE users SET password_hash = ? WHERE id = ?").bind(await hashPassword(password(b.password)), id).run();
  if (!r.meta.changes) throw new HttpError(404, "User not found");
  if (id !== admin.id) await db.prepare("DELETE FROM sessions WHERE user_id = ?").bind(id).run();
  await audit(db, admin, "user.password_reset", id);
  return json({ ok: true });
});

export { OPTIONS } from "@/lib/server/cors";
