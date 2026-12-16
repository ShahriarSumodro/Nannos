import { requireAdmin } from "@/lib/server/auth";
import { audit, getDB, now } from "@/lib/server/db";
import { body, handle, HttpError, json, str } from "@/lib/server/http";
import { mapOrder, type OrderRow } from "@/lib/server/orders";
import { ORDER_STATUSES } from "@/lib/nannos-config";

type Ctx = { params: Promise<{ id: string }> };

export const GET = handle(async (req: Request, ctx: Ctx) => {
  await requireAdmin(req);
  const { id } = await ctx.params;
  const db = await getDB();
  const row = await db
    .prepare("SELECT o.*, u.email AS user_email, u.name AS user_name FROM orders o JOIN users u ON u.id = o.user_id WHERE o.id = ?")
    .bind(id)
    .first<OrderRow>();
  if (!row) throw new HttpError(404, "Order not found");
  const { results } = await db
    .prepare("SELECT status, note, created_at AS createdAt FROM order_events WHERE order_id = ? ORDER BY created_at")
    .bind(id)
    .all();
  return json({ order: mapOrder(row), events: results });
});

/** Move an order through the pipeline, add notes or a tracking number. */
export const PATCH = handle(async (req: Request, ctx: Ctx) => {
  const admin = await requireAdmin(req);
  const { id } = await ctx.params;
  const b = await body(req);
  const db = await getDB();
  const row = await db.prepare("SELECT status, code FROM orders WHERE id = ?").bind(id).first<{ status: string; code: string }>();
  if (!row) throw new HttpError(404, "Order not found");
  const t = now();
  const stmts: D1PreparedStatement[] = [];
  if (b.status !== undefined && b.status !== row.status) {
    if (!(ORDER_STATUSES as readonly string[]).includes(String(b.status))) throw new HttpError(400, "Bad status");
    stmts.push(db.prepare("UPDATE orders SET status = ?, updated_at = ? WHERE id = ?").bind(b.status, t, id));
    stmts.push(
      db.prepare("INSERT INTO order_events (order_id, status, note, created_at) VALUES (?,?,?,?)")
        .bind(id, b.status, str(b.eventNote, "Note", { max: 300, optional: true }) || null, t),
    );
  }
  if (b.adminNote !== undefined)
    stmts.push(db.prepare("UPDATE orders SET admin_note = ?, updated_at = ? WHERE id = ?").bind(str(b.adminNote, "Note", { max: 2000, optional: true }) || null, t, id));
  if (b.trackingNumber !== undefined)
    stmts.push(db.prepare("UPDATE orders SET tracking_number = ?, updated_at = ? WHERE id = ?").bind(str(b.trackingNumber, "Tracking", { max: 60, optional: true }) || null, t, id));
  if (!stmts.length) throw new HttpError(400, "Nothing to update");
  await db.batch(stmts);
  await audit(db, admin, "order.update", id, JSON.stringify({ code: row.code, ...b }));
  return json({ ok: true });
});

export { OPTIONS } from "@/lib/server/cors";
