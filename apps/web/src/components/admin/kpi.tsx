import { ArrowDownRight, ArrowUpRight, type LucideIcon } from "lucide-react";

/** KPI tile: hero number + change vs the previous 30 days. Change is shown with icon + sign, not colour alone. */
export function Kpi({ label, value, prev, current, icon: Icon, hint }: { label: string; value: string; prev?: number; current?: number; icon: LucideIcon; hint?: string }) {
  let delta: number | null = null;
  if (prev !== undefined && current !== undefined) delta = prev === 0 ? (current > 0 ? 100 : 0) : Math.round(((current - prev) / prev) * 100);
  const up = (delta ?? 0) >= 0;
  return (
    <div className="rounded-3xl bg-paper p-5 ring-1 ring-line">
      <div className="flex items-center justify-between">
        <p className="text-sm font-semibold text-muted">{label}</p>
        <span className="grid h-9 w-9 place-items-center rounded-xl bg-sand"><Icon className="h-4 w-4" aria-hidden /></span>
      </div>
      <p className="mt-3 font-display text-3xl font-extrabold tabular-nums">{value}</p>
      <p className="mt-1 flex items-center gap-1 text-xs font-semibold text-muted">
        {delta !== null && (
          <span className={`inline-flex items-center gap-0.5 rounded-full px-1.5 py-0.5 ${up ? "bg-success/10 text-success" : "bg-danger/10 text-danger"}`}>
            {up ? <ArrowUpRight className="h-3 w-3" aria-hidden /> : <ArrowDownRight className="h-3 w-3" aria-hidden />}
            {up ? "+" : ""}{delta}%
          </span>
        )}
        {hint ?? "vs previous 30 days"}
      </p>
    </div>
  );
}

/** Accessible table view of a series (toggle under a chart). */
export function TableView({ rows, cols }: { rows: Record<string, string | number>[]; cols: [string, string][] }) {
  return (
    <details className="mt-3 text-sm">
      <summary className="cursor-pointer font-semibold text-muted hover:text-ink">View as table</summary>
      <div className="mt-2 max-h-60 overflow-auto rounded-2xl ring-1 ring-line">
        <table className="w-full text-left">
          <thead className="sticky top-0 bg-sand">
            <tr>{cols.map(([, l]) => <th key={l} className="px-3 py-2 font-semibold">{l}</th>)}</tr>
          </thead>
          <tbody>
            {rows.map((r, i) => (
              <tr key={i} className="border-t border-line">
                {cols.map(([k]) => <td key={k} className="px-3 py-1.5 tabular-nums">{r[k]}</td>)}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </details>
  );
}
