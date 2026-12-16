"use client";

import { useEffect, useMemo, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import { Check, Dices, Download, Link2, RotateCcw, Save, ShoppingBag } from "lucide-react";
import { NannosStage, type StageHandle } from "@/components/nannos-stage";
import { Button } from "@/components/ui/button";
import { money } from "@/components/ui/misc";
import {
  ACCESSORIES,
  BODY_COLORS,
  DEFAULT_CONFIG,
  EYE_COLORS,
  EYE_STYLES,
  FABRIC_COLORS,
  HAIR,
  HAIR_COLORS,
  HEADWEAR,
  OUTFITS,
  decodeConfig,
  describeConfig,
  encodeConfig,
  priceOf,
  type NannosConfig,
  type Option,
  type Swatch,
} from "@/lib/nannos-config";
import { EXPRESSIONS, type Expression } from "@/lib/nannos-face";
import { api, useMe } from "@/lib/client/api";

const TABS = ["Body", "Outfit", "Hair", "Headwear", "Eyes", "Extras"] as const;
type Tab = (typeof TABS)[number];

function Swatches({ list, value, onChange, label }: { list: Swatch[]; value: string; onChange: (id: string) => void; label: string }) {
  return (
    <fieldset>
      <legend className="mb-3 text-sm font-bold">
        {label}: <span className="font-medium text-muted">{list.find((s) => s.id === value)?.label}</span>
      </legend>
      <div className="flex flex-wrap gap-2.5">
        {list.map((s) => (
          <button
            key={s.id}
            type="button"
            onClick={() => onChange(s.id)}
            aria-label={s.label}
            aria-pressed={value === s.id}
            className={`grid h-11 w-11 cursor-pointer place-items-center rounded-full ring-offset-2 ring-offset-paper transition-transform hover:scale-110 ${
              value === s.id ? "ring-2 ring-ink" : "ring-1 ring-ink/15"
            }`}
            style={{ background: s.hex }}
          >
            {value === s.id && <Check className="h-4 w-4 mix-blend-difference text-white" aria-hidden />}
          </button>
        ))}
      </div>
    </fieldset>
  );
}

function Options({ list, value, onChange, label }: { list: Option[]; value: string; onChange: (id: string) => void; label: string }) {
  return (
    <fieldset>
      <legend className="mb-3 text-sm font-bold">{label}</legend>
      <div className="grid grid-cols-2 gap-2 sm:grid-cols-3">
        {list.map((o) => (
          <button
            key={o.id}
            type="button"
            onClick={() => onChange(o.id)}
            aria-pressed={value === o.id}
            className={`flex min-h-12 cursor-pointer items-center justify-between rounded-2xl px-3.5 py-2 text-left text-sm font-semibold transition-colors ${
              value === o.id ? "bg-ink text-cream" : "bg-sand/60 hover:bg-sand"
            }`}
          >
            <span>{o.label}</span>
            {o.price > 0 && <span className={value === o.id ? "text-cream/60" : "text-muted"}>+${o.price}</span>}
          </button>
        ))}
      </div>
    </fieldset>
  );
}

const rand = <T,>(a: T[]) => a[Math.floor(Math.random() * a.length)];

export function Studio() {
  const router = useRouter();
  const me = useMe();
  const stage = useRef<StageHandle>(null);
  const [cfg, setCfg] = useState<NannosConfig>(DEFAULT_CONFIG);
  const [tab, setTab] = useState<Tab>("Body");
  const [toast, setToast] = useState<string | null>(null);
  const [mood, setMood] = useState<Expression>("idle");

  // Load from the URL once (?body=mint&outfit=...), then keep the URL in sync for sharing.
  useEffect(() => {
    if (window.location.search) setCfg(decodeConfig(window.location.search.slice(1)));
  }, []);
  useEffect(() => {
    window.history.replaceState(null, "", `?${encodeConfig(cfg)}`);
  }, [cfg]);
  useEffect(() => {
    if (!toast) return;
    const t = setTimeout(() => setToast(null), 2400);
    return () => clearTimeout(t);
  }, [toast]);

  const set = (k: keyof NannosConfig) => (v: string) => setCfg((c) => ({ ...c, [k]: v }));
  const price = useMemo(() => priceOf(cfg), [cfg]);

  const randomize = () =>
    setCfg({
      body: rand(BODY_COLORS).id,
      outfit: rand(OUTFITS).id,
      outfitColor: rand(FABRIC_COLORS).id,
      headwear: rand(HEADWEAR).id,
      headwearColor: rand(FABRIC_COLORS).id,
      hair: rand(HAIR).id,
      hairColor: rand(HAIR_COLORS).id,
      eyes: rand(EYE_STYLES).id,
      eyeColor: rand(EYE_COLORS).id,
      accessory: rand(ACCESSORIES).id,
      accessoryColor: rand(FABRIC_COLORS).id,
    });

  const save = async () => {
    if (!me) return router.push(`/signin?next=${encodeURIComponent("/customize?" + encodeConfig(cfg))}`);
    const name = window.prompt("Name this design", "My Nannos");
    if (!name) return;
    try {
      await api("/api/designs", { method: "POST", json: { name, config: cfg } });
      setToast("Saved to your designs");
    } catch (e) {
      setToast((e as Error).message);
    }
  };

  const share = async () => {
    await navigator.clipboard.writeText(window.location.href).catch(() => {});
    setToast("Link copied");
  };

  const download = () => {
    const url = stage.current?.snapshot();
    if (!url) return;
    const a = document.createElement("a");
    a.href = url;
    a.download = "my-nannos.png";
    a.click();
  };

  return (
    <div className="grid gap-6 lg:grid-cols-[1.2fr_1fr]">
      <div className="relative lg:sticky lg:top-24 lg:self-start">
        <div className="relative overflow-hidden rounded-5xl bg-gradient-to-b from-[#fff1dc] to-[#f3e8ff] ring-1 ring-line">
          <div className="grain absolute inset-0 opacity-50" aria-hidden />
          <NannosStage ref={stage} config={cfg} expression={mood} controls className="relative aspect-square w-full" />
          <p className="pointer-events-none absolute left-5 top-5 rounded-full bg-paper/80 px-3 py-1 text-xs font-semibold backdrop-blur">
            Drag to spin · scroll to zoom · tap to poke
          </p>
        </div>
        <div className="mt-4 flex flex-wrap gap-2" role="group" aria-label="Try a mood">
          {EXPRESSIONS.map((e) => (
            <button
              key={e}
              type="button"
              onClick={() => setMood(e)}
              aria-pressed={mood === e}
              className={`cursor-pointer rounded-full px-3 py-1.5 text-xs font-semibold capitalize transition-colors ${
                mood === e ? "bg-coral text-ink" : "bg-paper ring-1 ring-line hover:ring-ink/30"
              }`}
            >
              {e === "lookDown" ? "watching" : e}
            </button>
          ))}
        </div>
      </div>

      <div className="rounded-5xl bg-paper p-5 shadow-soft ring-1 ring-line sm:p-7">
        <div role="tablist" aria-label="Customize parts" className="flex gap-1 overflow-x-auto rounded-full bg-sand/60 p-1">
          {TABS.map((t) => (
            <button
              key={t}
              role="tab"
              aria-selected={tab === t}
              onClick={() => setTab(t)}
              className={`h-10 shrink-0 cursor-pointer rounded-full px-4 text-sm font-semibold transition-colors ${
                tab === t ? "bg-ink text-cream" : "text-muted hover:text-ink"
              }`}
            >
              {t}
            </button>
          ))}
        </div>

        <div role="tabpanel" className="mt-7 grid gap-8">
          {tab === "Body" && <Swatches label="Shell colour" list={BODY_COLORS} value={cfg.body} onChange={set("body")} />}
          {tab === "Outfit" && (
            <>
              <Options label="Outfit" list={OUTFITS} value={cfg.outfit} onChange={set("outfit")} />
              {cfg.outfit !== "none" && <Swatches label="Fabric" list={FABRIC_COLORS} value={cfg.outfitColor} onChange={set("outfitColor")} />}
            </>
          )}
          {tab === "Hair" && (
            <>
              <Options label="Hairstyle" list={HAIR} value={cfg.hair} onChange={set("hair")} />
              {cfg.hair !== "none" && <Swatches label="Hair colour" list={HAIR_COLORS} value={cfg.hairColor} onChange={set("hairColor")} />}
            </>
          )}
          {tab === "Headwear" && (
            <>
              <Options label="Headwear" list={HEADWEAR} value={cfg.headwear} onChange={set("headwear")} />
              {!["none", "antenna", "sprout"].includes(cfg.headwear) && (
                <Swatches label="Colour" list={FABRIC_COLORS} value={cfg.headwearColor} onChange={set("headwearColor")} />
              )}
            </>
          )}
          {tab === "Eyes" && (
            <>
              <Options label="Eye style" list={EYE_STYLES} value={cfg.eyes} onChange={set("eyes")} />
              <Swatches label="Glow colour" list={EYE_COLORS} value={cfg.eyeColor} onChange={set("eyeColor")} />
            </>
          )}
          {tab === "Extras" && (
            <>
              <Options label="Accessory" list={ACCESSORIES} value={cfg.accessory} onChange={set("accessory")} />
              {["backpack", "bowtie", "cape"].includes(cfg.accessory) && (
                <Swatches label="Colour" list={FABRIC_COLORS} value={cfg.accessoryColor} onChange={set("accessoryColor")} />
              )}
            </>
          )}
        </div>

        <div className="mt-8 flex flex-wrap gap-2 border-t border-line pt-6">
          <Button variant="secondary" size="sm" onClick={randomize}>
            <Dices className="h-4 w-4" aria-hidden /> Surprise me
          </Button>
          <Button variant="secondary" size="sm" onClick={() => setCfg(DEFAULT_CONFIG)}>
            <RotateCcw className="h-4 w-4" aria-hidden /> Reset
          </Button>
          <Button variant="secondary" size="sm" onClick={share}>
            <Link2 className="h-4 w-4" aria-hidden /> Share
          </Button>
          <Button variant="secondary" size="sm" onClick={download}>
            <Download className="h-4 w-4" aria-hidden /> Image
          </Button>
          <Button variant="secondary" size="sm" onClick={save}>
            <Save className="h-4 w-4" aria-hidden /> Save
          </Button>
        </div>

        <div className="mt-6 rounded-3xl bg-ink p-5 text-cream">
          <p className="text-sm text-cream/60">{describeConfig(cfg)}</p>
          <div className="mt-3 flex items-center justify-between gap-4">
            <p>
              <span className="font-display text-4xl font-extrabold">{money(price)}</span>
              <span className="ml-2 text-sm text-cream/60">estimated</span>
            </p>
            <Button variant="coral" size="lg" onClick={() => router.push(`/order?${encodeConfig(cfg)}`)}>
              <ShoppingBag className="h-4 w-4" aria-hidden /> Request order
            </Button>
          </div>
        </div>
      </div>

      {toast && (
        <div role="status" className="fixed bottom-6 left-1/2 z-50 -translate-x-1/2 rounded-full bg-ink px-5 py-3 text-sm font-semibold text-cream shadow-lift">
          {toast}
        </div>
      )}
    </div>
  );
}
