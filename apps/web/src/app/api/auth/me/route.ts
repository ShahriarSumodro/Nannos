import { currentUser, hashPassword, publicUser, requireUser, verifyPassword } from "@/lib/server/auth";
import { getDB } from "@/lib/server/db";
import { body, handle, HttpError, json, password, str } from "@/lib/server/http";

export const GET = handle(async (req: Request) => {
  const u = await currentUser(req);
  return json({ user: u ? publicUser(u) : null });
});

/** Update own profile: name, phone, and optionally password (needs current password). */
export const PATCH = handle(async (req: Request) => {
  const u = await requireUser(req);
  const b = await body(req);
  const db = await getDB();
  const name = b.name !== undefined ? str(b.name, "Name", { max: 80 }) : u.name;
  const phone = b.phone !== undefined ? str(b.phone, "Phone", { max: 30, optional: true }) || null : u.phone;
  await db.prepare("UPDATE users SET name = ?, phone = ? WHERE id = ?").bind(name, phone, u.id).run();
  if (b.newPassword !== undefined) {
    const row = await db.prepare("SELECT password_hash FROM users WHERE id = ?").bind(u.id).first<{ password_hash: string }>();
    if (!row || !(await verifyPassword(String(b.currentPassword ?? ""), row.password_hash)))
      throw new HttpError(400, "Current password is wrong");
    await db.prepare("UPDATE users SET password_hash = ? WHERE id = ?").bind(await hashPassword(password(b.newPassword)), u.id).run();
  }
  return json({ user: publicUser({ ...u, name, phone }) });
});

export { OPTIONS } from "@/lib/server/cors";
