import { requireAdmin } from "@/lib/server/auth";
import { getDB } from "@/lib/server/db";
import { handle, json } from "@/lib/server/http";

export const GET = handle(async (req: Request) => {
  await requireAdmin(req);
  const db = await getDB();
  const { results } = await db
    .prepare("SELECT id, actor_email AS actorEmail, action, target, detail, created_at AS createdAt FROM audit_log ORDER BY id DESC LIMIT 200")
    .all();
  return json({ entries: results });
});

export { OPTIONS } from "@/lib/server/cors";
