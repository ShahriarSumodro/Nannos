import { hashPassword, requireAdmin } from "@/lib/server/auth";
import { audit, getDB, newId, now } from "@/lib/server/db";
import { body, email, handle, HttpError, json, password, str } from "@/lib/server/http";

export const GET = handle(async (req: Request) => {
  await requireAdmin(req);
  const url = new URL(req.url);
  const q = (url.searchParams.get("q") ?? "").trim();
  const role = url.searchParams.get("role");
  const status = url.searchParams.get("status");
  const where: string[] = [];
  const args: unknown[] = [];
  if (q) {
    where.push("(u.email LIKE ? OR u.name LIKE ?)");
    args.push(`%${q}%`, `%${q}%`);
  }
  if (role === "admin" || role === "customer") {
    where.push("u.role = ?");
    args.push(role);
  }
  if (status === "active" || status === "disabled" || status === "spam") {
    where.push("u.status = ?");
    args.push(status);
  }
  const db = await getDB();
  const { results } = await db
    .prepare(
      `SELECT u.id, u.email, u.name, u.role, u.status, u.phone, u.created_at AS createdAt, u.last_login_at AS lastLoginAt,
        (SELECT COUNT(*) FROM orders o WHERE o.user_id = u.id) AS orderCount,
        (SELECT COUNT(*) FROM devices d WHERE d.user_id = u.id) AS deviceCount
       FROM users u ${where.length ? "WHERE " + where.join(" AND ") : ""}
       ORDER BY u.created_at DESC LIMIT 500`,
    )
    .bind(...args)
    .all();
  return json({ users: results });
});

/** Create a user (typically another admin). */
export const POST = handle(async (req: Request) => {
  const admin = await requireAdmin(req);
  const b = await body(req);
  const mail = email(b.email);
  const role = b.role === "admin" ? "admin" : "customer";
  const db = await getDB();
  if (await db.prepare("SELECT 1 FROM users WHERE email = ?").bind(mail).first()) throw new HttpError(409, "Email already in use");
  const id = newId("u_");
  await db
    .prepare("INSERT INTO users (id, email, name, password_hash, role, status, created_at) VALUES (?,?,?,?,?, 'active', ?)")
    .bind(id, mail, str(b.name, "Name", { max: 80 }), await hashPassword(password(b.password)), role, now())
    .run();
  await audit(db, admin, `user.create.${role}`, id, mail);
  return json({ id }, 201);
});

export { OPTIONS } from "@/lib/server/cors";
