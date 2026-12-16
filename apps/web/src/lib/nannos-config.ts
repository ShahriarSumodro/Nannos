// Single source of truth for how a Nannos can be customized.
// The Flutter app mirrors this catalog in apps/mobile/lib/models/nannos_config.dart.

export type Option = { id: string; label: string; price: number };
export type Swatch = { id: string; label: string; hex: string };

export const BODY_COLORS: Swatch[] = [
  { id: "cream", label: "Cream", hex: "#F4EBDD" },
  { id: "coral", label: "Coral", hex: "#FF7A59" },
  { id: "mint", label: "Mint", hex: "#7FDDB5" },
  { id: "sky", label: "Sky", hex: "#8CC8FF" },
  { id: "lilac", label: "Lilac", hex: "#C3B1FF" },
  { id: "butter", label: "Butter", hex: "#FFD86B" },
  { id: "blush", label: "Blush", hex: "#F7B2C8" },
  { id: "charcoal", label: "Charcoal", hex: "#3A3644" },
];

export const FABRIC_COLORS: Swatch[] = [
  { id: "ink", label: "Ink", hex: "#26213A" },
  { id: "tomato", label: "Tomato", hex: "#E94B3C" },
  { id: "forest", label: "Forest", hex: "#3F7D58" },
  { id: "denim", label: "Denim", hex: "#3F6FB5" },
  { id: "mustard", label: "Mustard", hex: "#E3A72F" },
  { id: "bubblegum", label: "Bubblegum", hex: "#F07BB0" },
  { id: "snow", label: "Snow", hex: "#F7F7F2" },
  { id: "grape", label: "Grape", hex: "#7A5BD1" },
];

export const OUTFITS: Option[] = [
  { id: "none", label: "No outfit", price: 0 },
  { id: "tshirt", label: "T-shirt", price: 6 },
  { id: "hoodie", label: "Hoodie", price: 10 },
  { id: "scarf", label: "Scarf", price: 5 },
  { id: "overalls", label: "Overalls", price: 9 },
];

export const HEADWEAR: Option[] = [
  { id: "none", label: "Nothing", price: 0 },
  { id: "headband", label: "Headband", price: 4 },
  { id: "beanie", label: "Beanie", price: 6 },
  { id: "cap", label: "Cap", price: 6 },
  { id: "headphones", label: "Headphones", price: 8 },
  { id: "antenna", label: "Antenna", price: 3 },
  { id: "catears", label: "Cat ears", price: 4 },
  { id: "sprout", label: "Sprout", price: 4 },
];

export const HAIR: Option[] = [
  { id: "none", label: "Bald & proud", price: 0 },
  { id: "tuft", label: "Tuft", price: 3 },
  { id: "swoop", label: "Swoop", price: 4 },
  { id: "spiky", label: "Spiky", price: 4 },
  { id: "bun", label: "Bun", price: 4 },
];

export const HAIR_COLORS: Swatch[] = [
  { id: "cocoa", label: "Cocoa", hex: "#5B3A29" },
  { id: "jet", label: "Jet", hex: "#1E1B26" },
  { id: "honey", label: "Honey", hex: "#E0A84E" },
  { id: "cherry", label: "Cherry", hex: "#D9415B" },
  { id: "aqua", label: "Aqua", hex: "#3CC9C4" },
  { id: "lavender", label: "Lavender", hex: "#A98BF0" },
];

export const EYE_STYLES: Option[] = [
  { id: "round", label: "Round", price: 0 },
  { id: "pill", label: "Pill", price: 0 },
  { id: "pixel", label: "Pixel", price: 0 },
  { id: "sleepy", label: "Sleepy", price: 0 },
  { id: "star", label: "Star", price: 2 },
  { id: "heart", label: "Heart", price: 2 },
];

export const EYE_COLORS: Swatch[] = [
  { id: "cyan", label: "Cyan", hex: "#5CF2FF" },
  { id: "amber", label: "Amber", hex: "#FFB347" },
  { id: "lime", label: "Lime", hex: "#B8FF5C" },
  { id: "pink", label: "Pink", hex: "#FF8FD1" },
  { id: "white", label: "White", hex: "#F5F7FF" },
  { id: "violet", label: "Violet", hex: "#B79CFF" },
];

export const ACCESSORIES: Option[] = [
  { id: "none", label: "None", price: 0 },
  { id: "backpack", label: "Backpack", price: 7 },
  { id: "bowtie", label: "Bow tie", price: 3 },
  { id: "glasses", label: "Glasses", price: 4 },
  { id: "cape", label: "Cape", price: 6 },
];

export const BASE_PRICE = 79;

export type NannosConfig = {
  body: string;
  outfit: string;
  outfitColor: string;
  headwear: string;
  headwearColor: string;
  hair: string;
  hairColor: string;
  eyes: string;
  eyeColor: string;
  accessory: string;
  accessoryColor: string;
};

export const DEFAULT_CONFIG: NannosConfig = {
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

const pick = <T extends { id: string }>(list: T[], id: unknown, fallback: string) =>
  list.find((x) => x.id === id)?.id ?? fallback;

/** Coerce untrusted input into a valid config (unknown values fall back to defaults). */
export function sanitizeConfig(input: unknown): NannosConfig {
  const c = (input && typeof input === "object" ? input : {}) as Record<string, unknown>;
  const d = DEFAULT_CONFIG;
  return {
    body: pick(BODY_COLORS, c.body, d.body),
    outfit: pick(OUTFITS, c.outfit, d.outfit),
    outfitColor: pick(FABRIC_COLORS, c.outfitColor, d.outfitColor),
    headwear: pick(HEADWEAR, c.headwear, d.headwear),
    headwearColor: pick(FABRIC_COLORS, c.headwearColor, d.headwearColor),
    hair: pick(HAIR, c.hair, d.hair),
    hairColor: pick(HAIR_COLORS, c.hairColor, d.hairColor),
    eyes: pick(EYE_STYLES, c.eyes, d.eyes),
    eyeColor: pick(EYE_COLORS, c.eyeColor, d.eyeColor),
    accessory: pick(ACCESSORIES, c.accessory, d.accessory),
    accessoryColor: pick(FABRIC_COLORS, c.accessoryColor, d.accessoryColor),
  };
}

export function priceOf(cfg: NannosConfig): number {
  const p = (list: Option[], id: string) => list.find((o) => o.id === id)?.price ?? 0;
  return (
    BASE_PRICE +
    p(OUTFITS, cfg.outfit) +
    p(HEADWEAR, cfg.headwear) +
    p(HAIR, cfg.hair) +
    p(EYE_STYLES, cfg.eyes) +
    p(ACCESSORIES, cfg.accessory)
  );
}

export const hexOf = (list: Swatch[], id: string) => list.find((s) => s.id === id)?.hex ?? "#cccccc";
export const labelOf = (list: { id: string; label: string }[], id: string) =>
  list.find((s) => s.id === id)?.label ?? id;

/** Short human summary, e.g. "Coral · Hoodie (Ink) · Cap · Star eyes". */
export function describeConfig(c: NannosConfig): string {
  const parts = [labelOf(BODY_COLORS, c.body)];
  if (c.outfit !== "none") parts.push(`${labelOf(OUTFITS, c.outfit)} (${labelOf(FABRIC_COLORS, c.outfitColor)})`);
  if (c.headwear !== "none") parts.push(labelOf(HEADWEAR, c.headwear));
  if (c.hair !== "none") parts.push(`${labelOf(HAIR, c.hair)} hair`);
  parts.push(`${labelOf(EYE_STYLES, c.eyes)} ${labelOf(EYE_COLORS, c.eyeColor).toLowerCase()} eyes`);
  if (c.accessory !== "none") parts.push(labelOf(ACCESSORIES, c.accessory));
  return parts.join(" · ");
}

export function encodeConfig(c: NannosConfig): string {
  return new URLSearchParams(c as unknown as Record<string, string>).toString();
}
export function decodeConfig(qs: string | URLSearchParams): NannosConfig {
  const p = typeof qs === "string" ? new URLSearchParams(qs) : qs;
  return sanitizeConfig(Object.fromEntries(p.entries()));
}

export const ORDER_STATUSES = [
  "requested",
  "confirmed",
  "printing",
  "assembling",
  "shipped",
  "delivered",
  "cancelled",
] as const;
export type OrderStatus = (typeof ORDER_STATUSES)[number];
