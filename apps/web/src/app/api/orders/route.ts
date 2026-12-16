import { requireUser } from "@/lib/server/auth";
import { audit, getDB, newId, now } from "@/lib/server/db";
import { body, handle, HttpError, json, str } from "@/lib/server/http";
import { priceOf, sanitizeConfig } from "@/lib/nannos-config";
import { mapOrder, type OrderRow } from "@/lib/server/orders";

export const GET = handle(async (req: Request) => {
  const u = await requireUser(req);
  const db = await getDB();
  const { results } = await db
    .prepare("SELECT * FROM orders WHERE user_id = ? ORDER BY created_at DESC")
    .bind(u.id)
    .all<OrderRow>();
  return json({ orders: results.map(mapOrder) });
});

export const POST = handle(async (req: Request) => {
  const u = await requireUser(req);
  const b = await body(req);
  const config = sanitizeConfig(b.config);
  const quantity = Number(b.quantity ?? 1);
  if (!Number.isInteger(quantity) || quantity < 1 || quantity > 5) throw new HttpError(400, "Quantity must be 1–5");
  const ship = (b.shipping ?? {}) as Record<string, unknown>;
  const db = await getDB();
  const open = await db
    .prepare("SELECT COUNT(*) AS n FROM orders WHERE user_id = ? AND status = 'requested'")
    .bind(u.id)
    .first<{ n: number }>();
  if ((open?.n ?? 0) >= 5) throw new HttpError(429, "You already have 5 open requests. Wait for us to confirm them.");
  const id = newId("o_");
  const code = "NN-" + (10000 + Math.floor(Math.random() * 89999));
  const t = now();
  await db.batch([
    db
      .prepare(
        `INSERT INTO orders (id, code, user_id, config, quantity, unit_price_cents, status,
          ship_name, ship_phone, ship_address, ship_city, ship_country, ship_postcode, notes, created_at, updated_at)
         VALUES (?,?,?,?,?,?, 'requested', ?,?,?,?,?,?,?,?,?)`,
      )
      .bind(
        id,
        code,
        u.id,
        JSON.stringify(config),
        quantity,
        priceOf(config) * 100,
        str(ship.name, "Full name", { max: 100 }),
        str(ship.phone, "Phone", { max: 30, optional: true }) || null,
        str(ship.address, "Address", { max: 300 }),
        str(ship.city, "City", { max: 100 }),
        str(ship.country, "Country", { max: 100 }),
        str(ship.postcode, "Postcode", { max: 20, optional: true }) || null,
        str(b.notes, "Notes", { max: 1000, optional: true }) || null,
        t,
        t,
      ),
    db.prepare("INSERT INTO order_events (order_id, status, note, created_at) VALUES (?, 'requested', 'Order request received', ?)").bind(id, t),
  ]);
  await audit(db, u, "order.create", id, code);
  return json({ id, code }, 201);
});

export { OPTIONS } from "@/lib/server/cors";
