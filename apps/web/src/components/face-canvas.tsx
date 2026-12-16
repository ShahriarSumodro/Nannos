"use client";

import { useEffect, useRef } from "react";
import { drawFace, type Expression } from "@/lib/nannos-face";

/** Flat 2D Nannos face (the round AMOLED screen), with blinking. */
export function FaceCanvas({
  expression = "idle",
  style = "round",
  color = "#5CF2FF",
  size = 160,
  className = "",
}: {
  expression?: Expression;
  style?: string;
  color?: string;
  size?: number;
  className?: string;
}) {
  const ref = useRef<HTMLCanvasElement>(null);
  useEffect(() => {
    const c = ref.current;
    if (!c) return;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    c.width = c.height = size * dpr;
    const ctx = c.getContext("2d")!;
    ctx.scale(dpr, dpr);
    let blink = 0;
    let raf = 0;
    let next = performance.now() + 1500 + Math.random() * 2000;
    const draw = () => drawFace(ctx, size, { style, color, expression, lookX: 0, lookY: 0, blink });
    draw();
    const reduce = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    if (reduce) return;
    const tick = (t: number) => {
      raf = requestAnimationFrame(tick);
      if (t > next) {
        const p = (t - next) / 160;
        blink = p < 0.5 ? p * 2 : Math.max(0, 2 - p * 2);
        draw();
        if (p >= 1) {
          blink = 0;
          next = t + 2000 + Math.random() * 3000;
          draw();
        }
      }
    };
    raf = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(raf);
  }, [expression, style, color, size]);
  return <canvas ref={ref} style={{ width: size, height: size }} className={`rounded-full ${className}`} aria-hidden />;
}
