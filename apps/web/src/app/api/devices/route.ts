import { requireUser } from "@/lib/server/auth";
import { audit, getDB, newId, now } from "@/lib/server/db";
import { body, handle, HttpError, json, str } from "@/lib/server/http";
import { sanitizeConfig } from "@/lib/nannos-config";
import { mapDevice, type DeviceRow } from "@/lib/server/devices";

export const GET = handle(async (req: Request) => {
  const u = await requireUser(req);
  const db = await getDB();
  const { results } = await db
    .prepare("SELECT * FROM devices WHERE user_id = ? ORDER BY created_at DESC")
    .bind(u.id)
    .all<DeviceRow>();
  return json({ devices: results.map(mapDevice) });
});

/** Register a Nannos to this account. The app calls this after pairing over BLE. */
export const POST = handle(async (req: Request) => {
  const u = await requireUser(req);
  const b = await body(req);
  const serial = str(b.serial, "Serial", { min: 4, max: 40 }).toUpperCase();
  if (!/^[A-Z0-9-]+$/.test(serial)) throw new HttpError(400, "Serial looks invalid");
  const db = await getDB();
  const existing = await db.prepare("SELECT user_id FROM devices WHERE serial = ?").bind(serial).first<{ user_id: string }>();
  if (existing && existing.user_id !== u.id) throw new HttpError(409, "This Nannos is linked to another account");
  const t = now();
  const name = str(b.name, "Name", { max: 40, optional: true }) || "Nannos";
  const config = b.config ? JSON.stringify(sanitizeConfig(b.config)) : null;
  const firmware = str(b.firmware, "Firmware", { max: 20, optional: true }) || null;
  if (existing) {
    await db
      .prepare("UPDATE devices SET name = ?, config = COALESCE(?, config), firmware = COALESCE(?, firmware), last_seen_at = ? WHERE serial = ?")
      .bind(name, config, firmware, t, serial)
      .run();
  } else {
    await db
      .prepare("INSERT INTO devices (id, user_id, serial, name, config, firmware, last_seen_at, created_at) VALUES (?,?,?,?,?,?,?,?)")
      .bind(newId("dev_"), u.id, serial, name, config, firmware, t, t)
      .run();
    await audit(db, u, "device.add", serial);
  }
  const row = await db.prepare("SELECT * FROM devices WHERE serial = ?").bind(serial).first<DeviceRow>();
  return json({ device: mapDevice(row!) }, existing ? 200 : 201);
});

export { OPTIONS } from "@/lib/server/cors";
