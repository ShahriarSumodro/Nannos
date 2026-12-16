import { requireAdmin } from "@/lib/server/auth";
import { getDB } from "@/lib/server/db";
import { handle, json } from "@/lib/server/http";
import { mapDevice, type DeviceRow } from "@/lib/server/devices";

export const GET = handle(async (req: Request) => {
  await requireAdmin(req);
  const db = await getDB();
  const { results } = await db
    .prepare("SELECT d.*, u.email AS user_email FROM devices d JOIN users u ON u.id = d.user_id ORDER BY d.created_at DESC LIMIT 500")
    .all<DeviceRow>();
  return json({ devices: results.map(mapDevice) });
});

export { OPTIONS } from "@/lib/server/cors";
