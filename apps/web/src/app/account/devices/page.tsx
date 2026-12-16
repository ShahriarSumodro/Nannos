"use client";

import { useState } from "react";
import { Bluetooth, Pencil, Trash2 } from "lucide-react";
import { Empty, ErrorNote, PageTitle, Skeleton } from "@/components/dash/shell";
import { NannosStage } from "@/components/nannos-stage";
import { Button } from "@/components/ui/button";
import { dateFmt } from "@/components/ui/misc";
import { api, useApi } from "@/lib/client/api";
import { DEFAULT_CONFIG, type NannosConfig } from "@/lib/nannos-config";

type Device = { id: string; name: string; serial: string; firmware: string | null; config: NannosConfig | null; lastSeenAt: number | null; createdAt: number };

export default function DevicesPage() {
  const { data, error, loading, reload } = useApi<{ devices: Device[] }>("/api/devices");
  const [err, setErr] = useState<string | null>(null);

  const rename = async (d: Device) => {
    const name = prompt("New name", d.name);
    if (!name) return;
    try {
      await api(`/api/devices/${d.id}`, { method: "PATCH", json: { name } });
      reload();
    } catch (e) {
      setErr((e as Error).message);
    }
  };
  const remove = async (d: Device) => {
    if (!confirm(`Unlink ${d.name}? You can pair it again from the app.`)) return;
    await api(`/api/devices/${d.id}`, { method: "DELETE" }).catch((e) => setErr(e.message));
    reload();
  };

  return (
    <>
      <PageTitle title="My Nannos" sub="Devices linked to your account. Pair a new one from the Nannos app." />
      <ErrorNote error={error ?? err} />
      {loading ? (
        <Skeleton />
      ) : !data?.devices.length ? (
        <Empty title="No Nannos linked yet" text="Open the Nannos app, tap Add Nannos and switch your robot on. It shows up here automatically." />
      ) : (
        <div className="grid gap-5 md:grid-cols-2 xl:grid-cols-3">
          {data.devices.map((d) => (
            <article key={d.id} className="overflow-hidden rounded-3xl bg-paper ring-1 ring-line">
              <div className="bg-gradient-to-b from-[#fff1dc] to-[#f3e8ff]">
                <NannosStage config={d.config ?? DEFAULT_CONFIG} className="aspect-[4/3] w-full" />
              </div>
              <div className="p-5">
                <div className="flex items-center justify-between">
                  <h2 className="text-xl font-bold">{d.name}</h2>
                  <span className="inline-flex items-center gap-1 text-xs font-semibold text-muted"><Bluetooth className="h-3.5 w-3.5" aria-hidden /> {d.serial}</span>
                </div>
                <p className="mt-1 text-sm text-muted">
                  Linked {dateFmt(d.createdAt)} · Firmware {d.firmware ?? "—"}
                  {d.lastSeenAt ? ` · Seen ${dateFmt(d.lastSeenAt)}` : ""}
                </p>
                <div className="mt-4 flex gap-2">
                  <Button variant="secondary" size="sm" onClick={() => rename(d)}><Pencil className="h-4 w-4" aria-hidden /> Rename</Button>
                  <Button variant="ghost" size="sm" onClick={() => remove(d)}><Trash2 className="h-4 w-4" aria-hidden /> Unlink</Button>
                </div>
              </div>
            </article>
          ))}
        </div>
      )}
    </>
  );
}
