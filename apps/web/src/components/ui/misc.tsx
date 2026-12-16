import type { ReactNode } from "react";

export function Card({ children, className = "" }: { children: ReactNode; className?: string }) {
  return <div className={`rounded-3xl bg-paper ring-1 ring-line shadow-soft ${className}`}>{children}</div>;
}

const statusTone: Record<string, string> = {
  requested: "bg-butter/50 text-[#6d5000]",
  confirmed: "bg-sky/40 text-[#174d82]",
  printing: "bg-lilac/40 text-[#45338f]",
  assembling: "bg-lilac/40 text-[#45338f]",
  shipped: "bg-mint/40 text-[#145f40]",
  delivered: "bg-success/15 text-success",
  cancelled: "bg-ink/10 text-muted",
  active: "bg-success/15 text-success",
  disabled: "bg-ink/10 text-muted",
  spam: "bg-danger/15 text-danger",
  admin: "bg-coral/20 text-coral-deep",
  customer: "bg-sky/30 text-[#174d82]",
};

export function Badge({ children, tone }: { children: ReactNode; tone?: string }) {
  const key = tone ?? String(children);
  return (
    <span className={`inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-semibold capitalize ${statusTone[key] ?? "bg-ink/5 text-ink"}`}>
      {children}
    </span>
  );
}

export function Field({
  label,
  hint,
  error,
  children,
}: {
  label: string;
  hint?: string;
  error?: string;
  children: ReactNode;
}) {
  return (
    <label className="block">
      <span className="mb-1.5 block text-sm font-semibold">{label}</span>
      {children}
      {error ? (
        <span className="mt-1 block text-sm text-danger" role="alert">
          {error}
        </span>
      ) : hint ? (
        <span className="mt-1 block text-sm text-muted">{hint}</span>
      ) : null}
    </label>
  );
}

export const inputCls =
  "w-full h-12 rounded-2xl bg-paper px-4 text-[15px] ring-1 ring-line placeholder:text-muted/60 focus:outline-none focus:ring-2 focus:ring-coral transition";

export const money = (n: number) => new Intl.NumberFormat("en-US", { style: "currency", currency: "USD", maximumFractionDigits: 0 }).format(n);
export const dateFmt = (t: number) => new Date(t).toLocaleDateString("en-US", { month: "short", day: "numeric", year: "numeric" });
export const dateTimeFmt = (t: number) =>
  new Date(t).toLocaleString("en-US", { month: "short", day: "numeric", hour: "numeric", minute: "2-digit" });
