import type { Metadata } from "next";
import { Brain, Eye, PartyPopper, Swords } from "lucide-react";
import { FaceCanvas } from "@/components/face-canvas";
import { LinkButton } from "@/components/ui/button";
import { Reveal } from "@/components/ui/reveal";
import { Container, PageHero, SectionHeading } from "@/components/ui/section";
import { MiniBoard, Phone } from "@/components/site/phone";

export const metadata: Metadata = { title: "Games", description: "Nine games to play with Nannos: chess, checkers, Reversi, Connect Four, tic tac toe, Dots & Boxes, Memory Match, Rock Paper Scissors and Nannos Says. It watches, thinks and reacts to every move." };

const games = [
  { name: "Chess", level: "Rated 500 · 1000 · 1500 · 2000", text: "From 'just learned the moves' to a sharp 2000-rated opponent. Hints, takebacks, check and checkmate effects.", color: "bg-lilac/60" },
  { name: "Checkers", level: "Forced captures & kings", text: "Classic 8×8 draughts with animated multi-jumps. Nannos gets very smug about double jumps.", color: "bg-mint/60" },
  { name: "Reversi", level: "4 levels", text: "Trap and flip. Discs spin over in waves, and Nannos guards its corners.", color: "bg-mint/40" },
  { name: "Connect Four", level: "4 levels", text: "Drop discs, plan traps, watch Nannos panic when you line up three.", color: "bg-blush/70" },
  { name: "Tic tac toe", level: "Easy to unbeatable", text: "Quick rounds for coffee breaks. On unbeatable, a draw is a win.", color: "bg-butter" },
  { name: "Dots & Boxes", level: "4 levels", text: "Close a box, go again. On expert, Nannos counts chains and knows the double-cross.", color: "bg-sky/60" },
  { name: "Memory Match", level: "16 to 24 cards", text: "Take turns flipping cards. Nannos watches every flip, and on expert it never forgets.", color: "bg-coral/30" },
  { name: "Rock Paper Scissors", level: "Up to mind reader", text: "Nannos learns your habits and throws what beats them. Can you stay unpredictable?", color: "bg-butter/60" },
  { name: "Nannos Says", level: "Beat your best", text: "Nannos lights up a pattern of colours, sounds and faces. Copy it, one step longer each round.", color: "bg-lilac/40" },
];

const loop = [
  { icon: Eye, title: "It watches", text: "Nannos glances down at your phone while you think, just like a real opponent." },
  { icon: Brain, title: "It thinks", text: "When it's Nannos' turn, the thinking face comes on while the app picks a move." },
  { icon: Swords, title: "It reacts", text: "Lose a queen? It gasps. Blunder? It smirks. Every move gets a feeling." },
  { icon: PartyPopper, title: "It celebrates", text: "Win or lose, there's a little show at the end — and a rematch request." },
];

export default function GamesPage() {
  return (
    <>
      <PageHero
        eyebrow="Games"
        tone="lilac"
        title={<>Board games with a <span className="text-coral">very</span> emotional opponent.</>}
        sub="Every game runs in the free Nannos app. Pair your Nannos and it joins in — looking at your screen, thinking out loud, and reacting to every move. No Nannos nearby? You can still play in the app."
      >
        <LinkButton href="/app">Get the app</LinkButton>
      </PageHero>
      <Container className="grid gap-5 pb-24 sm:grid-cols-2 lg:grid-cols-3">
        {games.map((g, i) => (
          <Reveal key={g.name} delay={(i % 3) * 0.08}>
            <article className={`h-full rounded-4xl p-8 ${g.color}`}>
              <p className="text-xs font-bold uppercase tracking-[0.14em] text-ink/60">{g.level}</p>
              <h2 className="mt-2 text-4xl font-bold">{g.name}</h2>
              <p className="mt-3 max-w-sm text-ink/75">{g.text}</p>
            </article>
          </Reveal>
        ))}
      </Container>
      <section className="bg-ink py-24 text-cream">
        <Container className="grid items-center gap-16 lg:grid-cols-2">
          <div>
            <SectionHeading eyebrow="How it plays" tone="butter" title={<span className="text-cream">The game is on your phone. The drama is on your desk.</span>} />
            <ol className="mt-10 grid gap-6">
              {loop.map(({ icon: Icon, title, text }, i) => (
                <Reveal as="li" key={title} delay={i * 0.06} className="flex gap-4">
                  <span className="grid h-12 w-12 shrink-0 place-items-center rounded-2xl bg-cream/10">
                    <Icon className="h-5 w-5 text-butter" aria-hidden />
                  </span>
                  <div>
                    <h3 className="text-xl font-bold">{title}</h3>
                    <p className="mt-1 text-cream/70">{text}</p>
                  </div>
                </Reveal>
              ))}
            </ol>
          </div>
          <Reveal delay={0.1}>
            <div className="flex flex-col items-center gap-6">
              <div className="flex gap-4">
                {(["lookDown", "thinking", "surprised", "smug"] as const).map((f) => (
                  <FaceCanvas key={f} expression={f} size={72} />
                ))}
              </div>
              <Phone>
                <div className="flex h-full flex-col p-4 pt-10">
                  <div className="flex items-center justify-between">
                    <p className="font-display font-bold">You vs Nannos</p>
                    <span className="rounded-full bg-mint px-2 py-0.5 text-[10px] font-bold">LIVE</span>
                  </div>
                  <div className="mt-3 rounded-2xl bg-paper p-1.5 shadow-soft">
                    <MiniBoard />
                  </div>
                  <p className="mt-3 rounded-xl bg-sand p-2.5 text-xs">
                    <b>Nannos:</b> e5. Your move… I&apos;m watching.
                  </p>
                </div>
              </Phone>
            </div>
          </Reveal>
        </Container>
      </section>
    </>
  );
}
