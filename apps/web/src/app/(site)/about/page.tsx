import type { Metadata } from "next";
import { FaceCanvas } from "@/components/face-canvas";
import { Reveal } from "@/components/ui/reveal";
import { Container, PageHero } from "@/components/ui/section";

export const metadata: Metadata = { title: "About", description: "Why we're building Nannos, a desk robot with a heart." };

export default function AboutPage() {
  return (
    <>
      <PageHero eyebrow="Our story" title="We wanted a desk buddy that felt like a friend." sub="Nannos started as a weekend project: a round screen, a 3D-printed body and a stubborn belief that gadgets should make you smile." />
      <Container className="grid max-w-4xl gap-10 pb-24 text-lg leading-relaxed text-muted">
        <Reveal className="flex justify-center gap-4">
          {(["happy", "love", "wink"] as const).map((e) => (
            <FaceCanvas key={e} expression={e} size={100} />
          ))}
        </Reveal>
        <Reveal>
          <p>
            Most desk gadgets are either useful or cute. We wanted both. Nannos keeps you focused with a Pomodoro timer, but it also
            sulks when you lose at chess and gets sleepy when the room goes dark.
          </p>
        </Reveal>
        <Reveal>
          <p>
            Every Nannos is printed and assembled to order, in the colours and outfits you choose. That means less waste, and a robot
            that is genuinely yours.
          </p>
        </Reveal>
        <Reveal>
          <p className="font-display text-2xl font-bold text-ink">Made with care, one robot at a time.</p>
        </Reveal>
      </Container>
    </>
  );
}
