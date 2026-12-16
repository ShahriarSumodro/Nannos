"use client";

import { ErrorNote, PageTitle, Skeleton } from "@/components/dash/shell";
import { DataTable } from "@/components/admin/table";
import { dateTimeFmt } from "@/components/ui/misc";
import { useApi } from "@/lib/client/api";

type E = { id: number; actorEmail: string | null; action: string; target: string | null; detail: string | null; createdAt: number };

export default function ActivityPage() {
  const { data, error, loading } = useApi<{ entries: E[] }>("/api/admin/audit");
  return (
    <>
      <PageTitle title="Activity log" sub="The latest 200 account, order and admin actions." />
      <ErrorNote error={error} />
      {loading ? <Skeleton className="h-80" /> : (
        <DataTable head={["When", "Who", "Action", "Target", "Details"]} empty={!data?.entries.length}>
          {data?.entries.map((e) => (
            <tr key={e.id}>
              <td className="whitespace-nowrap px-4 py-2.5 text-muted">{dateTimeFmt(e.createdAt)}</td>
              <td className="px-4 py-2.5">{e.actorEmail ?? "system"}</td>
              <td className="px-4 py-2.5"><code className="rounded-lg bg-sand px-1.5 py-0.5 text-xs">{e.action}</code></td>
              <td className="px-4 py-2.5 font-mono text-xs">{e.target}</td>
              <td className="max-w-[320px] truncate px-4 py-2.5 text-xs text-muted" title={e.detail ?? ""}>{e.detail}</td>
            </tr>
          ))}
        </DataTable>
      )}
    </>
  );
}
