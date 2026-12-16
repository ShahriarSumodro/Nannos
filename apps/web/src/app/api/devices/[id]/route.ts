import { requireUser } from "@/lib/server/auth";
import { audit, getDB, now } from "@/lib/server/db";
import { body, handle, HttpError, json, str } from "@/lib/server/http";
import { sanitizeConfig } from "@/lib/nannos-config";

export const PATCH = handle(async (req: Request, ctx: { params: Promise<{ id: string }> }) => {
  const u = await requireUser(req);
  const { id } = await ctx.params;
  const b = await body(req);
  const db = await getDB();
  const r = await db
    .prepare("UPDATE devices SET name = COALESCE(?, name), config = COALESCE(?, config), last_seen_at = ? WHERE id = ? AND user_id = ?")
    .bind(
      b.name !== undefined ? str(b.name, "Name", { max: 40 }) : null,
      b.config ? JSON.stringify(sanitizeConfig(b.config)) : null,
      now(),
      id,
      u.id,
    )
    .run();
  if (!r.meta.changes) throw new HttpError(404, "Device not found");
  return json({ ok: true });
});

export const DELETE = handle(async (req: Request, ctx: { params: Promise<{ id: string }> }) => {
  const u = await requireUser(req);
  const { id } = await ctx.params;
  const db = await getDB();
  await db.prepare("DELETE FROM devices WHERE id = ? AND user_id = ?").bind(id, u.id).run();
  await audit(db, u, "device.remove", id);
  return json({ ok: true });
});

export { OPTIONS } from "@/lib/server/cors";
