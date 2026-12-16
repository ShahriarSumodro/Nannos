import { requireUser } from "@/lib/server/auth";
import { getDB, newId, now } from "@/lib/server/db";
import { body, handle, HttpError, json, str } from "@/lib/server/http";
import { sanitizeConfig } from "@/lib/nannos-config";

export const GET = handle(async (req: Request) => {
  const u = await requireUser(req);
  const db = await getDB();
  const { results } = await db
    .prepare("SELECT id, name, config, created_at FROM designs WHERE user_id = ? ORDER BY created_at DESC")
    .bind(u.id)
    .all<{ id: string; name: string; config: string; created_at: number }>();
  return json({
    designs: results.map((d) => ({ id: d.id, name: d.name, config: sanitizeConfig(JSON.parse(d.config)), createdAt: d.created_at })),
  });
});

export const POST = handle(async (req: Request) => {
  const u = await requireUser(req);
  const b = await body(req);
  const db = await getDB();
  const count = await db.prepare("SELECT COUNT(*) AS n FROM designs WHERE user_id = ?").bind(u.id).first<{ n: number }>();
  if ((count?.n ?? 0) >= 20) throw new HttpError(400, "You can save up to 20 designs");
  const id = newId("d_");
  await db
    .prepare("INSERT INTO designs (id, user_id, name, config, created_at) VALUES (?,?,?,?,?)")
    .bind(id, u.id, str(b.name, "Name", { max: 60 }), JSON.stringify(sanitizeConfig(b.config)), now())
    .run();
  return json({ id }, 201);
});

export { OPTIONS } from "@/lib/server/cors";
