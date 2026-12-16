import { createSession, publicUser, setSessionCookie, verifyPassword, type SessionUser } from "@/lib/server/auth";
import { getDB } from "@/lib/server/db";
import { body, email, handle, HttpError, json } from "@/lib/server/http";

export const POST = handle(async (req: Request) => {
  const b = await body(req);
  const mail = email(b.email);
  const pass = typeof b.password === "string" ? b.password : "";
  const db = await getDB();
  const row = await db
    .prepare("SELECT id, email, name, role, status, phone, created_at, password_hash FROM users WHERE email = ?")
    .bind(mail)
    .first<SessionUser & { password_hash: string }>();
  // Same message for unknown email and wrong password.
  if (!row || !(await verifyPassword(pass, row.password_hash))) throw new HttpError(401, "Wrong email or password");
  if (row.status === "disabled") throw new HttpError(403, "This account is disabled. Contact support.");
  if (row.status === "spam") throw new HttpError(403, "This account is suspended.");
  const kind = b.client === "app" ? "app" : "web";
  const token = await createSession(row.id, kind, req.headers.get("user-agent"));
  if (kind === "web") await setSessionCookie(token);
  return json({ user: publicUser(row), token: kind === "app" ? token : undefined });
});

export { OPTIONS } from "@/lib/server/cors";
