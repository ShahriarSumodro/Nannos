"use client";

import { useState } from "react";
import { Panel, PageTitle, useDashMe } from "@/components/dash/shell";
import { Button } from "@/components/ui/button";
import { Field, inputCls } from "@/components/ui/misc";
import { api } from "@/lib/client/api";

export default function SettingsPage() {
  const me = useDashMe();
  const [msg, setMsg] = useState<{ ok: boolean; text: string } | null>(null);

  const submit = async (e: React.FormEvent<HTMLFormElement>, payload: (f: Record<string, string>) => object, done: string) => {
    e.preventDefault();
    const form = e.currentTarget;
    const f = Object.fromEntries(new FormData(form)) as Record<string, string>;
    try {
      await api("/api/auth/me", { method: "PATCH", json: payload(f) });
      setMsg({ ok: true, text: done });
      if (done.includes("Password")) form.reset();
    } catch (err) {
      setMsg({ ok: false, text: (err as Error).message });
    }
  };

  return (
    <>
      <PageTitle title="Settings" sub="Your profile and password." />
      {msg && (
        <p role="status" className={`mb-5 rounded-2xl px-4 py-3 text-sm font-semibold ${msg.ok ? "bg-success/10 text-success" : "bg-danger/10 text-danger"}`}>{msg.text}</p>
      )}
      <div className="grid max-w-3xl gap-5">
        <Panel title="Profile">
          <form className="grid gap-4" onSubmit={(e) => submit(e, (f) => ({ name: f.name, phone: f.phone }), "Profile saved")}>
            <Field label="Email" hint="Contact support to change your email"><input value={me.email} disabled className={`${inputCls} opacity-60`} /></Field>
            <div className="grid gap-4 sm:grid-cols-2">
              <Field label="Name"><input name="name" required defaultValue={me.name} className={inputCls} /></Field>
              <Field label="Phone"><input name="phone" type="tel" defaultValue={me.phone ?? ""} className={inputCls} /></Field>
            </div>
            <Button type="submit" className="justify-self-start">Save profile</Button>
          </form>
        </Panel>
        <Panel title="Password">
          <form className="grid gap-4" onSubmit={(e) => submit(e, (f) => ({ currentPassword: f.current, newPassword: f.next }), "Password changed")}>
            <div className="grid gap-4 sm:grid-cols-2">
              <Field label="Current password"><input name="current" type="password" required autoComplete="current-password" className={inputCls} /></Field>
              <Field label="New password" hint="At least 8 characters"><input name="next" type="password" required minLength={8} autoComplete="new-password" className={inputCls} /></Field>
            </div>
            <Button type="submit" className="justify-self-start">Change password</Button>
          </form>
        </Panel>
      </div>
    </>
  );
}
