import { requireUser } from "@/lib/server/auth";
import { getDB } from "@/lib/server/db";
import { handle, HttpError, json } from "@/lib/server/http";
import { mapOrder, type OrderRow } from "@/lib/server/orders";

export const GET = handle(async (req: Request, ctx: { params: Promise<{ id: string }> }) => {
  const u = await requireUser(req);
  const { id } = await ctx.params;
  const db = await getDB();
  const row = await db.prepare("SELECT * FROM orders WHERE id = ? AND user_id = ?").bind(id, u.id).first<OrderRow>();
  if (!row) throw new HttpError(404, "Order not found");
  const { results } = await db
    .prepare("SELECT status, note, created_at AS createdAt FROM order_events WHERE order_id = ? ORDER BY created_at")
    .bind(id)
    .all();
  return json({ order: mapOrder(row), events: results });
});

export { OPTIONS } from "@/lib/server/cors";
