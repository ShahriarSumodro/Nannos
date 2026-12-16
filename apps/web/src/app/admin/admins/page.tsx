"use client";

import Link from "next/link";
import { useState } from "react";
import { Trash2, UserPlus } from "lucide-react";
import { ErrorNote, Panel, PageTitle, Skeleton, useDashMe } from "@/components/dash/shell";
import { DataTable } from "@/components/admin/table";
import { Button } from "@/components/ui/button";
import { Badge, Field, dateFmt, dateTimeFmt, inputCls } from "@/components/ui/misc";
import { api, useApi } from "@/lib/client/api";

type U = { id: string; email: string; name: string; status: string; createdAt: number; lastLoginAt: number | null };

export default function AdminsPage() {
  const me = useDashMe();
  const { data, error, loading, reload } = useApi<{ users: U[] }>("/api/admin/users?role=admin");
  const [msg, setMsg] = useState<{ ok: boolean; text: string } | null>(null);

  const create = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    const form = e.currentTarget;
    const f = Object.fromEntries(new FormData(form));
    try {
      await api("/api/admin/users", { method: "POST", json: { ...f, role: "admin" } });
      setMsg({ ok: true, text: `Admin ${f.email} created` });
      form.reset();
      reload();
    } catch (err) {
      setMsg({ ok: false, text: (err as Error).message });
    }
  };
  const remove = async (u: U) => {
    if (!confirm(`Delete admin ${u.email}? This cannot be undone.`)) return;
    try {
      await api(`/api/admin/users/${u.id}`, { method: "DELETE" });
      setMsg({ ok: true, text: `${u.email} deleted` });
      reload();
    } catch (err) {
      setMsg({ ok: false, text: (err as Error).message });
    }
  };

  return (
    <>
      <PageTitle title="Admins" sub="People who can open this panel. Admins can manage customers, orders and other admins." />
      {msg && <p role="status" className={`mb-5 rounded-2xl px-4 py-3 text-sm font-semibold ${msg.ok ? "bg-success/10 text-success" : "bg-danger/10 text-danger"}`}>{msg.text}</p>}
      <ErrorNote error={error} />
      <div className="grid gap-5 xl:grid-cols-[1.6fr_1fr]">
        {loading && !data ? (
          <Skeleton className="h-64" />
        ) : (
          <DataTable head={["Admin", "Status", "Added", "Last sign-in", ""]} empty={!data?.users.length}>
            {data?.users.map((u) => (
              <tr key={u.id}>
                <td className="px-4 py-3"><Link href={`/admin/users/${u.id}`} className="font-bold hover:underline">{u.name}</Link>{u.id === me.id && <span className="ml-2 text-xs text-muted">(you)</span>}<br /><span className="text-xs text-muted">{u.email}</span></td>
                <td className="px-4 py-3"><Badge>{u.status}</Badge></td>
                <td className="px-4 py-3 text-muted">{dateFmt(u.createdAt)}</td>
                <td className="px-4 py-3 text-muted">{u.lastLoginAt ? dateTimeFmt(u.lastLoginAt) : "—"}</td>
                <td className="px-4 py-3 text-right">
                  {u.id !== me.id && (
                    <button onClick={() => remove(u)} className="grid h-9 w-9 cursor-pointer place-items-center rounded-full hover:bg-danger/10 hover:text-danger" aria-label={`Delete ${u.email}`}>
                      <Trash2 className="h-4 w-4" />
                    </button>
                  )}
                </td>
              </tr>
            ))}
          </DataTable>
        )}
        <Panel title="Add an admin">
          <form onSubmit={create} className="grid gap-4">
            <Field label="Name"><input name="name" required className={inputCls} /></Field>
            <Field label="Email"><input name="email" type="email" required autoComplete="off" className={inputCls} /></Field>
            <Field label="Temporary password" hint="At least 8 characters. Ask them to change it after signing in.">
              <input name="password" type="text" required minLength={8} autoComplete="off" className={inputCls} />
            </Field>
            <Button type="submit"><UserPlus className="h-4 w-4" aria-hidden /> Create admin</Button>
          </form>
        </Panel>
      </div>
    </>
  );
}
