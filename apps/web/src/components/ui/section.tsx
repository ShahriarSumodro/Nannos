import type { ReactNode } from "react";
import { Reveal } from "./reveal";

export function Container({ children, className = "" }: { children: ReactNode; className?: string }) {
  return <div className={`mx-auto w-full max-w-6xl px-5 sm:px-8 ${className}`}>{children}</div>;
}

export function Eyebrow({ children, tone = "coral" }: { children: ReactNode; tone?: "coral" | "mint" | "lilac" | "sky" | "butter" }) {
  const tones = {
    coral: "bg-coral/15 text-coral-deep",
    mint: "bg-mint/30 text-[#17704b]",
    lilac: "bg-lilac/35 text-[#4d3a9e]",
    sky: "bg-sky/35 text-[#1d5a96]",
    butter: "bg-butter/45 text-[#7a5a00]",
  };
  return (
    <span className={`inline-flex items-center gap-1.5 rounded-full px-3 py-1 text-xs font-bold uppercase tracking-[0.14em] ${tones[tone]}`}>
      {children}
    </span>
  );
}

export function SectionHeading({
  eyebrow,
  title,
  sub,
  center = false,
  tone,
}: {
  eyebrow?: ReactNode;
  title: ReactNode;
  sub?: ReactNode;
  center?: boolean;
  tone?: "coral" | "mint" | "lilac" | "sky" | "butter";
}) {
  return (
    <Reveal className={`max-w-2xl ${center ? "mx-auto text-center" : ""}`}>
      {eyebrow && <Eyebrow tone={tone}>{eyebrow}</Eyebrow>}
      <h2 className="mt-4 text-4xl font-bold leading-[1.05] sm:text-5xl text-balance">{title}</h2>
      {sub && <p className="mt-4 text-lg leading-relaxed text-muted text-pretty">{sub}</p>}
    </Reveal>
  );
}

export function PageHero({
  eyebrow,
  title,
  sub,
  tone,
  children,
}: {
  eyebrow: string;
  title: ReactNode;
  sub: ReactNode;
  tone?: "coral" | "mint" | "lilac" | "sky" | "butter";
  children?: ReactNode;
}) {
  return (
    <section className="relative overflow-hidden pt-36 pb-16 sm:pt-44 sm:pb-24">
      <div className="grain absolute inset-0 -z-10 opacity-60" aria-hidden />
      <Container>
        <Reveal className="max-w-3xl">
          <Eyebrow tone={tone}>{eyebrow}</Eyebrow>
          <h1 className="mt-5 text-5xl font-extrabold leading-[0.98] sm:text-7xl text-balance">{title}</h1>
          <p className="mt-6 max-w-2xl text-lg leading-relaxed text-muted sm:text-xl text-pretty">{sub}</p>
          {children && <div className="mt-8 flex flex-wrap gap-3">{children}</div>}
        </Reveal>
      </Container>
    </section>
  );
}
