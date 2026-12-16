"use client";

// Chart palette: validated reference slots (dataviz skill) — blue, orange, aqua.
import {
  Area,
  AreaChart,
  Bar,
  BarChart,
  CartesianGrid,
  LabelList,
  Legend,
  Line,
  LineChart,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from "recharts";

export const SERIES = ["#257de0", "#f47230", "#00b894"];
const GRID = "#eee6d8";
const AXIS = { fontSize: 12, fill: "#5f5874" };
const tipStyle = {
  contentStyle: { borderRadius: 14, border: "1px solid #eadfce", boxShadow: "0 8px 24px -8px rgb(27 21 48 / .18)", fontSize: 13 },
  labelStyle: { fontWeight: 700, color: "#1b1530" },
  itemStyle: { color: "#1b1530" },
};
const shortDay = (d: string) => new Date(d + "T00:00:00Z").toLocaleDateString("en-US", { month: "short", day: "numeric", timeZone: "UTC" });

type Point = { day: string } & Record<string, number | string>;

export function TrendArea({ data, dataKey, name, money = false }: { data: Point[]; dataKey: string; name: string; money?: boolean }) {
  return (
    <ResponsiveContainer width="100%" height={240}>
      <AreaChart data={data} margin={{ top: 8, right: 8, left: -12, bottom: 0 }}>
        <defs>
          <linearGradient id={`g-${dataKey}`} x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stopColor={SERIES[0]} stopOpacity={0.28} />
            <stop offset="100%" stopColor={SERIES[0]} stopOpacity={0} />
          </linearGradient>
        </defs>
        <CartesianGrid stroke={GRID} vertical={false} />
        <XAxis dataKey="day" tickFormatter={shortDay} tick={AXIS} tickLine={false} axisLine={false} minTickGap={24} />
        <YAxis tick={AXIS} tickLine={false} axisLine={false} allowDecimals={false} width={44} tickFormatter={(v) => (money ? `$${v}` : v)} />
        <Tooltip {...tipStyle} labelFormatter={(l) => shortDay(String(l))} formatter={(v) => [money ? `$${v}` : v, name]} cursor={{ stroke: "#1b1530", strokeOpacity: 0.2 }} />
        <Area type="monotone" dataKey={dataKey} name={name} stroke={SERIES[0]} strokeWidth={2} fill={`url(#g-${dataKey})`} activeDot={{ r: 5, strokeWidth: 2, stroke: "#fff" }} />
      </AreaChart>
    </ResponsiveContainer>
  );
}

export function TwoLines({ data, a, b }: { data: Point[]; a: [string, string]; b: [string, string] }) {
  return (
    <ResponsiveContainer width="100%" height={240}>
      <LineChart data={data} margin={{ top: 8, right: 8, left: -12, bottom: 0 }}>
        <CartesianGrid stroke={GRID} vertical={false} />
        <XAxis dataKey="day" tickFormatter={shortDay} tick={AXIS} tickLine={false} axisLine={false} minTickGap={24} />
        <YAxis tick={AXIS} tickLine={false} axisLine={false} allowDecimals={false} width={44} />
        <Tooltip {...tipStyle} labelFormatter={(l) => shortDay(String(l))} cursor={{ stroke: "#1b1530", strokeOpacity: 0.2 }} />
        <Legend iconType="circle" wrapperStyle={{ fontSize: 13, color: "#1b1530" }} />
        <Line type="monotone" dataKey={a[0]} name={a[1]} stroke={SERIES[0]} strokeWidth={2} dot={false} activeDot={{ r: 5, stroke: "#fff", strokeWidth: 2 }} />
        <Line type="monotone" dataKey={b[0]} name={b[1]} stroke={SERIES[1]} strokeWidth={2} dot={false} activeDot={{ r: 5, stroke: "#fff", strokeWidth: 2 }} />
      </LineChart>
    </ResponsiveContainer>
  );
}

/** Horizontal magnitude bars, one hue, values labelled at the bar end. */
export function HBars({ data, height }: { data: { label: string; value: number }[]; height?: number }) {
  return (
    <ResponsiveContainer width="100%" height={height ?? Math.max(120, data.length * 38)}>
      <BarChart data={data} layout="vertical" margin={{ top: 0, right: 36, left: 0, bottom: 0 }} barCategoryGap={8}>
        <XAxis type="number" hide allowDecimals={false} />
        <YAxis type="category" dataKey="label" tick={AXIS} tickLine={false} axisLine={false} width={96} />
        <Tooltip {...tipStyle} cursor={{ fill: "#1b1530", fillOpacity: 0.04 }} formatter={(v) => [v, "Count"]} />
        <Bar dataKey="value" fill={SERIES[0]} radius={[0, 4, 4, 0]} maxBarSize={22}>
          <LabelList dataKey="value" position="right" style={{ fontSize: 12, fontWeight: 700, fill: "#1b1530" }} />
        </Bar>
      </BarChart>
    </ResponsiveContainer>
  );
}
