"use client";

import { forwardRef, useEffect, useImperativeHandle, useRef, useState } from "react";
import type { NannosConfig } from "@/lib/nannos-config";
import type { Expression } from "@/lib/nannos-face";
import type { NannosViewer, ViewerOptions } from "@/lib/nannos-3d";

export type StageHandle = {
  setExpression: (e: Expression, holdMs?: number) => void;
  snapshot: () => string | null;
};

/** 3D Nannos. three.js is loaded lazily on the client only. */
export const NannosStage = forwardRef<
  StageHandle,
  { config: NannosConfig; expression?: Expression; className?: string; label?: string } & ViewerOptions
>(function NannosStage({ config, expression, className = "", label = "3D model of a Nannos desk robot", ...opts }, ref) {
  const el = useRef<HTMLDivElement>(null);
  const viewer = useRef<NannosViewer | null>(null);
  const [ready, setReady] = useState(false);
  const optsRef = useRef(opts);
  const configRef = useRef(config);
  configRef.current = config;

  useImperativeHandle(ref, () => ({
    setExpression: (e, hold) => viewer.current?.setExpression(e, hold),
    snapshot: () => viewer.current?.snapshot() ?? null,
  }));

  useEffect(() => {
    let alive = true;
    import("@/lib/nannos-3d").then(({ NannosViewer }) => {
      if (!alive || !el.current) return;
      viewer.current = new NannosViewer(el.current, configRef.current, optsRef.current);
      setReady(true);
    });
    return () => {
      alive = false;
      viewer.current?.dispose();
      viewer.current = null;
    };
  }, []);

  useEffect(() => {
    viewer.current?.setConfig(config);
  }, [config, ready]);

  useEffect(() => {
    if (expression) viewer.current?.setExpression(expression);
  }, [expression, ready]);

  return (
    <div ref={el} role="img" aria-label={label} className={`relative ${className}`}>
      {!ready && (
        <div className="absolute inset-0 grid place-items-center">
          <div className="h-24 w-24 animate-pulse rounded-full bg-ink/5" />
        </div>
      )}
    </div>
  );
});
