import {
  ACCESSORIES,
  BODY_COLORS,
  EYE_COLORS,
  EYE_STYLES,
  FABRIC_COLORS,
  HAIR,
  HAIR_COLORS,
  HEADWEAR,
  OUTFITS,
  hexOf,
  labelOf,
  type NannosConfig,
} from "@/lib/nannos-config";

/** Table of every chosen part with colour dots — used by admins and customers. */
export function ConfigTable({ config: c }: { config: NannosConfig }) {
  const rows: [string, string, string?][] = [
    ["Shell", labelOf(BODY_COLORS, c.body), hexOf(BODY_COLORS, c.body)],
    ["Outfit", labelOf(OUTFITS, c.outfit), c.outfit !== "none" ? hexOf(FABRIC_COLORS, c.outfitColor) : undefined],
    ["Outfit colour", c.outfit !== "none" ? labelOf(FABRIC_COLORS, c.outfitColor) : "—"],
    ["Hair", labelOf(HAIR, c.hair), c.hair !== "none" ? hexOf(HAIR_COLORS, c.hairColor) : undefined],
    ["Hair colour", c.hair !== "none" ? labelOf(HAIR_COLORS, c.hairColor) : "—"],
    ["Headwear", labelOf(HEADWEAR, c.headwear), c.headwear !== "none" ? hexOf(FABRIC_COLORS, c.headwearColor) : undefined],
    ["Eyes", `${labelOf(EYE_STYLES, c.eyes)} · ${labelOf(EYE_COLORS, c.eyeColor)}`, hexOf(EYE_COLORS, c.eyeColor)],
    ["Accessory", labelOf(ACCESSORIES, c.accessory), c.accessory !== "none" ? hexOf(FABRIC_COLORS, c.accessoryColor) : undefined],
  ];
  return (
    <dl className="divide-y divide-line text-sm">
      {rows.map(([k, v, hex]) => (
        <div key={k} className="flex items-center justify-between gap-4 py-2.5">
          <dt className="text-muted">{k}</dt>
          <dd className="flex items-center gap-2 font-semibold">
            {hex && <span className="h-4 w-4 rounded-full ring-1 ring-ink/15" style={{ background: hex }} aria-hidden />}
            {v}
          </dd>
        </div>
      ))}
    </dl>
  );
}

export function ConfigDots({ config: c }: { config: NannosConfig }) {
  const dots = [hexOf(BODY_COLORS, c.body), c.outfit !== "none" ? hexOf(FABRIC_COLORS, c.outfitColor) : null, hexOf(EYE_COLORS, c.eyeColor)].filter(Boolean) as string[];
  return (
    <span className="inline-flex -space-x-1.5" aria-hidden>
      {dots.map((d, i) => (
        <span key={i} className="h-5 w-5 rounded-full ring-2 ring-paper" style={{ background: d }} />
      ))}
    </span>
  );
}
