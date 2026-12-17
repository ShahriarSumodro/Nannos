import { ArrowRight } from "lucide-react";
import { FaceCanvas } from "@/components/face-canvas";
import { LinkButton } from "@/components/ui/button";
import { Reveal } from "@/components/ui/reveal";
import { Container, SectionHeading } from "@/components/ui/section";
import { MiniBoard, Phone } from "../phone";

export function GamesTeaser() {
  return (
    <section className="overflow-hidden py-24 sm:py-32">
      <Container className="grid items-center gap-16 lg:grid-cols-2">
        <div>
          <SectionHeading
            eyebrow="Game night"
            tone="lilac"
            title={<>You play on the phone. Nannos plays <em className="not-italic text-coral">with feelings.</em></>}
            sub="The board lives in the app. Nannos sits beside it, looks down at your screen, thinks about its move and reacts to yours. No Nannos nearby? The app still plays."
          />
          <Reveal delay={0.1}>
            <ul className="mt-8 grid grid-cols-2 gap-3 text-[15px] font-semibold sm:max-w-md">
              {["Chess", "Checkers", "Reversi", "Connect Four", "Dots & Boxes", "Memory Match", "Rock Paper Scissors", "Nannos Says"].map((g) => (
                <li key={g} className="rounded-2xl bg-paper px-4 py-3 shadow-soft ring-1 ring-line">
                  {g}
                </li>
              ))}
            </ul>
            <LinkButton href="/games" variant="secondary" className="mt-8">
              Explore the games <ArrowRight className="h-4 w-4" aria-hidden />
            </LinkButton>
          </Reveal>
        </div>
        <Reveal delay={0.15} className="relative">
          <div className="absolute inset-0 -z-10 m-auto h-80 w-80 rounded-full bg-lilac/50 blur-3xl" aria-hidden />
          <div className="flex items-end justify-center gap-6">
            <div className="hidden flex-col items-center sm:flex">
              <div className="grid h-40 w-48 place-items-center rounded-[2.2rem] bg-[#F4EBDD] shadow-lift">
                <FaceCanvas expression="thinking" size={118} />
              </div>
              <div className="-mt-1 h-16 w-28 rounded-b-[1.6rem] rounded-t-lg bg-coral" />
              <p className="mt-3 rounded-full bg-paper px-3 py-1 text-sm font-semibold shadow-soft">Hmm… thinking</p>
            </div>
            <Phone>
              <div className="flex h-full flex-col p-4 pt-10">
                <p className="text-xs font-bold uppercase tracking-widest text-muted">Chess · vs Nannos</p>
                <p className="mt-1 font-display text-lg font-bold">Nannos is thinking…</p>
                <div className="mt-4 rounded-2xl bg-paper p-1.5 shadow-soft">
                  <MiniBoard />
                </div>
                <div className="mt-4 flex items-center gap-2 rounded-2xl bg-ink p-3 text-cream">
                  <span className="h-2 w-2 animate-pulse rounded-full bg-mint" />
                  <span className="text-xs font-semibold">Nannos connected · watching</span>
                </div>
              </div>
            </Phone>
          </div>
        </Reveal>
      </Container>
    </section>
  );
}
