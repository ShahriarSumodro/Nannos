import { BatteryCharging, Hand, Palette, Smartphone, Timer } from "lucide-react";
import { FaceCanvas } from "@/components/face-canvas";
import { Reveal } from "@/components/ui/reveal";
import { Container, SectionHeading } from "@/components/ui/section";
import { MiniBoard } from "../phone";

export function Bento() {
  return (
    <section className="py-24 sm:py-32">
      <Container>
        <SectionHeading
          eyebrow="Meet Nannos"
          title="Small robot. Big personality."
          sub="A round AMOLED face, a little body you can dress up, and a brain that loves to play. Here is what lives inside."
        />
        <div className="mt-14 grid gap-4 md:grid-cols-6">
          <Reveal className="md:col-span-4">
            <article className="group relative h-full overflow-hidden rounded-4xl bg-ink p-8 text-cream sm:p-10">
              <h3 className="text-3xl font-bold">A face that feels alive</h3>
              <p className="mt-3 max-w-md text-cream/70">
                Over a dozen hand-tuned moods on a crisp 466×466 AMOLED screen. Nannos blinks, gets sleepy, sulks when it
                loses and grins when it wins.
              </p>
              <div className="mt-8 flex flex-wrap gap-4">
                {(["idle", "happy", "love", "surprised", "sleepy", "smug"] as const).map((e, i) => (
                  <div key={e} className="text-center">
                    <FaceCanvas expression={e} size={84} color={["#5CF2FF", "#FFB347", "#FF8FD1", "#B8FF5C", "#B79CFF", "#5CF2FF"][i]} />
                    <span className="mt-2 block text-xs font-semibold capitalize text-cream/60">{e}</span>
                  </div>
                ))}
              </div>
            </article>
          </Reveal>
          <Reveal className="md:col-span-2" delay={0.08}>
            <article className="flex h-full flex-col rounded-4xl bg-butter p-8">
              <Timer className="h-8 w-8" aria-hidden />
              <h3 className="mt-6 text-2xl font-bold">Your focus buddy</h3>
              <p className="mt-2 text-ink/75">Built-in Pomodoro. Nannos concentrates with you, then cheers when it is break time.</p>
              <p className="mt-auto pt-8 font-display text-6xl font-extrabold tabular-nums">25:00</p>
            </article>
          </Reveal>
          <Reveal className="md:col-span-2" delay={0.04}>
            <article className="h-full rounded-4xl bg-lilac/60 p-8">
              <h3 className="text-2xl font-bold">Plays with you</h3>
              <p className="mt-2 text-ink/75">Chess, checkers, tic tac toe and Connect Four in the app. Nannos watches every move.</p>
              <div className="mt-6 max-w-[200px] rotate-[-4deg] rounded-2xl bg-paper p-2 shadow-lift">
                <MiniBoard />
              </div>
            </article>
          </Reveal>
          <Reveal className="md:col-span-2" delay={0.1}>
            <article className="h-full rounded-4xl bg-mint/60 p-8">
              <Hand className="h-8 w-8" aria-hidden />
              <h3 className="mt-6 text-2xl font-bold">Feels your touch</h3>
              <p className="mt-2 text-ink/75">Tap its face, pet its head, give it a shake. Every touch gets a reaction (and sometimes a giggle).</p>
            </article>
          </Reveal>
          <Reveal className="md:col-span-2" delay={0.16}>
            <article className="h-full rounded-4xl bg-blush/60 p-8">
              <Palette className="h-8 w-8" aria-hidden />
              <h3 className="mt-6 text-2xl font-bold">Made just for you</h3>
              <p className="mt-2 text-ink/75">Pick the shell colour, hoodie, hair, hat and eyes in our 3D studio. We build it to order.</p>
            </article>
          </Reveal>
          <Reveal className="md:col-span-3" delay={0.04}>
            <article className="flex h-full items-start gap-5 rounded-4xl bg-paper p-8 ring-1 ring-line">
              <Smartphone className="h-8 w-8 shrink-0" aria-hidden />
              <div>
                <h3 className="text-2xl font-bold">Pairs with your phone</h3>
                <p className="mt-2 text-muted">Bluetooth LE pairing in seconds. No Wi-Fi setup, no account required to play.</p>
              </div>
            </article>
          </Reveal>
          <Reveal className="md:col-span-3" delay={0.1}>
            <article className="flex h-full items-start gap-5 rounded-4xl bg-paper p-8 ring-1 ring-line">
              <BatteryCharging className="h-8 w-8 shrink-0" aria-hidden />
              <div>
                <h3 className="text-2xl font-bold">Cable-free when you want</h3>
                <p className="mt-2 text-muted">Runs on USB-C or a built-in 1000 mAh battery, so Nannos can join you on the couch.</p>
              </div>
            </article>
          </Reveal>
        </div>
      </Container>
    </section>
  );
}
