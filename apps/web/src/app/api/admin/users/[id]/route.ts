import { requireAdmin } from "@/lib/server/auth";
import { audit, getDB } from "@/lib/server/db";
import { body, handle, HttpError, json, str } from "@/lib/server/http";
import { mapOrder, type OrderRow } from "@/lib/server/orders";
import { mapDevice, type DeviceRow } from "@/lib/server/devices";
import { sanitizeConfig } from "@/lib/nannos-config";

type Ctx = { params: Promise<{ id: string }> };

export const GET = handle(async (req: Request, ctx: Ctx) => {
  await requireAdmin(req);
  const { id } = await ctx.params;
  const db = await getDB();
  const [user, orders, devices, designs, sessions] = await db.batch([
    db.prepare(
      "SELECT id, email, name, role, status, phone, created_at AS createdAt, last_login_at AS lastLoginAt FROM users WHERE id = ?",
    ).bind(id),
    db.prepare("SELECT * FROM orders WHERE user_id = ? ORDER BY created_at DESC").bind(id),
    db.prepare("SELECT * FROM devices WHERE user_id = ? ORDER BY created_at DESC").bind(id),
    db.prepare("SELECT id, name, config, created_at AS createdAt FROM designs WHERE user_id = ? ORDER BY created_at DESC").bind(id),
    db.prepare("SELECT kind, user_agent AS userAgent, created_at AS createdAt FROM sessions WHERE user_id = ? AND expires_at > ? ORDER BY created_at DESC LIMIT 10").bind(id, Date.now()),
  ]);
  if (!user.results[0]) throw new HttpError(404, "User not found");
  return json({
    user: user.results[0],
    orders: (orders.results as OrderRow[]).map(mapOrder),
    devices: (devices.results as DeviceRow[]).map(mapDevice),
    designs: (designs.results as { id: string; name: string; config: string; createdAt: number }[]).map((d) => ({
      ...d,
      config: sanitizeConfig(JSON.parse(d.config)),
    })),
    sessions: sessions.results,
  });
});

/** Change status (active/disabled/spam), role, name or phone. */
export const PATCH = handle(async (req: Request, ctx: Ctx) => {
  const admin = await requireAdmin(req);
  const { id } = await ctx.params;
  const b = await body(req);
  const db = await getDB();
  const target = await db.prepare("SELECT id, email, role, status FROM users WHERE id = ?").bind(id).first<{ id: string; email: string; role: string; status: string }>();
  if (!target) throw new HttpError(404, "User not found");
  const sets: string[] = [];
  const args: unknown[] = [];
  if (b.status !== undefined) {
    if (!["active", "disabled", "spam"].includes(String(b.status))) throw new HttpError(400, "Bad status");
    if (id === admin.id && b.status !== "active") throw new HttpError(400, "You can't disable your own account");
    sets.push("status = ?");
    args.push(b.status);
  }
  if (b.role !== undefined) {
    if (!["admin", "customer"].includes(String(b.role))) throw new HttpError(400, "Bad role");
    if (id === admin.id && b.role !== "admin") throw new HttpError(400, "You can't remove your own admin role");
    sets.push("role = ?");
    args.push(b.role);
  }
  if (b.name !== undefined) {
    sets.push("name = ?");
    args.push(str(b.name, "Name", { max: 80 }));
  }
  if (b.phone !== undefined) {
    sets.push("phone = ?");
    args.push(str(b.phone, "Phone", { max: 30, optional: true }) || null);
  }
  if (!sets.length) throw new HttpError(400, "Nothing to update");
  const stmts = [db.prepare(`UPDATE users SET ${sets.join(", ")} WHERE id = ?`).bind(...args, id)];
  // Kick the user out everywhere when they are blocked.
  if (b.status && b.status !== "active") stmts.push(db.prepare("DELETE FROM sessions WHERE user_id = ?").bind(id));
  await db.batch(stmts);
  await audit(db, admin, "user.update", id, JSON.stringify({ email: target.email, ...b }));
  return json({ ok: true });
});

export const DELETE = handle(async (req: Request, ctx: Ctx) => {
  const admin = await requireAdmin(req);
  const { id } = await ctx.params;
  if (id === admin.id) throw new HttpError(400, "You can't delete your own account");
  const db = await getDB();
  const target = await db.prepare("SELECT email, role FROM users WHERE id = ?").bind(id).first<{ email: string; role: string }>();
  if (!target) throw new HttpError(404, "User not found");
  if (target.role === "admin") {
    const n = await db.prepare("SELECT COUNT(*) AS n FROM users WHERE role = 'admin'").first<{ n: number }>();
    if ((n?.n ?? 0) <= 1) throw new HttpError(400, "Can't delete the last admin");
  }
  await db.prepare("DELETE FROM users WHERE id = ?").bind(id).run();
  await audit(db, admin, "user.delete", id, target.email);
  return json({ ok: true });
});

export { OPTIONS } from "@/lib/server/cors";
