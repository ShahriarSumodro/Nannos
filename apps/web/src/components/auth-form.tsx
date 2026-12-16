"use client";

import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useState } from "react";
import { Eye, EyeOff } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Field, inputCls } from "@/components/ui/misc";
import { api, type Me } from "@/lib/client/api";

export function AuthForm({ mode }: { mode: "signin" | "signup" }) {
  const params = useSearchParams();
  const next = params.get("next");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [show, setShow] = useState(false);

  const submit = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    const f = Object.fromEntries(new FormData(e.currentTarget));
    setBusy(true);
    setError(null);
    try {
      const { user } = await api<{ user: Me }>(mode === "signin" ? "/api/auth/login" : "/api/auth/register", { method: "POST", json: f });
      // Only allow relative redirects.
      const safeNext = next && next.startsWith("/") && !next.startsWith("//") ? next : null;
      window.location.href = safeNext ?? (user.role === "admin" ? "/admin" : "/account");
    } catch (err) {
      setError((err as Error).message);
      setBusy(false);
    }
  };

  const q = next ? `?next=${encodeURIComponent(next)}` : "";
  return (
    <>
      <h1 className="text-4xl font-extrabold">{mode === "signin" ? "Sign in" : "Create your account"}</h1>
      <p className="mt-2 text-muted">
        {mode === "signin" ? "Track orders, manage your Nannos and saved designs." : "Save designs, request orders and link your Nannos."}
      </p>
      <form onSubmit={submit} className="mt-8 grid gap-5" noValidate={false}>
        {mode === "signup" && (
          <Field label="Name">
            <input name="name" required autoComplete="name" className={inputCls} />
          </Field>
        )}
        <Field label="Email">
          <input name="email" type="email" required autoComplete="email" className={inputCls} />
        </Field>
        <Field label="Password" hint={mode === "signup" ? "At least 8 characters" : undefined}>
          <div className="relative">
            <input
              name="password"
              type={show ? "text" : "password"}
              required
              minLength={mode === "signup" ? 8 : undefined}
              autoComplete={mode === "signin" ? "current-password" : "new-password"}
              className={`${inputCls} pr-12`}
            />
            <button
              type="button"
              onClick={() => setShow((s) => !s)}
              className="absolute right-1 top-1 grid h-10 w-10 cursor-pointer place-items-center rounded-xl text-muted hover:text-ink"
              aria-label={show ? "Hide password" : "Show password"}
            >
              {show ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
            </button>
          </div>
        </Field>
        {error && (
          <p role="alert" className="rounded-2xl bg-danger/10 px-4 py-3 text-sm font-semibold text-danger">
            {error}
          </p>
        )}
        <Button type="submit" size="lg" disabled={busy}>
          {busy ? "One moment…" : mode === "signin" ? "Sign in" : "Create account"}
        </Button>
      </form>
      <p className="mt-6 text-center text-sm text-muted">
        {mode === "signin" ? (
          <>New here? <Link href={`/signup${q}`} className="font-semibold text-ink underline underline-offset-4">Create an account</Link></>
        ) : (
          <>Already have an account? <Link href={`/signin${q}`} className="font-semibold text-ink underline underline-offset-4">Sign in</Link></>
        )}
      </p>
    </>
  );
}
