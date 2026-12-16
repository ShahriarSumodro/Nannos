"use client";

import { usePathname } from "next/navigation";
import { useEffect } from "react";

/**
 * First-party page-view beacon feeding the admin dashboard.
 * Each page is its own route, so third-party pixels (GA4, Meta) can be added here later.
 */
export function PageTracker() {
  const path = usePathname();
  useEffect(() => {
    if (!path || path.startsWith("/admin") || path.startsWith("/embed")) return;
    const body = JSON.stringify({ path });
    if (navigator.sendBeacon) navigator.sendBeacon("/api/track", new Blob([body], { type: "application/json" }));
    else fetch("/api/track", { method: "POST", body, headers: { "content-type": "application/json" }, keepalive: true });
  }, [path]);
  return null;
}
