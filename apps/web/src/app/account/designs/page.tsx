"use client";

import Link from "next/link";
import { Trash2 } from "lucide-react";
import { Empty, ErrorNote, PageTitle, Skeleton } from "@/components/dash/shell";
import { ConfigDots } from "@/components/dash/config-chips";
import { LinkButton, btn } from "@/components/ui/button";
import { dateFmt, money } from "@/components/ui/misc";
import { api, useApi } from "@/lib/client/api";
import { describeConfig, encodeConfig, priceOf, type NannosConfig } from "@/lib/nannos-config";

type Design = { id: string; name: string; config: NannosConfig; createdAt: number };

export default function DesignsPage() {
  const { data, error, loading, reload } = useApi<{ designs: Design[] }>("/api/designs");
  const remove = async (id: string) => {
    if (!confirm("Delete this design?")) return;
    await api(`/api/designs/${id}`, { method: "DELETE" });
    reload();
  };
  return (
    <>
      <PageTitle title="Saved designs" sub="Designs you saved in the 3D studio." actions={<LinkButton href="/customize">Open studio</LinkButton>} />
      <ErrorNote error={error} />
      {loading ? (
        <Skeleton />
      ) : !data?.designs.length ? (
        <Empty title="Nothing saved yet" text="Press Save in the 3D studio to keep a design for later." />
      ) : (
        <ul className="grid gap-3">
          {data.designs.map((d) => (
            <li key={d.id} className="flex flex-wrap items-center gap-4 rounded-3xl bg-paper p-5 ring-1 ring-line">
              <ConfigDots config={d.config} />
              <div className="min-w-0 flex-1">
                <p className="font-bold">{d.name} <span className="font-normal text-muted">· {dateFmt(d.createdAt)}</span></p>
                <p className="truncate text-sm text-muted">{describeConfig(d.config)}</p>
              </div>
              <span className="font-semibold">{money(priceOf(d.config))}</span>
              <Link href={`/customize?${encodeConfig(d.config)}`} className={btn("secondary", "sm")}>Open</Link>
              <Link href={`/order?${encodeConfig(d.config)}`} className={btn("primary", "sm")}>Order</Link>
              <button onClick={() => remove(d.id)} className="grid h-9 w-9 cursor-pointer place-items-center rounded-full hover:bg-ink/5" aria-label={`Delete ${d.name}`}>
                <Trash2 className="h-4 w-4" />
              </button>
            </li>
          ))}
        </ul>
      )}
    </>
  );
}
