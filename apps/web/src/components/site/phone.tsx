import type { ReactNode } from "react";

/** Simple phone frame for app previews. */
export function Phone({ children, className = "" }: { children: ReactNode; className?: string }) {
  return (
    <div className={`relative mx-auto w-[270px] rounded-[2.6rem] bg-ink p-2.5 shadow-lift ${className}`}>
      <div className="absolute left-1/2 top-4 z-10 h-5 w-20 -translate-x-1/2 rounded-full bg-ink" aria-hidden />
      <div className="relative aspect-[9/19.5] overflow-hidden rounded-[2.1rem] bg-cream">{children}</div>
    </div>
  );
}

const START = [
  "rnbqkbnr",
  "pppppppp",
  "........",
  "........",
  "....P...",
  "........",
  "PPPP.PPP",
  "RNBQKBNR",
];
const GLYPH: Record<string, string> = { k: "♚", q: "♛", r: "♜", b: "♝", n: "♞", p: "♟" };

/** Decorative mini chess board (SVG text glyphs, rendered as plain text, not emoji). */
export function MiniBoard({ rows = START, highlight = ["e2", "e4"] }: { rows?: string[]; highlight?: string[] }) {
  const sq = (f: number, r: number) => "abcdefgh"[f] + (8 - r);
  return (
    <svg viewBox="0 0 8 8" className="w-full rounded-xl" aria-label="Chess board">
      {rows.map((row, r) =>
        row.split("").map((ch, f) => {
          const dark = (r + f) % 2 === 1;
          const hl = highlight.includes(sq(f, r));
          return (
            <g key={`${r}${f}`}>
              <rect x={f} y={r} width="1" height="1" fill={hl ? "#ffd86b" : dark ? "#b79cff" : "#f3edff"} />
              {ch !== "." && (
                <text
                  x={f + 0.5}
                  y={r + 0.78}
                  textAnchor="middle"
                  fontSize="0.8"
                  fontFamily="'Segoe UI Symbol','Noto Sans Symbols 2','DejaVu Sans',sans-serif"
                  fill={ch === ch.toUpperCase() ? "#ffffff" : "#1b1530"}
                  stroke={ch === ch.toUpperCase() ? "#1b1530" : "none"}
                  strokeWidth="0.03"
                >
                  {GLYPH[ch.toLowerCase()]}
                </text>
              )}
            </g>
          );
        }),
      )}
    </svg>
  );
}
