"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { use, useState } from "react";
import { ArrowLeft, Ban, CheckCircle2, KeyRound, ShieldAlert, ShieldCheck, Trash2 } from "lucide-react";
import { ErrorNote, Panel, PageTitle, Skeleton, useDashMe } from "@/components/dash/shell";
import { ConfigDots, ConfigTable } from "@/components/dash/config-chips";
import { Button } from "@/components/ui/button";
import { Badge, dateFmt, dateTimeFmt, inputCls, money } from "@/components/ui/misc";
import { api, useApi } from "@/lib/client/api";
import { describeConfig, type NannosConfig } from "@/lib/nannos-config";
import type { Order } from "@/lib/server/orders";

type Detail = {
  user: { id: string; email: string; name: string; role: string; status: string; phone: string | null; createdAt: number; lastLoginAt: number | null };
  orders: Order[];
  devices: { id: string; name: string; serial: string; firmware: string | null; config: NannosConfig | null; createdAt: number; lastSeenAt: number | null }[];
  designs: { id: string; name: string; config: NannosConfig; createdAt: number }[];
  sessions: { kind: string; userAgent: string | null; createdAt: number }[];
};

export default function AdminUser({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const me = useDashMe();
  const router = useRouter();
  const { data, error, loading, reload } = useApi<Detail>(`/api/admin/users/${id}`);
  const [msg, setMsg] = useState<{ ok: boolean; text: string } | null>(null);
  const [pw, setPw] = useState("");
  const [open, setOpen] = useState<string | null>(null);

  const run = async (fn: () => Promise<unknown>, done: string) => {
    try {
      await fn();
      setMsg({ ok: true, text: done });
      reload();
    } catch (e) {
      setMsg({ ok: false, text: (e as Error).message });
    }
  };
  const setStatus = (status: string) => run(() => api(`/api/admin/users/${id}`, { method: "PATCH", json: { status } }), `Status set to ${status}`);
  const setRole = (role: string) => run(() => api(`/api/admin/users/${id}`, { method: "PATCH", json: { role } }), `Role set to ${role}`);
  const resetPw = () =>
    run(async () => {
      await api(`/api/admin/users/${id}/password`, { method: "POST", json: { password: pw } });
      setPw("");
    }, "Password updated. The user was signed out everywhere.");
  const del = async () => {
    if (!confirm(`Permanently delete ${data?.user.email} and all their orders, devices and designs? This cannot be undone.`)) return;
    try {
      await api(`/api/admin/users/${id}`, { method: "DELETE" });
      router.replace(data?.user.role === "admin" ? "/admin/admins" : "/admin/users");
    } catch (e) {
      setMsg({ ok: false, text: (e as Error).message });
    }
  };

  if (loading && !data) return <Skeleton className="h-96" />;
  if (!data) return <ErrorNote error={error} />;
  const u = data.user;
  const self = u.id === me.id;

  return (
    <>
      <Link href={u.role === "admin" ? "/admin/admins" : "/admin/users"} className="mb-4 inline-flex items-center gap-2 text-sm font-semibold text-muted hover:text-ink"><ArrowLeft className="h-4 w-4" aria-hidden /> Back</Link>
      <PageTitle title={u.name} sub={`${u.email}${u.phone ? " · " + u.phone : ""} · joined ${dateFmt(u.createdAt)} · last sign-in ${u.lastLoginAt ? dateTimeFmt(u.lastLoginAt) : "never"}`} actions={<><Badge>{u.role}</Badge><Badge>{u.status}</Badge></>} />
      {msg && <p role="status" className={`mb-5 rounded-2xl px-4 py-3 text-sm font-semibold ${msg.ok ? "bg-success/10 text-success" : "bg-danger/10 text-danger"}`}>{msg.text}</p>}

      <div className="grid gap-5 xl:grid-cols-[1fr_1.6fr]">
        <div className="grid content-start gap-5">
          <Panel title="Account actions">
            <div className="grid gap-2">
              {u.status !== "active" && <Button variant="secondary" onClick={() => setStatus("active")}><CheckCircle2 className="h-4 w-4" aria-hidden /> Enable account</Button>}
              {u.status !== "disabled" && !self && <Button variant="secondary" onClick={() => setStatus("disabled")}><Ban className="h-4 w-4" aria-hidden /> Disable account</Button>}
              {u.status !== "spam" && !self && <Button variant="secondary" onClick={() => setStatus("spam")}><ShieldAlert className="h-4 w-4" aria-hidden /> Mark as spam</Button>}
              {u.role === "customer" ? (
                <Button variant="secondary" onClick={() => confirm(`Give ${u.email} full admin access?`) && setRole("admin")}><ShieldCheck className="h-4 w-4" aria-hidden /> Make admin</Button>
              ) : (
                !self && <Button variant="secondary" onClick={() => setRole("customer")}><ShieldCheck className="h-4 w-4" aria-hidden /> Remove admin role</Button>
              )}
            </div>
            <form className="mt-5 border-t border-line pt-5" onSubmit={(e) => { e.preventDefault(); resetPw(); }}>
              <label className="mb-1.5 block text-sm font-semibold" htmlFor="newpw">Set a new password</label>
              <div className="flex gap-2">
                <input id="newpw" type="text" value={pw} onChange={(e) => setPw(e.target.value)} minLength={8} required placeholder="At least 8 characters" autoComplete="off" className={inputCls} />
                <Button type="submit" variant="primary"><KeyRound className="h-4 w-4" aria-hidden /> Set</Button>
              </div>
              <p className="mt-1.5 text-xs text-muted">Share it with the customer privately. They are signed out on all devices.</p>
            </form>
            {!self && (
              <div className="mt-5 border-t border-line pt-5">
                <Button variant="danger" onClick={del}><Trash2 className="h-4 w-4" aria-hidden /> Delete user</Button>
              </div>
            )}
          </Panel>
          <Panel title="Active sessions">
            {data.sessions.length ? (
              <ul className="grid gap-2 text-sm">
                {data.sessions.map((s, i) => (
                  <li key={i} className="rounded-2xl bg-sand/50 p-3">
                    <b className="capitalize">{s.kind}</b> · {dateTimeFmt(s.createdAt)}
                    <p className="truncate text-xs text-muted">{s.userAgent}</p>
                  </li>
                ))}
              </ul>
            ) : <p className="text-sm text-muted">Not signed in anywhere.</p>}
          </Panel>
        </div>

        <div className="grid content-start gap-5">
          <Panel title={`Orders (${data.orders.length})`}>
            {data.orders.length ? (
              <ul className="divide-y divide-line">
                {data.orders.map((o) => (
                  <li key={o.id} className="py-3">
                    <div className="flex items-center gap-3">
                      <ConfigDots config={o.config} />
                      <Link href={`/admin/orders/${o.id}`} className="font-bold hover:underline">{o.code}</Link>
                      <span className="text-sm text-muted">{dateFmt(o.createdAt)}</span>
                      <span className="ml-auto text-sm font-semibold">{money(o.total)}</span>
                      <Badge>{o.status}</Badge>
                      <button className="cursor-pointer text-sm font-semibold underline underline-offset-4" onClick={() => setOpen(open === o.id ? null : o.id)} aria-expanded={open === o.id}>
                        {open === o.id ? "Hide" : "Parts"}
                      </button>
                    </div>
                    {open === o.id && <div className="mt-3 rounded-2xl bg-sand/40 px-4"><ConfigTable config={o.config} /></div>}
                  </li>
                ))}
              </ul>
            ) : <p className="text-sm text-muted">No orders.</p>}
          </Panel>
          <Panel title={`Devices (${data.devices.length})`}>
            {data.devices.length ? (
              <ul className="divide-y divide-line text-sm">
                {data.devices.map((d) => (
                  <li key={d.id} className="flex flex-wrap items-center gap-3 py-3">
                    {d.config && <ConfigDots config={d.config} />}
                    <b>{d.name}</b>
                    <span className="font-mono text-muted">{d.serial}</span>
                    <span className="ml-auto text-muted">FW {d.firmware ?? "—"} · linked {dateFmt(d.createdAt)}</span>
                  </li>
                ))}
              </ul>
            ) : <p className="text-sm text-muted">No devices linked.</p>}
          </Panel>
          <Panel title={`Saved designs (${data.designs.length})`}>
            {data.designs.length ? (
              <ul className="divide-y divide-line text-sm">
                {data.designs.map((d) => (
                  <li key={d.id} className="flex items-center gap-3 py-3">
                    <ConfigDots config={d.config} />
                    <b>{d.name}</b>
                    <span className="truncate text-muted">{describeConfig(d.config)}</span>
                  </li>
                ))}
              </ul>
            ) : <p className="text-sm text-muted">No saved designs.</p>}
          </Panel>
        </div>
      </div>
    </>
  );
}
