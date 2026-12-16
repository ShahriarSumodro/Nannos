"use client";

import Link from "next/link";
import { ChevronRight } from "lucide-react";
import { Empty, ErrorNote, PageTitle, Skeleton } from "@/components/dash/shell";
import { ConfigDots } from "@/components/dash/config-chips";
import { LinkButton } from "@/components/ui/button";
import { Badge, dateFmt, money } from "@/components/ui/misc";
import { useApi } from "@/lib/client/api";
import { describeConfig } from "@/lib/nannos-config";
import type { Order } from "@/lib/server/orders";

export default function OrdersPage() {
  const { data, error, loading } = useApi<{ orders: Order[] }>("/api/orders");
  return (
    <>
      <PageTitle title="Orders" sub="Every order request and where it is right now." actions={<LinkButton href="/customize">New order</LinkButton>} />
      <ErrorNote error={error} />
      {loading ? (
        <Skeleton />
      ) : !data?.orders.length ? (
        <Empty title="No orders yet" text="Your order requests will appear here with a live progress tracker." />
      ) : (
        <ul className="grid gap-3">
          {data.orders.map((o) => (
            <li key={o.id}>
              <Link href={`/account/orders/${o.id}`} className="flex items-center gap-4 rounded-3xl bg-paper p-5 ring-1 ring-line transition hover:ring-ink/20">
                <ConfigDots config={o.config} />
                <div className="min-w-0 flex-1">
                  <p className="font-bold">{o.code} <span className="font-normal text-muted">· {dateFmt(o.createdAt)}</span></p>
                  <p className="truncate text-sm text-muted">{o.quantity} × {describeConfig(o.config)}</p>
                </div>
                <span className="hidden font-semibold sm:block">{money(o.total)}</span>
                <Badge>{o.status}</Badge>
                <ChevronRight className="h-5 w-5 text-muted" aria-hidden />
              </Link>
            </li>
          ))}
        </ul>
      )}
    </>
  );
}
