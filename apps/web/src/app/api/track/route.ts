import { getDB } from "@/lib/server/db";
import { handle, json } from "@/lib/server/http";

/** Tiny first-party page-view counter that feeds the admin dashboard. */
export const POST = handle(async (req: Request) => {
  const { path } = (await req.json().catch(() => ({}))) as { path?: string };
  if (typeof path !== "string" || !path.startsWith("/") || path.length > 100 || path.startsWith("/admin")) return json({ ok: false });
  const clean = path.split("?")[0];
  const day = new Date().toISOString().slice(0, 10);
  const db = await getDB();
  await db
    .prepare("INSERT INTO page_views (day, path, views) VALUES (?, ?, 1) ON CONFLICT (day, path) DO UPDATE SET views = views + 1")
    .bind(day, clean)
    .run();
  return json({ ok: true });
});

export { OPTIONS } from "@/lib/server/cors";
