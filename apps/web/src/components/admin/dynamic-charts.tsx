"use client";

import dynamic from "next/dynamic";

// recharts stays out of the server bundle (keeps the Cloudflare Worker small).
const loading = () => <div className="h-[240px] animate-pulse rounded-2xl bg-sand/50" />;
export const TrendArea = dynamic(() => import("./charts").then((m) => m.TrendArea), { ssr: false, loading });
export const TwoLines = dynamic(() => import("./charts").then((m) => m.TwoLines), { ssr: false, loading });
export const HBars = dynamic(() => import("./charts").then((m) => m.HBars), { ssr: false, loading });
