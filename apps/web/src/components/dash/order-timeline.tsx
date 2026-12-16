import { Check } from "lucide-react";
import { dateTimeFmt } from "@/components/ui/misc";

const STEPS = ["requested", "confirmed", "printing", "assembling", "shipped", "delivered"];
const LABEL: Record<string, string> = {
  requested: "Request received",
  confirmed: "Confirmed",
  printing: "Printing parts",
  assembling: "Assembling & testing",
  shipped: "Shipped",
  delivered: "Delivered",
  cancelled: "Cancelled",
};

export type OrderEvent = { status: string; note: string | null; createdAt: number };

/** Progress tracker: every stage, with the time it was reached. */
export function OrderTimeline({ status, events }: { status: string; events: OrderEvent[] }) {
  if (status === "cancelled") {
    return (
      <ol className="grid gap-3">
        {events.map((e, i) => (
          <li key={i} className="flex justify-between text-sm">
            <span className="font-semibold">{LABEL[e.status] ?? e.status}{e.note ? ` — ${e.note}` : ""}</span>
            <span className="text-muted">{dateTimeFmt(e.createdAt)}</span>
          </li>
        ))}
      </ol>
    );
  }
  const reached = STEPS.indexOf(status);
  return (
    <ol className="relative grid gap-6">
      {STEPS.map((s, i) => {
        const ev = [...events].reverse().find((e) => e.status === s);
        const done = i <= reached;
        return (
          <li key={s} className="relative flex gap-4">
            {i < STEPS.length - 1 && (
              <span className={`absolute left-[15px] top-8 h-[calc(100%-4px)] w-0.5 ${i < reached ? "bg-success" : "bg-line"}`} aria-hidden />
            )}
            <span
              className={`relative z-10 grid h-8 w-8 shrink-0 place-items-center rounded-full ${
                done ? "bg-success text-white" : "bg-paper text-muted ring-2 ring-line"
              } ${i === reached ? "ring-4 ring-success/25" : ""}`}
            >
              {done ? <Check className="h-4 w-4" aria-hidden /> : <span className="text-xs font-bold">{i + 1}</span>}
            </span>
            <div className="pt-1">
              <p className={`font-semibold ${done ? "" : "text-muted"}`}>{LABEL[s]}</p>
              {ev && <p className="text-sm text-muted">{dateTimeFmt(ev.createdAt)}{ev.note ? ` · ${ev.note}` : ""}</p>}
            </div>
          </li>
        );
      })}
    </ol>
  );
}
