import { sanitizeConfig } from "@/lib/nannos-config";

export type OrderRow = {
  id: string;
  code: string;
  user_id: string;
  config: string;
  quantity: number;
  unit_price_cents: number;
  status: string;
  ship_name: string;
  ship_phone: string | null;
  ship_address: string;
  ship_city: string;
  ship_country: string;
  ship_postcode: string | null;
  notes: string | null;
  admin_note: string | null;
  tracking_number: string | null;
  created_at: number;
  updated_at: number;
  user_email?: string;
  user_name?: string;
};

export function mapOrder(r: OrderRow) {
  let cfg: unknown = {};
  try {
    cfg = JSON.parse(r.config);
  } catch {}
  return {
    id: r.id,
    code: r.code,
    userId: r.user_id,
    userEmail: r.user_email,
    userName: r.user_name,
    config: sanitizeConfig(cfg),
    quantity: r.quantity,
    unitPrice: r.unit_price_cents / 100,
    total: (r.unit_price_cents * r.quantity) / 100,
    status: r.status,
    shipping: {
      name: r.ship_name,
      phone: r.ship_phone,
      address: r.ship_address,
      city: r.ship_city,
      country: r.ship_country,
      postcode: r.ship_postcode,
    },
    notes: r.notes,
    adminNote: r.admin_note,
    trackingNumber: r.tracking_number,
    createdAt: r.created_at,
    updatedAt: r.updated_at,
  };
}
export type Order = ReturnType<typeof mapOrder>;
