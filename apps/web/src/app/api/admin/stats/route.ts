import { requireAdmin } from "@/lib/server/auth";
import { getDB, now } from "@/lib/server/db";
import { handle, json } from "@/lib/server/http";

const DAY = 864e5;

export const GET = handle(async (req: Request) => {
  await requireAdmin(req);
  const db = await getDB();
  const since = now() - 30 * DAY;
  const prev = since - 30 * DAY;
  const sinceDay = new Date(since).toISOString().slice(0, 10);

  const [totals, prevTotals, byStatus, signups, orders, views, topPages, bodies, outfits, headwear, eyes, recentOrders, recentUsers] =
    await db.batch([
      db.prepare(
        `SELECT
          (SELECT COUNT(*) FROM users WHERE role='customer') AS customers,
          (SELECT COUNT(*) FROM users WHERE role='customer' AND created_at > ?1) AS newCustomers,
          (SELECT COUNT(*) FROM orders) AS orders,
          (SELECT COUNT(*) FROM orders WHERE created_at > ?1) AS newOrders,
          (SELECT COALESCE(SUM(unit_price_cents*quantity),0) FROM orders WHERE status != 'cancelled' AND created_at > ?1) AS pipelineCents,
          (SELECT COUNT(*) FROM devices) AS devices,
          (SELECT COUNT(*) FROM orders WHERE status='requested') AS pending,
          (SELECT COALESCE(SUM(views),0) FROM page_views WHERE day >= ?2) AS views`,
      ).bind(since, sinceDay),
      db.prepare(
        `SELECT
          (SELECT COUNT(*) FROM users WHERE role='customer' AND created_at > ?1 AND created_at <= ?2) AS newCustomers,
          (SELECT COUNT(*) FROM orders WHERE created_at > ?1 AND created_at <= ?2) AS newOrders,
          (SELECT COALESCE(SUM(unit_price_cents*quantity),0) FROM orders WHERE status != 'cancelled' AND created_at > ?1 AND created_at <= ?2) AS pipelineCents`,
      ).bind(prev, since),
      db.prepare("SELECT status, COUNT(*) AS n FROM orders GROUP BY status"),
      db.prepare(
        "SELECT strftime('%Y-%m-%d', created_at/1000, 'unixepoch') AS day, COUNT(*) AS n FROM users WHERE role='customer' AND created_at > ? GROUP BY day",
      ).bind(since),
      db.prepare(
        "SELECT strftime('%Y-%m-%d', created_at/1000, 'unixepoch') AS day, COUNT(*) AS n, SUM(unit_price_cents*quantity) AS cents FROM orders WHERE created_at > ? GROUP BY day",
      ).bind(since),
      db.prepare("SELECT day, SUM(views) AS n FROM page_views WHERE day >= ? GROUP BY day").bind(sinceDay),
      db.prepare("SELECT path, SUM(views) AS n FROM page_views WHERE day >= ? GROUP BY path ORDER BY n DESC LIMIT 8").bind(sinceDay),
      db.prepare("SELECT json_extract(config,'$.body') AS k, COUNT(*) AS n FROM orders WHERE status != 'cancelled' GROUP BY k ORDER BY n DESC"),
      db.prepare("SELECT json_extract(config,'$.outfit') AS k, COUNT(*) AS n FROM orders WHERE status != 'cancelled' GROUP BY k ORDER BY n DESC"),
      db.prepare("SELECT json_extract(config,'$.headwear') AS k, COUNT(*) AS n FROM orders WHERE status != 'cancelled' GROUP BY k ORDER BY n DESC"),
      db.prepare("SELECT json_extract(config,'$.eyes') AS k, COUNT(*) AS n FROM orders WHERE status != 'cancelled' GROUP BY k ORDER BY n DESC"),
      db.prepare(
        `SELECT o.id, o.code, o.status, o.created_at AS createdAt, o.unit_price_cents*o.quantity AS cents, u.name AS userName, u.email AS userEmail
         FROM orders o JOIN users u ON u.id = o.user_id ORDER BY o.created_at DESC LIMIT 6`,
      ),
      db.prepare("SELECT id, name, email, created_at AS createdAt FROM users WHERE role='customer' ORDER BY created_at DESC LIMIT 6"),
    ]);

  // Fill a continuous 30-day series so charts have no gaps.
  const series = [];
  const sMap = new Map((signups.results as { day: string; n: number }[]).map((r) => [r.day, r.n]));
  const oMap = new Map((orders.results as { day: string; n: number; cents: number }[]).map((r) => [r.day, r]));
  const vMap = new Map((views.results as { day: string; n: number }[]).map((r) => [r.day, r.n]));
  for (let i = 29; i >= 0; i--) {
    const day = new Date(now() - i * DAY).toISOString().slice(0, 10);
    series.push({
      day,
      signups: sMap.get(day) ?? 0,
      orders: oMap.get(day)?.n ?? 0,
      revenue: (oMap.get(day)?.cents ?? 0) / 100,
      views: vMap.get(day) ?? 0,
    });
  }

  return json({
    totals: totals.results[0],
    previous: prevTotals.results[0],
    byStatus: byStatus.results,
    series,
    topPages: topPages.results,
    popular: { body: bodies.results, outfit: outfits.results, headwear: headwear.results, eyes: eyes.results },
    recentOrders: recentOrders.results,
    recentUsers: recentUsers.results,
  });
});

export { OPTIONS } from "@/lib/server/cors";
