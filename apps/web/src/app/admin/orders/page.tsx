"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { Search } from "lucide-react";
import { ErrorNote, PageTitle, Skeleton } from "@/components/dash/shell";
import { ConfigDots } from "@/components/dash/config-chips";
import { DataTable, FilterPills } from "@/components/admin/table";
import { Badge, dateFmt, inputCls, money } from "@/components/ui/misc";
import { useApi } from "@/lib/client/api";
import { describeConfig } from "@/lib/nannos-config";
import type { Order } from "@/lib/server/orders";

type S = "" | "requested" | "confirmed" | "printing" | "assembling" | "shipped" | "delivered" | "cancelled";

export default function AdminOrders() {
  const [status, setStatus] = useState<S>("");
  const [q, setQ] = useState("");
  const [debounced, setDebounced] = useState("");
  useEffect(() => {
    const s = new URLSearchParams(window.location.search).get("status");
    if (s) setStatus(s as S);
  }, []);
  useEffect(() => {
    const t = setTimeout(() => setDebounced(q), 300);
    return () => clearTimeout(t);
  }, [q]);
  const { data, error, loading } = useApi<{ orders: Order[] }>(`/api/admin/orders?status=${status}&q=${encodeURIComponent(debounced)}`);

  return (
    <>
      <PageTitle title="Orders" sub="Every order request. Click one to update its status, notes or tracking." />
      <div className="mb-4 flex flex-wrap items-center gap-3">
        <FilterPills
          value={status}
          onChange={setStatus}
          options={[["", "All"], ["requested", "Requested"], ["confirmed", "Confirmed"], ["printing", "Printing"], ["assembling", "Assembling"], ["shipped", "Shipped"], ["delivered", "Delivered"], ["cancelled", "Cancelled"]]}
        />
        <label className="relative ml-auto w-full sm:w-72">
          <span className="sr-only">Search orders</span>
          <Search className="absolute left-4 top-1/2 h-4 w-4 -translate-y-1/2 text-muted" aria-hidden />
          <input value={q} onChange={(e) => setQ(e.target.value)} placeholder="Code, name or email" className={`${inputCls} h-11 pl-10`} />
        </label>
      </div>
      <ErrorNote error={error} />
      {loading && !data ? (
        <Skeleton className="h-96" />
      ) : (
        <DataTable head={["Order", "Customer", "Design", "Qty", "Total", "Status", "Placed"]} empty={!data?.orders.length}>
          {data?.orders.map((o) => (
            <tr key={o.id} className="transition-colors hover:bg-sand/40">
              <td className="px-4 py-3 font-bold"><Link href={`/admin/orders/${o.id}`} className="hover:underline">{o.code}</Link></td>
              <td className="px-4 py-3"><p className="font-semibold">{o.userName}</p><p className="text-xs text-muted">{o.userEmail}</p></td>
              <td className="max-w-[280px] px-4 py-3"><div className="flex items-center gap-2"><ConfigDots config={o.config} /><span className="truncate text-muted">{describeConfig(o.config)}</span></div></td>
              <td className="px-4 py-3 tabular-nums">{o.quantity}</td>
              <td className="px-4 py-3 font-semibold tabular-nums">{money(o.total)}</td>
              <td className="px-4 py-3"><Badge>{o.status}</Badge></td>
              <td className="px-4 py-3 text-muted">{dateFmt(o.createdAt)}</td>
            </tr>
          ))}
        </DataTable>
      )}
    </>
  );
}
