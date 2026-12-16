import { requireUser } from "@/lib/server/auth";
import { audit, getDB, now } from "@/lib/server/db";
import { handle, HttpError, json } from "@/lib/server/http";

export const POST = handle(async (req: Request, ctx: { params: Promise<{ id: string }> }) => {
  const u = await requireUser(req);
  const { id } = await ctx.params;
  const db = await getDB();
  const row = await db.prepare("SELECT status FROM orders WHERE id = ? AND user_id = ?").bind(id, u.id).first<{ status: string }>();
  if (!row) throw new HttpError(404, "Order not found");
  if (!["requested", "confirmed"].includes(row.status))
    throw new HttpError(400, "This order is already in production and can't be cancelled here. Contact support.");
  const t = now();
  await db.batch([
    db.prepare("UPDATE orders SET status = 'cancelled', updated_at = ? WHERE id = ?").bind(t, id),
    db.prepare("INSERT INTO order_events (order_id, status, note, created_at) VALUES (?, 'cancelled', 'Cancelled by customer', ?)").bind(id, t),
  ]);
  await audit(db, u, "order.cancel", id);
  return json({ ok: true });
});

export { OPTIONS } from "@/lib/server/cors";
