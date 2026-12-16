import type { ReactNode } from "react";

export function DataTable({ head, children, empty }: { head: string[]; children: ReactNode; empty?: boolean }) {
  return (
    <div className="overflow-x-auto rounded-3xl bg-paper ring-1 ring-line">
      <table className="w-full min-w-[720px] text-left text-sm">
        <thead className="border-b border-line bg-sand/50 text-xs uppercase tracking-wider text-muted">
          <tr>{head.map((h) => <th key={h} className="px-4 py-3 font-bold">{h}</th>)}</tr>
        </thead>
        <tbody className="divide-y divide-line">{children}</tbody>
      </table>
      {empty && <p className="p-10 text-center text-muted">Nothing here yet.</p>}
    </div>
  );
}

export function FilterPills<T extends string>({ value, options, onChange }: { value: T; options: [T, string][]; onChange: (v: T) => void }) {
  return (
    <div className="flex flex-wrap gap-1 rounded-full bg-paper p-1 ring-1 ring-line" role="group">
      {options.map(([v, l]) => (
        <button
          key={v}
          onClick={() => onChange(v)}
          aria-pressed={value === v}
          className={`h-9 cursor-pointer rounded-full px-3.5 text-sm font-semibold transition-colors ${value === v ? "bg-ink text-cream" : "text-muted hover:text-ink"}`}
        >
          {l}
        </button>
      ))}
    </div>
  );
}
