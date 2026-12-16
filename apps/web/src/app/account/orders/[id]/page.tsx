"use client";

import Link from "next/link";
import { use, useState } from "react";
import { ArrowLeft, PartyPopper } from "lucide-react";
import { ErrorNote, Panel, PageTitle, Skeleton } from "@/components/dash/shell";
import { ConfigTable } from "@/components/dash/config-chips";
import { OrderTimeline, type OrderEvent } from "@/components/dash/order-timeline";
import { NannosStage } from "@/components/nannos-stage";
import { Button } from "@/components/ui/button";
import { Badge, dateFmt, money } from "@/components/ui/misc";
import { api, useApi } from "@/lib/client/api";
import type { Order } from "@/lib/server/orders";

export default function OrderDetail({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const { data, error, loading, reload } = useApi<{ order: Order; events: OrderEvent[] }>(`/api/orders/${id}`);
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState<string | null>(null);
  const isNew = typeof window !== "undefined" && new URLSearchParams(window.location.search).has("new");

  const cancel = async () => {
    if (!confirm("Cancel this order request?")) return;
    setBusy(true);
    try {
      await api(`/api/orders/${id}/cancel`, { method: "POST" });
      await reload();
    } catch (e) {
      setErr((e as Error).message);
    }
    setBusy(false);
  };

  if (loading) return <Skeleton className="h-96" />;
  if (!data) return <ErrorNote error={error ?? "Order not found"} />;
  const o = data.order;
  return (
    <>
      <Link href="/account/orders" className="mb-4 inline-flex items-center gap-2 text-sm font-semibold text-muted hover:text-ink">
        <ArrowLeft className="h-4 w-4" aria-hidden /> All orders
      </Link>
      {isNew && (
        <div className="mb-6 flex items-center gap-3 rounded-3xl bg-mint/40 p-5">
          <PartyPopper className="h-6 w-6" aria-hidden />
          <p className="font-semibold">Request sent! We&apos;ll confirm your order soon. You can follow it here or in the app.</p>
        </div>
      )}
      <PageTitle
        title={`Order ${o.code}`}
        sub={`Placed ${dateFmt(o.createdAt)}`}
        actions={
          <>
            <Badge>{o.status}</Badge>
            {["requested", "confirmed"].includes(o.status) && (
              <Button variant="secondary" size="sm" onClick={cancel} disabled={busy}>Cancel request</Button>
            )}
          </>
        }
      />
      <ErrorNote error={err} />
      <div className="grid gap-5 lg:grid-cols-[1fr_1.1fr]">
        <div className="grid gap-5">
          <Panel title="Progress">
            <OrderTimeline status={o.status} events={data.events} />
            {o.trackingNumber && (
              <p className="mt-5 rounded-2xl bg-sand/60 p-3 text-sm">
                Tracking number: <b className="font-mono">{o.trackingNumber}</b>
              </p>
            )}
          </Panel>
          <Panel title="Shipping to">
            <p className="font-semibold">{o.shipping.name}</p>
            <p className="text-muted">{o.shipping.address}, {o.shipping.city} {o.shipping.postcode ?? ""}, {o.shipping.country}</p>
            {o.shipping.phone && <p className="text-muted">{o.shipping.phone}</p>}
            {o.notes && <p className="mt-3 rounded-2xl bg-sand/60 p-3 text-sm">“{o.notes}”</p>}
          </Panel>
        </div>
        <Panel title="Your design">
          <div className="overflow-hidden rounded-3xl bg-gradient-to-b from-[#fff1dc] to-[#f3e8ff]">
            <NannosStage config={o.config} controls zoom={false} className="aspect-[4/3] w-full" />
          </div>
          <div className="mt-4"><ConfigTable config={o.config} /></div>
          <div className="mt-4 flex justify-between border-t border-line pt-4 font-semibold">
            <span>{o.quantity} × {money(o.unitPrice)}</span>
            <span className="font-display text-2xl">{money(o.total)}</span>
          </div>
        </Panel>
      </div>
    </>
  );
}
