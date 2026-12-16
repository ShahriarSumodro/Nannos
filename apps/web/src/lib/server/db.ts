import { getCloudflareContext } from "@opennextjs/cloudflare";

export async function getDB(): Promise<D1Database> {
  const { env } = await getCloudflareContext({ async: true });
  return (env as CloudflareEnv).DB;
}

export const now = () => Date.now();

export function newId(prefix = ""): string {
  const bytes = crypto.getRandomValues(new Uint8Array(12));
  return prefix + Array.from(bytes, (b) => b.toString(16).padStart(2, "0")).join("");
}

export async function audit(
  db: D1Database,
  actor: { id: string; email: string } | null,
  action: string,
  target?: string,
  detail?: string,
) {
  await db
    .prepare("INSERT INTO audit_log (actor_id, actor_email, action, target, detail, created_at) VALUES (?,?,?,?,?,?)")
    .bind(actor?.id ?? null, actor?.email ?? null, action, target ?? null, detail ?? null, now())
    .run();
}
