"use client";

import Link from "next/link";
import { use, useState } from "react";
import { ArrowLeft } from "lucide-react";
import { ErrorNote, Panel, PageTitle, Skeleton } from "@/components/dash/shell";
import { ConfigTable } from "@/components/dash/config-chips";
import { OrderTimeline, type OrderEvent } from "@/components/dash/order-timeline";
import { NannosStage } from "@/components/nannos-stage";
import { Button } from "@/components/ui/button";
import { Badge, Field, dateTimeFmt, inputCls, money } from "@/components/ui/misc";
import { api, useApi } from "@/lib/client/api";
import { ORDER_STATUSES } from "@/lib/nannos-config";
import type { Order } from "@/lib/server/orders";

export default function AdminOrder({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const { data, error, loading, reload } = useApi<{ order: Order; events: OrderEvent[] }>(`/api/admin/orders/${id}`);
  const [msg, setMsg] = useState<{ ok: boolean; text: string } | null>(null);
  const [busy, setBusy] = useState(false);

  const patch = async (json: object, done: string) => {
    setBusy(true);
    try {
      await api(`/api/admin/orders/${id}`, { method: "PATCH", json });
      setMsg({ ok: true, text: done });
      await reload();
    } catch (e) {
      setMsg({ ok: false, text: (e as Error).message });
    }
    setBusy(false);
  };

  if (loading && !data) return <Skeleton className="h-96" />;
  if (!data) return <ErrorNote error={error} />;
  const o = data.order;
  const next = ORDER_STATUSES[ORDER_STATUSES.indexOf(o.status as never) + 1];

  return (
    <>
      <Link href="/admin/orders" className="mb-4 inline-flex items-center gap-2 text-sm font-semibold text-muted hover:text-ink"><ArrowLeft className="h-4 w-4" aria-hidden /> Orders</Link>
      <PageTitle
        title={`Order ${o.code}`}
        sub={`Placed ${dateTimeFmt(o.createdAt)} · updated ${dateTimeFmt(o.updatedAt)}`}
        actions={
          <>
            <Badge>{o.status}</Badge>
            {next && next !== "cancelled" && o.status !== "cancelled" && (
              <Button size="sm" disabled={busy} onClick={() => patch({ status: next }, `Moved to ${next}`)}>Mark as {next}</Button>
            )}
          </>
        }
      />
      {msg && <p role="status" className={`mb-5 rounded-2xl px-4 py-3 text-sm font-semibold ${msg.ok ? "bg-success/10 text-success" : "bg-danger/10 text-danger"}`}>{msg.text}</p>}
      <div className="grid gap-5 xl:grid-cols-[1fr_1fr_0.9fr]">
        <div className="grid content-start gap-5">
          <Panel title="Update order">
            <form
              className="grid gap-4"
              onSubmit={(e) => {
                e.preventDefault();
                const f = Object.fromEntries(new FormData(e.currentTarget)) as Record<string, string>;
                patch({ status: f.status, eventNote: f.eventNote, trackingNumber: f.tracking, adminNote: f.adminNote }, "Order updated");
              }}
            >
              <Field label="Status">
                <select name="status" defaultValue={o.status} className={inputCls}>
                  {ORDER_STATUSES.map((s) => <option key={s} value={s}>{s}</option>)}
                </select>
              </Field>
              <Field label="Note for customer timeline" hint="Shown to the customer with this status change">
                <input name="eventNote" maxLength={300} className={inputCls} />
              </Field>
              <Field label="Tracking number"><input name="tracking" defaultValue={o.trackingNumber ?? ""} className={inputCls} /></Field>
              <Field label="Internal note" hint="Only admins see this">
                <textarea name="adminNote" rows={3} defaultValue={o.adminNote ?? ""} className={`${inputCls} h-auto py-3`} />
              </Field>
              <Button type="submit" disabled={busy}>Save changes</Button>
            </form>
          </Panel>
          <Panel title="Customer">
            <Link href={`/admin/users/${o.userId}`} className="font-bold hover:underline">{o.userName}</Link>
            <p className="text-sm text-muted">{o.userEmail}</p>
            <div className="mt-4 rounded-2xl bg-sand/50 p-4 text-sm">
              <p className="font-semibold">{o.shipping.name}</p>
              <p>{o.shipping.address}</p>
              <p>{o.shipping.city} {o.shipping.postcode ?? ""}, {o.shipping.country}</p>
              {o.shipping.phone && <p>{o.shipping.phone}</p>}
            </div>
            {o.notes && <p className="mt-3 rounded-2xl bg-butter/40 p-3 text-sm"><b>Customer note:</b> {o.notes}</p>}
          </Panel>
        </div>
        <Panel title="Design to build">
          <div className="overflow-hidden rounded-3xl bg-gradient-to-b from-[#fff1dc] to-[#f3e8ff]">
            <NannosStage config={o.config} controls className="aspect-square w-full" />
          </div>
          <div className="mt-4"><ConfigTable config={o.config} /></div>
          <div className="mt-4 flex justify-between border-t border-line pt-4 font-semibold">
            <span>{o.quantity} × {money(o.unitPrice)}</span>
            <span className="font-display text-2xl">{money(o.total)}</span>
          </div>
        </Panel>
        <Panel title="Timeline">
          <OrderTimeline status={o.status} events={data.events} />
        </Panel>
      </div>
    </>
  );
}
