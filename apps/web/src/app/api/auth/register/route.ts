import { createSession, hashPassword, publicUser, setSessionCookie } from "@/lib/server/auth";
import { audit, getDB, newId, now } from "@/lib/server/db";
import { body, email, handle, HttpError, json, password, str } from "@/lib/server/http";

export const POST = handle(async (req: Request) => {
  const b = await body(req);
  const mail = email(b.email);
  const name = str(b.name, "Name", { max: 80 });
  const pass = password(b.password);
  const db = await getDB();
  const exists = await db.prepare("SELECT 1 FROM users WHERE email = ?").bind(mail).first();
  if (exists) throw new HttpError(409, "An account with this email already exists");
  const id = newId("u_");
  await db
    .prepare("INSERT INTO users (id, email, name, password_hash, role, status, created_at) VALUES (?,?,?,?, 'customer', 'active', ?)")
    .bind(id, mail, name, await hashPassword(pass), now())
    .run();
  await audit(db, { id, email: mail }, "user.register", id);
  const kind = b.client === "app" ? "app" : "web";
  const token = await createSession(id, kind, req.headers.get("user-agent"));
  if (kind === "web") await setSessionCookie(token);
  const user = publicUser({ id, email: mail, name, role: "customer", status: "active", phone: null, created_at: now() });
  return json({ user, token: kind === "app" ? token : undefined }, 201);
});

export { OPTIONS } from "@/lib/server/cors";
