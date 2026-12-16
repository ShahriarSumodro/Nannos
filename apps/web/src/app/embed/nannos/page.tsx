"use client";

import { useEffect, useRef, useState } from "react";
import { NannosStage, type StageHandle } from "@/components/nannos-stage";
import { DEFAULT_CONFIG, decodeConfig, sanitizeConfig, type NannosConfig } from "@/lib/nannos-config";
import { EXPRESSIONS, type Expression } from "@/lib/nannos-face";

declare global {
  interface Window {
    nannos?: { setExpression: (e: string, holdMs?: number) => void; setConfig: (c: unknown) => void };
  }
}

/**
 * Bare 3D Nannos for the mobile app's WebView.
 * The app calls window.nannos.setExpression("thinking") / window.nannos.setConfig({...}).
 */
export default function EmbedNannos() {
  const stage = useRef<StageHandle>(null);
  const [cfg, setCfg] = useState<NannosConfig>(DEFAULT_CONFIG);
  const [bg, setBg] = useState("transparent");

  useEffect(() => {
    const p = new URLSearchParams(window.location.search);
    setCfg(decodeConfig(p));
    if (p.get("bg")) setBg("#" + p.get("bg")!.replace(/[^0-9a-fA-F]/g, "").slice(0, 6));
    window.nannos = {
      setExpression: (e, hold) => EXPRESSIONS.includes(e as Expression) && stage.current?.setExpression(e as Expression, hold),
      setConfig: (c) => setCfg(sanitizeConfig(c)),
    };
    document.documentElement.style.background = "transparent";
    document.body.style.background = "transparent";
    // The app's web preview embeds this page in an iframe and talks via postMessage.
    const onMsg = (e: MessageEvent) => {
      let d: unknown = e.data;
      if (typeof d === "string") {
        try {
          d = JSON.parse(d);
        } catch {
          return;
        }
      }
      const m = d as { type?: string; expression?: string; config?: unknown };
      if (m?.type !== "nannos") return;
      if (m.expression) window.nannos?.setExpression(m.expression);
      if (m.config) window.nannos?.setConfig(m.config);
    };
    window.addEventListener("message", onMsg);
    return () => window.removeEventListener("message", onMsg);
  }, []);

  return (
    <div className="fixed inset-0" style={{ background: bg }}>
      <NannosStage ref={stage} config={cfg} controls zoom={false} className="h-full w-full" />
    </div>
  );
}
