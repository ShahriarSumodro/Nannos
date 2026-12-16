"use client";

import Link from "next/link";
import { Bot, DollarSign, Eye, Inbox, Package, Users } from "lucide-react";
import { ErrorNote, Panel, PageTitle, Skeleton } from "@/components/dash/shell";
import { HBars, TrendArea, TwoLines } from "@/components/admin/dynamic-charts";
import { Kpi, TableView } from "@/components/admin/kpi";
import { Badge, dateFmt, money } from "@/components/ui/misc";
import { useApi } from "@/lib/client/api";
import { BODY_COLORS, EYE_STYLES, HEADWEAR, OUTFITS, labelOf } from "@/lib/nannos-config";

type Stats = {
  totals: { customers: number; newCustomers: number; orders: number; newOrders: number; pipelineCents: number; devices: number; pending: number; views: number };
  previous: { newCustomers: number; newOrders: number; pipelineCents: number };
  byStatus: { status: string; n: number }[];
  series: { day: string; signups: number; orders: number; revenue: number; views: number }[];
  topPages: { path: string; n: number }[];
  popular: Record<"body" | "outfit" | "headwear" | "eyes", { k: string; n: number }[]>;
  recentOrders: { id: string; code: string; status: string; createdAt: number; cents: number; userName: string; userEmail: string }[];
  recentUsers: { id: string; name: string; email: string; createdAt: number }[];
};

const PIPE = ["requested", "confirmed", "printing", "assembling", "shipped", "delivered", "cancelled"];

export default function AdminHome() {
  const { data, error, loading } = useApi<Stats>("/api/admin/stats");
  if (loading) return <div className="grid gap-5"><Skeleton className="h-28" /><Skeleton className="h-72" /><Skeleton className="h-72" /></div>;
  if (!data) return <ErrorNote error={error} />;
  const t = data.totals;
  const p = data.previous;
  const statusRows = PIPE.map((s) => ({ label: s[0].toUpperCase() + s.slice(1), value: data.byStatus.find((b) => b.status === s)?.n ?? 0 }));
  const pop = (key: keyof Stats["popular"], list: { id: string; label: string }[]) => data.popular[key].map((r) => ({ label: labelOf(list, r.k), value: r.n }));

  return (
    <>
      <PageTitle title="Dashboard" sub="Last 30 days across the store, customers and devices." />
      {t.pending > 0 && (
        <Link href="/admin/orders?status=requested" className="mb-5 flex items-center gap-3 rounded-3xl bg-butter/60 p-4 font-semibold transition hover:bg-butter">
          <Inbox className="h-5 w-5" aria-hidden /> {t.pending} order request{t.pending > 1 ? "s" : ""} waiting for confirmation →
        </Link>
      )}
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <Kpi label="Order pipeline" value={money(t.pipelineCents / 100)} icon={DollarSign} current={t.pipelineCents} prev={p.pipelineCents} />
        <Kpi label="New orders" value={String(t.newOrders)} icon={Package} current={t.newOrders} prev={p.newOrders} />
        <Kpi label="New customers" value={String(t.newCustomers)} icon={Users} current={t.newCustomers} prev={p.newCustomers} />
        <Kpi label="Page views" value={t.views.toLocaleString()} icon={Eye} hint="last 30 days" />
      </div>
      <div className="mt-4 grid gap-4 sm:grid-cols-3">
        {[
          ["Total customers", t.customers, Users],
          ["All-time orders", t.orders, Package],
          ["Linked devices", t.devices, Bot],
        ].map(([l, v, I]) => {
          const Icon = I as typeof Users;
          return (
            <div key={l as string} className="flex items-center gap-3 rounded-3xl bg-ink p-4 text-cream">
              <Icon className="h-5 w-5 text-butter" aria-hidden />
              <span className="text-sm text-cream/70">{l as string}</span>
              <span className="ml-auto font-display text-2xl font-bold tabular-nums">{v as number}</span>
            </div>
          );
        })}
      </div>

      <div className="mt-5 grid gap-5 xl:grid-cols-2">
        <Panel title="Website traffic">
          <TrendArea data={data.series} dataKey="views" name="Page views" />
          <TableView rows={data.series} cols={[["day", "Day"], ["views", "Views"]]} />
        </Panel>
        <Panel title="Orders & sign-ups per day">
          <TwoLines data={data.series} a={["orders", "Orders"]} b={["signups", "Sign-ups"]} />
          <TableView rows={data.series} cols={[["day", "Day"], ["orders", "Orders"], ["signups", "Sign-ups"]]} />
        </Panel>
        <Panel title="Order value per day (estimated)">
          <TrendArea data={data.series} dataKey="revenue" name="Order value" money />
          <TableView rows={data.series} cols={[["day", "Day"], ["revenue", "Value ($)"]]} />
        </Panel>
        <Panel title="Orders by status (all time)">
          <HBars data={statusRows} />
        </Panel>
      </div>

      <h2 className="mb-3 mt-8 text-xl font-bold">What customers pick</h2>
      <div className="grid gap-5 md:grid-cols-2 xl:grid-cols-4">
        <Panel title="Shell colour">{data.popular.body.length ? <HBars data={pop("body", BODY_COLORS)} /> : <p className="text-sm text-muted">No orders yet</p>}</Panel>
        <Panel title="Outfit">{data.popular.outfit.length ? <HBars data={pop("outfit", OUTFITS)} /> : <p className="text-sm text-muted">No orders yet</p>}</Panel>
        <Panel title="Headwear">{data.popular.headwear.length ? <HBars data={pop("headwear", HEADWEAR)} /> : <p className="text-sm text-muted">No orders yet</p>}</Panel>
        <Panel title="Eye style">{data.popular.eyes.length ? <HBars data={pop("eyes", EYE_STYLES)} /> : <p className="text-sm text-muted">No orders yet</p>}</Panel>
      </div>

      <div className="mt-5 grid gap-5 xl:grid-cols-[1.4fr_1fr_1fr]">
        <Panel title="Latest orders" action={<Link href="/admin/orders" className="text-sm font-semibold underline underline-offset-4">All orders</Link>}>
          <ul className="divide-y divide-line">
            {data.recentOrders.map((o) => (
              <li key={o.id}>
                <Link href={`/admin/orders/${o.id}`} className="flex items-center gap-3 py-2.5 text-sm hover:opacity-75">
                  <span className="font-bold">{o.code}</span>
                  <span className="truncate text-muted">{o.userName}</span>
                  <span className="ml-auto font-semibold">{money(o.cents / 100)}</span>
                  <Badge>{o.status}</Badge>
                </Link>
              </li>
            ))}
            {!data.recentOrders.length && <li className="py-6 text-center text-sm text-muted">No orders yet</li>}
          </ul>
        </Panel>
        <Panel title="New customers">
          <ul className="divide-y divide-line">
            {data.recentUsers.map((u) => (
              <li key={u.id}>
                <Link href={`/admin/users/${u.id}`} className="flex items-center gap-3 py-2.5 text-sm hover:opacity-75">
                  <span className="grid h-8 w-8 shrink-0 place-items-center rounded-full bg-sand font-bold uppercase">{u.name[0]}</span>
                  <span className="min-w-0 flex-1 truncate"><b>{u.name}</b><br /><span className="text-muted">{u.email}</span></span>
                  <span className="text-xs text-muted">{dateFmt(u.createdAt)}</span>
                </Link>
              </li>
            ))}
            {!data.recentUsers.length && <li className="py-6 text-center text-sm text-muted">No customers yet</li>}
          </ul>
        </Panel>
        <Panel title="Top pages">
          {data.topPages.length ? <HBars data={data.topPages.map((r) => ({ label: r.path, value: r.n }))} /> : <p className="text-sm text-muted">No visits recorded yet</p>}
        </Panel>
      </div>
    </>
  );
}
