"use client";

import Link from "next/link";
import { ArrowRight, Bot, Package, Palette } from "lucide-react";
import { Empty, Panel, PageTitle, Skeleton, useDashMe } from "@/components/dash/shell";
import { ConfigDots } from "@/components/dash/config-chips";
import { NannosStage } from "@/components/nannos-stage";
import { LinkButton } from "@/components/ui/button";
import { Badge, dateFmt, money } from "@/components/ui/misc";
import { useApi } from "@/lib/client/api";
import type { Order } from "@/lib/server/orders";
import { DEFAULT_CONFIG, type NannosConfig } from "@/lib/nannos-config";

type Device = { id: string; name: string; serial: string; config: NannosConfig | null; lastSeenAt: number | null };

export default function AccountHome() {
  const me = useDashMe();
  const orders = useApi<{ orders: Order[] }>("/api/orders");
  const devices = useApi<{ devices: Device[] }>("/api/devices");
  const designs = useApi<{ designs: unknown[] }>("/api/designs");
  const latest = orders.data?.orders.find((o) => o.status !== "cancelled");
  const heroCfg = devices.data?.devices[0]?.config ?? latest?.config ?? DEFAULT_CONFIG;

  const stats = [
    { label: "Orders", value: orders.data?.orders.length, icon: Package, href: "/account/orders" },
    { label: "Nannos linked", value: devices.data?.devices.length, icon: Bot, href: "/account/devices" },
    { label: "Saved designs", value: designs.data?.designs.length, icon: Palette, href: "/account/designs" },
  ];

  return (
    <>
      <PageTitle title={`Hi, ${me.name.split(" ")[0]}`} sub="Here's everything about your Nannos family." actions={<LinkButton href="/customize">Design a new one</LinkButton>} />
      <div className="grid gap-5 xl:grid-cols-[1.3fr_1fr]">
        <div className="relative overflow-hidden rounded-3xl bg-ink p-6 text-cream sm:p-8">
          <div className="grid items-center gap-4 sm:grid-cols-2">
            <div>
              <p className="text-sm font-semibold text-cream/60">{latest ? `Latest order · ${latest.code}` : "No orders yet"}</p>
              <p className="mt-2 font-display text-3xl font-bold">{latest ? "Your Nannos is on its way" : "Your first Nannos awaits"}</p>
              {latest ? (
                <>
                  <div className="mt-3"><Badge>{latest.status}</Badge></div>
                  <Link href={`/account/orders/${latest.id}`} className="mt-6 inline-flex items-center gap-2 font-semibold text-butter hover:underline">
                    Track order <ArrowRight className="h-4 w-4" aria-hidden />
                  </Link>
                </>
              ) : (
                <Link href="/customize" className="mt-6 inline-flex items-center gap-2 font-semibold text-butter hover:underline">
                  Open the 3D studio <ArrowRight className="h-4 w-4" aria-hidden />
                </Link>
              )}
            </div>
            <NannosStage config={heroCfg} controls zoom={false} className="aspect-square w-full" />
          </div>
        </div>
        <div className="grid gap-4 sm:grid-cols-3 xl:grid-cols-1">
          {stats.map(({ label, value, icon: Icon, href }) => (
            <Link key={label} href={href} className="flex items-center gap-4 rounded-3xl bg-paper p-5 ring-1 ring-line transition hover:ring-ink/20">
              <span className="grid h-12 w-12 place-items-center rounded-2xl bg-sand"><Icon className="h-5 w-5" aria-hidden /></span>
              <div>
                <p className="font-display text-3xl font-extrabold tabular-nums">{value ?? "–"}</p>
                <p className="text-sm text-muted">{label}</p>
              </div>
            </Link>
          ))}
        </div>
      </div>
      <Panel title="Recent orders" className="mt-5" action={<Link href="/account/orders" className="text-sm font-semibold underline underline-offset-4">View all</Link>}>
        {orders.loading ? (
          <Skeleton className="h-24" />
        ) : !orders.data?.orders.length ? (
          <Empty title="No orders yet" text="Design your Nannos and send an order request. It will show up here." action={<LinkButton href="/customize" size="sm">Start designing</LinkButton>} />
        ) : (
          <ul className="divide-y divide-line">
            {orders.data.orders.slice(0, 4).map((o) => (
              <li key={o.id}>
                <Link href={`/account/orders/${o.id}`} className="flex items-center gap-4 py-3 hover:opacity-80">
                  <ConfigDots config={o.config} />
                  <span className="font-semibold">{o.code}</span>
                  <span className="hidden text-sm text-muted sm:inline">{dateFmt(o.createdAt)}</span>
                  <span className="ml-auto text-sm font-semibold">{money(o.total)}</span>
                  <Badge>{o.status}</Badge>
                </Link>
              </li>
            ))}
          </ul>
        )}
      </Panel>
    </>
  );
}
