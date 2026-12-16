import { requireAdmin } from "@/lib/server/auth";
import { getDB } from "@/lib/server/db";
import { handle, json } from "@/lib/server/http";
import { mapOrder, type OrderRow } from "@/lib/server/orders";
import { ORDER_STATUSES } from "@/lib/nannos-config";

export const GET = handle(async (req: Request) => {
  await requireAdmin(req);
  const url = new URL(req.url);
  const q = (url.searchParams.get("q") ?? "").trim();
  const status = url.searchParams.get("status");
  const where: string[] = [];
  const args: unknown[] = [];
  if (q) {
    where.push("(o.code LIKE ? OR u.email LIKE ? OR u.name LIKE ? OR o.ship_name LIKE ?)");
    args.push(`%${q}%`, `%${q}%`, `%${q}%`, `%${q}%`);
  }
  if (status && (ORDER_STATUSES as readonly string[]).includes(status)) {
    where.push("o.status = ?");
    args.push(status);
  }
  const db = await getDB();
  const { results } = await db
    .prepare(
      `SELECT o.*, u.email AS user_email, u.name AS user_name FROM orders o JOIN users u ON u.id = o.user_id
       ${where.length ? "WHERE " + where.join(" AND ") : ""} ORDER BY o.created_at DESC LIMIT 500`,
    )
    .bind(...args)
    .all<OrderRow>();
  return json({ orders: results.map(mapOrder) });
});

export { OPTIONS } from "@/lib/server/cors";
