"use client";

import { useEffect, useState } from "react";
import { ArrowRight } from "lucide-react";
import { NannosStage } from "@/components/nannos-stage";
import { LinkButton } from "@/components/ui/button";
import { Reveal } from "@/components/ui/reveal";
import { Container, SectionHeading } from "@/components/ui/section";
import { BODY_COLORS, DEFAULT_CONFIG, type NannosConfig } from "@/lib/nannos-config";

const PRESETS: NannosConfig[] = [
  { ...DEFAULT_CONFIG },
  { ...DEFAULT_CONFIG, body: "mint", outfit: "overalls", outfitColor: "denim", hair: "none", headwear: "sprout", eyes: "pill", eyeColor: "lime" },
  { ...DEFAULT_CONFIG, body: "lilac", outfit: "scarf", outfitColor: "mustard", hair: "bun", hairColor: "cherry", headwear: "none", eyes: "heart", eyeColor: "pink" },
  { ...DEFAULT_CONFIG, body: "charcoal", outfit: "tshirt", outfitColor: "snow", hair: "spiky", hairColor: "aqua", headwear: "headphones", headwearColor: "tomato", eyes: "pixel", eyeColor: "amber" },
  { ...DEFAULT_CONFIG, body: "butter", outfit: "none", hair: "none", headwear: "catears", headwearColor: "ink", eyes: "star", eyeColor: "violet", accessory: "backpack", accessoryColor: "forest" },
];

export function StudioTeaser() {
  const [i, setI] = useState(0);
  useEffect(() => {
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    const t = setInterval(() => setI((x) => (x + 1) % PRESETS.length), 2600);
    return () => clearInterval(t);
  }, []);
  return (
    <section className="bg-ink py-24 text-cream sm:py-32">
      <Container className="grid items-center gap-12 lg:grid-cols-2">
        <Reveal className="order-2 lg:order-1">
          <div className="relative rounded-5xl bg-gradient-to-b from-ink-2 to-ink p-4 ring-1 ring-cream/10">
            <NannosStage config={PRESETS[i]} controls autoRotate zoom={false} className="aspect-square w-full" />
            <div className="absolute bottom-6 left-1/2 flex -translate-x-1/2 gap-2" aria-hidden>
              {PRESETS.map((_, k) => (
                <span key={k} className={`h-2 rounded-full transition-all ${k === i ? "w-6 bg-coral" : "w-2 bg-cream/30"}`} />
              ))}
            </div>
          </div>
        </Reveal>
        <div className="order-1 lg:order-2">
          <SectionHeading
            eyebrow="3D Studio"
            tone="butter"
            title={<span className="text-cream">Dress it up. Make it unmistakably yours.</span>}
            sub={
              <span className="text-cream/70">
                Eight shell colours, hoodies, tees, scarves, hats, hairstyles, glasses, capes and six eye styles. Spin it around
                in 3D, save your favourites and send us an order request.
              </span>
            }
          />
          <Reveal delay={0.1} className="mt-8 flex flex-wrap gap-2">
            {BODY_COLORS.map((c) => (
              <span key={c.id} title={c.label} className="h-9 w-9 rounded-full ring-2 ring-cream/20" style={{ background: c.hex }} />
            ))}
          </Reveal>
          <Reveal delay={0.15}>
            <LinkButton href="/customize" variant="coral" size="lg" className="mt-10">
              Open the studio <ArrowRight className="h-4 w-4" aria-hidden />
            </LinkButton>
          </Reveal>
        </div>
      </Container>
    </section>
  );
}
