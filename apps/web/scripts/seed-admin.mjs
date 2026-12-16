// Creates or updates the admin account from F:\Nannos\.admin.env (never committed).
// Usage: npm run seed:admin            -> remote (live) database
//        npm run seed:admin -- --local -> local dev database
// The password is hashed here (PBKDF2-SHA256, same format as src/lib/server/auth.ts)
// and then removed from .admin.env, so the plain text never stays on disk.
import { execFileSync } from "node:child_process";
import { pbkdf2Sync, randomBytes } from "node:crypto";
import { existsSync, readFileSync, unlinkSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const envPath = resolve(import.meta.dirname, "../../../.admin.env");
if (!existsSync(envPath)) {
  writeFileSync(envPath, "ADMIN_NAME=Admin\nADMIN_EMAIL=\nADMIN_PASSWORD=\n");
  console.log(`Created ${envPath}. Fill in ADMIN_EMAIL and ADMIN_PASSWORD, then run this again.`);
  process.exit(1);
}

const env = Object.fromEntries(
  readFileSync(envPath, "utf8")
    .split(/\r?\n/)
    .filter((l) => l.includes("=") && !l.trim().startsWith("#"))
    .map((l) => [l.slice(0, l.indexOf("=")).trim(), l.slice(l.indexOf("=") + 1).trim()]),
);
const email = (env.ADMIN_EMAIL ?? "").toLowerCase();
const name = (env.ADMIN_NAME || "Admin").replace(/'/g, "''");
const password = env.ADMIN_PASSWORD ?? "";
if (!/^[^\s@']+@[^\s@']+\.[^\s@']+$/.test(email)) throw new Error("ADMIN_EMAIL is missing or invalid");
if (password.length < 8) throw new Error("ADMIN_PASSWORD must be at least 8 characters");

const iterations = 100000;
const salt = randomBytes(16);
const hash = pbkdf2Sync(password, salt, iterations, 32, "sha256");
const stored = `pbkdf2$${iterations}$${salt.toString("base64")}$${hash.toString("base64")}`;
const id = "u_" + randomBytes(12).toString("hex");

const sql = `INSERT INTO users (id, email, name, password_hash, role, status, created_at)
VALUES ('${id}', '${email}', '${name}', '${stored}', 'admin', 'active', ${Date.now()})
ON CONFLICT (email) DO UPDATE SET password_hash = excluded.password_hash, role = 'admin', status = 'active';
DELETE FROM sessions WHERE user_id = (SELECT id FROM users WHERE email = '${email}');`;

const file = join(tmpdir(), `nannos-seed-${randomBytes(6).toString("hex")}.sql`);
writeFileSync(file, sql);
const where = process.argv.includes("--local") ? "--local" : "--remote";
try {
  execFileSync("npx", ["wrangler", "d1", "execute", "nannos-db", where, "--yes", "--file", file], {
    stdio: "inherit",
    shell: process.platform === "win32",
  });
} finally {
  unlinkSync(file);
}

// Wipe the plain-text password from disk.
writeFileSync(envPath, `ADMIN_NAME=${env.ADMIN_NAME || "Admin"}\nADMIN_EMAIL=${email}\nADMIN_PASSWORD=\n`);
console.log(`\nAdmin ready: ${email} (${where.slice(2)}). Password removed from .admin.env.`);
