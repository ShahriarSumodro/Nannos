"use client";

import { useEffect, useRef, useState } from "react";
import { NannosStage, type StageHandle } from "@/components/nannos-stage";
import { Container, Eyebrow } from "@/components/ui/section";
import type { Expression } from "@/lib/nannos-face";
import type { NannosConfig } from "@/lib/nannos-config";

const steps: { time: string; title: string; text: string; expr: Expression; bg: string; cfg: Partial<NannosConfig> }[] = [
  {
    time: "09:00",
    title: "Deep work, together",
    text: "Start a 25-minute focus session. Nannos puts on its serious face and stays quiet until your break.",
    expr: "lookDown",
    bg: "#FFF1D6",
    cfg: { headwear: "headphones", headwearColor: "ink" },
  },
  {
    time: "12:30",
    title: "Lunch-break checkers",
    text: "Open a game on your phone. Nannos leans in, thinks hard about its move and taunts you just a little.",
    expr: "thinking",
    bg: "#EAE3FF",
    cfg: { headwear: "cap", headwearColor: "denim" },
  },
  {
    time: "16:45",
    title: "You won. Barely.",
    text: "Checkmate! Nannos is a gracious loser. Mostly. Expect a sulk, then a demand for a rematch.",
    expr: "sad",
    bg: "#DDF6EA",
    cfg: { headwear: "none" },
  },
  {
    time: "23:10",
    title: "Lights out",
    text: "When the room goes quiet, Nannos dims its screen and dozes off. A tap wakes it right back up.",
    expr: "sleepy",
    bg: "#E2ECFF",
    cfg: { headwear: "beanie", headwearColor: "grape" },
  },
];

const BASE: NannosConfig = {
  body: "cream",
  outfit: "hoodie",
  outfitColor: "tomato",
  headwear: "none",
  headwearColor: "ink",
  hair: "tuft",
  hairColor: "cocoa",
  eyes: "round",
  eyeColor: "cyan",
  accessory: "none",
  accessoryColor: "mustard",
};

/** Pinned 3D Nannos whose mood follows the step in view. */
export function Story() {
  const [active, setActive] = useState(0);
  const refs = useRef<(HTMLDivElement | null)[]>([]);
  const stage = useRef<StageHandle>(null);

  useEffect(() => {
    const io = new IntersectionObserver(
      (entries) => {
        for (const e of entries) if (e.isIntersecting) setActive(Number((e.target as HTMLElement).dataset.i));
      },
      { rootMargin: "-45% 0px -45% 0px" },
    );
    refs.current.forEach((r) => r && io.observe(r));
    return () => io.disconnect();
  }, []);

  const s = steps[active];
  const cfg = { ...BASE, ...s.cfg };

  return (
    <section className="relative transition-colors duration-700" style={{ backgroundColor: s.bg }} aria-label="A day with Nannos">
      <Container className="grid gap-10 lg:grid-cols-2">
        <div className="sticky top-0 hidden h-screen items-center lg:flex">
          <div className="w-full">
            <Eyebrow tone="coral">A day with Nannos</Eyebrow>
            <p className="mt-4 font-display text-8xl font-extrabold tabular-nums text-ink/90">{s.time}</p>
            <NannosStage ref={stage} config={cfg} expression={s.expr} className="mt-2 aspect-square w-full max-w-[460px]" />
          </div>
        </div>
        <div className="py-[20vh]">
          {steps.map((st, i) => (
            <div
              key={st.time}
              ref={(el) => {
                refs.current[i] = el;
              }}
              data-i={i}
              className="flex min-h-[70vh] items-center"
            >
              <div className={`transition-all duration-500 ${active === i ? "opacity-100" : "lg:opacity-30"}`}>
                <p className="font-display text-5xl font-extrabold tabular-nums text-coral-deep lg:hidden">{st.time}</p>
                <p className="hidden text-sm font-bold uppercase tracking-[0.14em] text-muted lg:block">{st.time}</p>
                <h3 className="mt-3 text-4xl font-bold sm:text-5xl text-balance">{st.title}</h3>
                <p className="mt-4 max-w-md text-lg leading-relaxed text-muted">{st.text}</p>
              </div>
            </div>
          ))}
        </div>
      </Container>
    </section>
  );
}
