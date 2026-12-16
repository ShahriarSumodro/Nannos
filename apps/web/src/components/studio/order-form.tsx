"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useMemo, useState } from "react";
import { Minus, Pencil, Plus } from "lucide-react";
import { NannosStage } from "@/components/nannos-stage";
import { Button, btn } from "@/components/ui/button";
import { Field, inputCls, money } from "@/components/ui/misc";
import { api, useMe } from "@/lib/client/api";
import { decodeConfig, describeConfig, encodeConfig, priceOf } from "@/lib/nannos-config";

export function OrderForm() {
  const params = useSearchParams();
  const router = useRouter();
  const me = useMe();
  const cfg = useMemo(() => decodeConfig(params), [params]);
  const [qty, setQty] = useState(1);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const unit = priceOf(cfg);
  const back = `/order?${encodeConfig(cfg)}`;

  const submit = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    const f = Object.fromEntries(new FormData(e.currentTarget)) as Record<string, string>;
    setBusy(true);
    setError(null);
    try {
      const r = await api<{ id: string }>("/api/orders", {
        method: "POST",
        json: {
          config: cfg,
          quantity: qty,
          notes: f.notes,
          shipping: { name: f.name, phone: f.phone, address: f.address, city: f.city, postcode: f.postcode, country: f.country },
        },
      });
      router.push(`/account/orders/${r.id}?new=1`);
    } catch (err) {
      setError((err as Error).message);
      setBusy(false);
    }
  };

  return (
    <div className="mt-10 grid gap-8 lg:grid-cols-[1fr_1.2fr]">
      <aside className="h-fit rounded-5xl bg-paper p-5 ring-1 ring-line lg:sticky lg:top-24">
        <div className="overflow-hidden rounded-4xl bg-gradient-to-b from-[#fff1dc] to-[#f3e8ff]">
          <NannosStage config={cfg} controls zoom={false} autoRotate className="aspect-square w-full" />
        </div>
        <p className="mt-4 text-sm text-muted">{describeConfig(cfg)}</p>
        <div className="mt-4 flex items-center justify-between">
          <Link href={`/customize?${encodeConfig(cfg)}`} className={btn("secondary", "sm")}>
            <Pencil className="h-4 w-4" aria-hidden /> Edit design
          </Link>
          <div className="flex items-center gap-2" role="group" aria-label="Quantity">
            <button type="button" className="grid h-10 w-10 cursor-pointer place-items-center rounded-full bg-sand" onClick={() => setQty((q) => Math.max(1, q - 1))} aria-label="Fewer">
              <Minus className="h-4 w-4" />
            </button>
            <span className="w-6 text-center font-bold tabular-nums" aria-live="polite">{qty}</span>
            <button type="button" className="grid h-10 w-10 cursor-pointer place-items-center rounded-full bg-sand" onClick={() => setQty((q) => Math.min(5, q + 1))} aria-label="More">
              <Plus className="h-4 w-4" />
            </button>
          </div>
        </div>
        <div className="mt-5 flex items-baseline justify-between border-t border-line pt-5">
          <span className="text-muted">Estimated total</span>
          <span className="font-display text-3xl font-extrabold">{money(unit * qty)}</span>
        </div>
      </aside>

      <div className="rounded-5xl bg-paper p-6 ring-1 ring-line sm:p-10">
        {me === undefined ? (
          <div className="h-80 animate-pulse rounded-3xl bg-sand/60" />
        ) : !me ? (
          <div className="py-10 text-center">
            <h2 className="text-2xl font-bold">Sign in to send your request</h2>
            <p className="mt-2 text-muted">We&apos;ll keep your design. You can track the order in your account and in the app.</p>
            <div className="mt-6 flex justify-center gap-3">
              <Link href={`/signin?next=${encodeURIComponent(back)}`} className={btn("primary")}>Sign in</Link>
              <Link href={`/signup?next=${encodeURIComponent(back)}`} className={btn("secondary")}>Create account</Link>
            </div>
          </div>
        ) : (
          <form onSubmit={submit} className="grid gap-5">
            <h2 className="text-2xl font-bold">Shipping details</h2>
            <div className="grid gap-5 sm:grid-cols-2">
              <Field label="Full name"><input name="name" required autoComplete="name" defaultValue={me.name} className={inputCls} /></Field>
              <Field label="Phone" hint="Optional, for the courier"><input name="phone" type="tel" autoComplete="tel" defaultValue={me.phone ?? ""} className={inputCls} /></Field>
            </div>
            <Field label="Street address"><input name="address" required autoComplete="street-address" className={inputCls} /></Field>
            <div className="grid gap-5 sm:grid-cols-3">
              <Field label="City"><input name="city" required autoComplete="address-level2" className={inputCls} /></Field>
              <Field label="Postcode"><input name="postcode" autoComplete="postal-code" className={inputCls} /></Field>
              <Field label="Country"><input name="country" required autoComplete="country-name" className={inputCls} /></Field>
            </div>
            <Field label="Notes" hint="Anything we should know? A name for your Nannos?">
              <textarea name="notes" rows={3} maxLength={1000} className={`${inputCls} h-auto py-3`} />
            </Field>
            {error && <p role="alert" className="rounded-2xl bg-danger/10 px-4 py-3 text-sm font-semibold text-danger">{error}</p>}
            <Button type="submit" size="lg" disabled={busy}>{busy ? "Sending…" : "Send order request"}</Button>
            <p className="text-center text-sm text-muted">No payment is taken. You can cancel any time before printing starts.</p>
          </form>
        )}
      </div>
    </div>
  );
}
