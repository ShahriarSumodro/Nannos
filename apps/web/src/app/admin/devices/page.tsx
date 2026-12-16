"use client";

import { ErrorNote, PageTitle, Skeleton } from "@/components/dash/shell";
import { ConfigDots } from "@/components/dash/config-chips";
import { DataTable } from "@/components/admin/table";
import { dateFmt, dateTimeFmt } from "@/components/ui/misc";
import { useApi } from "@/lib/client/api";
import type { NannosConfig } from "@/lib/nannos-config";

type D = { id: string; name: string; serial: string; firmware: string | null; config: NannosConfig | null; userEmail: string; userId: string; createdAt: number; lastSeenAt: number | null };

export default function AdminDevices() {
  const { data, error, loading } = useApi<{ devices: D[] }>("/api/admin/devices");
  return (
    <>
      <PageTitle title="Devices" sub="Every Nannos paired through the app." />
      <ErrorNote error={error} />
      {loading ? <Skeleton className="h-80" /> : (
        <DataTable head={["Device", "Serial", "Owner", "Firmware", "Linked", "Last seen"]} empty={!data?.devices.length}>
          {data?.devices.map((d) => (
            <tr key={d.id}>
              <td className="px-4 py-3"><span className="flex items-center gap-2">{d.config && <ConfigDots config={d.config} />}<b>{d.name}</b></span></td>
              <td className="px-4 py-3 font-mono">{d.serial}</td>
              <td className="px-4 py-3"><a href={`/admin/users/${d.userId}`} className="hover:underline">{d.userEmail}</a></td>
              <td className="px-4 py-3">{d.firmware ?? "—"}</td>
              <td className="px-4 py-3 text-muted">{dateFmt(d.createdAt)}</td>
              <td className="px-4 py-3 text-muted">{d.lastSeenAt ? dateTimeFmt(d.lastSeenAt) : "—"}</td>
            </tr>
          ))}
        </DataTable>
      )}
    </>
  );
}
