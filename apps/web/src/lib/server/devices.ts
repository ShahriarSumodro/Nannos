import { sanitizeConfig } from "@/lib/nannos-config";

export type DeviceRow = {
  id: string;
  user_id: string;
  serial: string;
  name: string;
  config: string | null;
  firmware: string | null;
  order_id: string | null;
  last_seen_at: number | null;
  created_at: number;
  user_email?: string;
};

export const mapDevice = (d: DeviceRow) => ({
  id: d.id,
  userId: d.user_id,
  userEmail: d.user_email,
  serial: d.serial,
  name: d.name,
  config: d.config ? sanitizeConfig(JSON.parse(d.config)) : null,
  firmware: d.firmware,
  lastSeenAt: d.last_seen_at,
  createdAt: d.created_at,
});
