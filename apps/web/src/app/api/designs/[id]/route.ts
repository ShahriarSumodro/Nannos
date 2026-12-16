import { requireUser } from "@/lib/server/auth";
import { getDB } from "@/lib/server/db";
import { handle, json } from "@/lib/server/http";

export const DELETE = handle(async (req: Request, ctx: { params: Promise<{ id: string }> }) => {
  const u = await requireUser(req);
  const { id } = await ctx.params;
  const db = await getDB();
  await db.prepare("DELETE FROM designs WHERE id = ? AND user_id = ?").bind(id, u.id).run();
  return json({ ok: true });
});

export { OPTIONS } from "@/lib/server/cors";
