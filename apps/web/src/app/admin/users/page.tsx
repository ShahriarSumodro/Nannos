"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { Search } from "lucide-react";
import { ErrorNote, PageTitle, Skeleton } from "@/components/dash/shell";
import { DataTable, FilterPills } from "@/components/admin/table";
import { Badge, dateFmt, inputCls } from "@/components/ui/misc";
import { useApi } from "@/lib/client/api";

type U = { id: string; email: string; name: string; role: string; status: string; createdAt: number; lastLoginAt: number | null; orderCount: number; deviceCount: number };

export default function AdminUsers() {
  const [status, setStatus] = useState<"" | "active" | "disabled" | "spam">("");
  const [q, setQ] = useState("");
  const [dq, setDq] = useState("");
  useEffect(() => {
    const t = setTimeout(() => setDq(q), 300);
    return () => clearTimeout(t);
  }, [q]);
  const { data, error, loading } = useApi<{ users: U[] }>(`/api/admin/users?role=customer&status=${status}&q=${encodeURIComponent(dq)}`);

  return (
    <>
      <PageTitle title="Customers" sub="Everyone with an account. Open a customer to see orders, devices, designs and account actions." />
      <div className="mb-4 flex flex-wrap items-center gap-3">
        <FilterPills value={status} onChange={setStatus} options={[["", "All"], ["active", "Active"], ["disabled", "Disabled"], ["spam", "Spam"]]} />
        <label className="relative ml-auto w-full sm:w-72">
          <span className="sr-only">Search customers</span>
          <Search className="absolute left-4 top-1/2 h-4 w-4 -translate-y-1/2 text-muted" aria-hidden />
          <input value={q} onChange={(e) => setQ(e.target.value)} placeholder="Name or email" className={`${inputCls} h-11 pl-10`} />
        </label>
      </div>
      <ErrorNote error={error} />
      {loading && !data ? (
        <Skeleton className="h-96" />
      ) : (
        <DataTable head={["Customer", "Status", "Orders", "Devices", "Joined", "Last sign-in"]} empty={!data?.users.length}>
          {data?.users.map((u) => (
            <tr key={u.id} className="hover:bg-sand/40">
              <td className="px-4 py-3">
                <Link href={`/admin/users/${u.id}`} className="flex items-center gap-3">
                  <span className="grid h-9 w-9 shrink-0 place-items-center rounded-full bg-sand font-bold uppercase">{u.name[0]}</span>
                  <span><b className="hover:underline">{u.name}</b><br /><span className="text-xs text-muted">{u.email}</span></span>
                </Link>
              </td>
              <td className="px-4 py-3"><Badge>{u.status}</Badge></td>
              <td className="px-4 py-3 tabular-nums">{u.orderCount}</td>
              <td className="px-4 py-3 tabular-nums">{u.deviceCount}</td>
              <td className="px-4 py-3 text-muted">{dateFmt(u.createdAt)}</td>
              <td className="px-4 py-3 text-muted">{u.lastLoginAt ? dateFmt(u.lastLoginAt) : "—"}</td>
            </tr>
          ))}
        </DataTable>
      )}
    </>
  );
}
