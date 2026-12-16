import { cookies } from "next/headers";
import { getDB, newId, now } from "./db";
import { HttpError } from "./http";

// PBKDF2 parameters. Workers caps PBKDF2 at 100k iterations.
// scripts/seed-admin.mjs must use the same format.
const ITERATIONS = 100_000;
const SESSION_DAYS = 30;
export const SESSION_COOKIE = "nn_session";

const b64 = (buf: ArrayBuffer | Uint8Array) => {
  const bytes = buf instanceof Uint8Array ? buf : new Uint8Array(buf);
  let s = "";
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s);
};
const unb64 = (s: string): Uint8Array<ArrayBuffer> => Uint8Array.from(atob(s), (c) => c.charCodeAt(0));

async function pbkdf2(password: string, salt: Uint8Array<ArrayBuffer>, iterations: number) {
  const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(password), "PBKDF2", false, ["deriveBits"]);
  return crypto.subtle.deriveBits({ name: "PBKDF2", hash: "SHA-256", salt, iterations }, key, 256);
}

export async function hashPassword(password: string): Promise<string> {
  const salt = crypto.getRandomValues(new Uint8Array(16));
  const hash = await pbkdf2(password, salt, ITERATIONS);
  return `pbkdf2$${ITERATIONS}$${b64(salt)}$${b64(hash)}`;
}

export async function verifyPassword(password: string, stored: string): Promise<boolean> {
  const [scheme, iter, salt, hash] = stored.split("$");
  if (scheme !== "pbkdf2" || !iter || !salt || !hash) return false;
  const got = new Uint8Array(await pbkdf2(password, unb64(salt), Number(iter)));
  const want = unb64(hash);
  if (got.length !== want.length) return false;
  let diff = 0;
  for (let i = 0; i < got.length; i++) diff |= got[i] ^ want[i];
  return diff === 0;
}

async function sha256(s: string) {
  return b64(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(s)));
}

export type SessionUser = {
  id: string;
  email: string;
  name: string;
  role: "customer" | "admin";
  status: "active" | "disabled" | "spam";
  phone: string | null;
  created_at: number;
};

export async function createSession(userId: string, kind: "web" | "app", userAgent: string | null) {
  const token = newId("s_") + newId();
  const db = await getDB();
  await db
    .prepare("INSERT INTO sessions (id, user_id, kind, user_agent, created_at, expires_at) VALUES (?,?,?,?,?,?)")
    .bind(await sha256(token), userId, kind, userAgent?.slice(0, 200) ?? null, now(), now() + SESSION_DAYS * 864e5)
    .run();
  await db.prepare("UPDATE users SET last_login_at = ? WHERE id = ?").bind(now(), userId).run();
  return token;
}

export async function setSessionCookie(token: string) {
  (await cookies()).set(SESSION_COOKIE, token, {
    httpOnly: true,
    secure: true,
    sameSite: "lax",
    path: "/",
    maxAge: SESSION_DAYS * 86400,
  });
}

function tokenFrom(req: Request, cookieToken?: string) {
  const auth = req.headers.get("authorization");
  if (auth?.startsWith("Bearer ")) return auth.slice(7).trim();
  return cookieToken;
}

export async function destroySession(req: Request) {
  const jar = await cookies();
  const token = tokenFrom(req, jar.get(SESSION_COOKIE)?.value);
  if (token) {
    const db = await getDB();
    await db.prepare("DELETE FROM sessions WHERE id = ?").bind(await sha256(token)).run();
  }
  jar.delete(SESSION_COOKIE);
}

/** Resolve the signed-in user from the session cookie (web) or Bearer token (mobile app). */
export async function currentUser(req: Request): Promise<SessionUser | null> {
  const token = tokenFrom(req, (await cookies()).get(SESSION_COOKIE)?.value);
  if (!token) return null;
  const db = await getDB();
  const row = await db
    .prepare(
      `SELECT u.id, u.email, u.name, u.role, u.status, u.phone, u.created_at
       FROM sessions s JOIN users u ON u.id = s.user_id
       WHERE s.id = ? AND s.expires_at > ?`,
    )
    .bind(await sha256(token), now())
    .first<SessionUser>();
  if (!row || row.status !== "active") return null;
  return row;
}

export async function requireUser(req: Request) {
  const u = await currentUser(req);
  if (!u) throw new HttpError(401, "Please sign in");
  return u;
}

export async function requireAdmin(req: Request) {
  const u = await requireUser(req);
  if (u.role !== "admin") throw new HttpError(403, "Admins only");
  return u;
}

export const publicUser = (u: SessionUser) => ({
  id: u.id,
  email: u.email,
  name: u.name,
  role: u.role,
  phone: u.phone,
  createdAt: u.created_at,
});
