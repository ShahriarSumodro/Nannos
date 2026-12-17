import type { Metadata } from "next";
import { AlarmClock, Bell, Gamepad2, Hand, Moon, Music2, Smile, Sparkles, Timer, Vibrate, Wifi, Zap } from "lucide-react";
import { FaceCanvas } from "@/components/face-canvas";
import { LinkButton } from "@/components/ui/button";
import { Reveal } from "@/components/ui/reveal";
import { Container, PageHero, SectionHeading } from "@/components/ui/section";
import { FinalCta } from "@/components/site/home/final-cta";

export const metadata: Metadata = { title: "Features", description: "Everything Nannos can do: moods, touch reactions, Pomodoro focus, games, alarms and more." };

const big = [
  {
    title: "Moods you can read at a glance",
    text: "Nannos runs a little emotion engine. It gets bored when ignored, perks up when you come back, and wears its heart on its screen.",
    faces: ["idle", "happy", "surprised", "sad"] as const,
    bg: "bg-ink text-cream",
  },
  {
    title: "Focus mode that actually helps",
    text: "Start a Pomodoro from the app or with a long press. Nannos looks down at your work, stays silent, and celebrates every finished session.",
    faces: ["lookDown", "sleepy", "happy", "love"] as const,
    bg: "bg-butter",
  },
];

const grid = [
  { icon: Hand, title: "Touch & pet", text: "Capacitive face and head zones. Pet it for a purr, poke it for a giggle." },
  { icon: Vibrate, title: "Shake & tilt", text: "6-axis motion sensor. Shake to roll dice, tilt to make it dizzy." },
  { icon: Gamepad2, title: "Game buddy", text: "Nine games in the app: chess, checkers, Reversi, Connect Four, Dots & Boxes, Memory Match and more." },
  { icon: Timer, title: "Pomodoro", text: "Custom work and break lengths, daily streaks and gentle chimes." },
  { icon: AlarmClock, title: "Alarms & timers", text: "Wakes you with a stretch and a yawn instead of a beep." },
  { icon: Bell, title: "Phone nudges", text: "Optional: a little wave when your phone gets a call." },
  { icon: Music2, title: "Sounds", text: "Chirps, beeps and tiny songs from a built-in speaker. Volume from the app." },
  { icon: Moon, title: "Night mode", text: "Dims and dozes off on schedule. Tap to wake." },
  { icon: Wifi, title: "Over-the-air updates", text: "New faces, games and tricks arrive through the app." },
  { icon: Zap, title: "USB-C & battery", text: "Plug in at the desk or run cable-free for hours." },
  { icon: Smile, title: "Personality", text: "Choose cheeky, calm or chatty. It changes how Nannos reacts." },
  { icon: Sparkles, title: "Fully custom", text: "Dress it up in the 3D studio before we build it." },
];

export default function FeaturesPage() {
  return (
    <>
      <PageHero
        eyebrow="Features"
        title={<>Everything a tiny friend <span className="text-coral">should do.</span></>}
        sub="Nannos is more than a cute face. It is a focus timer, a game partner, an alarm clock and a mood booster — living on your desk."
      >
        <LinkButton href="/customize">Build yours</LinkButton>
        <LinkButton href="/specs" variant="secondary">See tech specs</LinkButton>
      </PageHero>
      <Container className="grid gap-6 pb-24">
        {big.map((b, i) => (
          <Reveal key={b.title}>
            <article className={`grid items-center gap-10 rounded-5xl p-8 sm:p-14 lg:grid-cols-2 ${b.bg}`}>
              <div className={i % 2 ? "lg:order-2" : ""}>
                <h2 className="text-4xl font-bold sm:text-5xl text-balance">{b.title}</h2>
                <p className="mt-4 max-w-md text-lg opacity-75">{b.text}</p>
              </div>
              <div className="grid grid-cols-2 gap-5 justify-self-center">
                {b.faces.map((f) => (
                  <FaceCanvas key={f} expression={f} size={130} />
                ))}
              </div>
            </article>
          </Reveal>
        ))}
      </Container>
      <section className="bg-paper py-24">
        <Container>
          <SectionHeading eyebrow="All the details" title="Packed into 9 centimetres" center />
          <div className="mt-14 grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
            {grid.map(({ icon: Icon, title, text }, i) => (
              <Reveal key={title} delay={(i % 4) * 0.05}>
                <div className="h-full rounded-3xl bg-cream p-6 ring-1 ring-line transition-transform hover:-translate-y-1">
                  <span className="grid h-11 w-11 place-items-center rounded-2xl bg-ink text-cream">
                    <Icon className="h-5 w-5" aria-hidden />
                  </span>
                  <h3 className="mt-5 text-lg font-bold">{title}</h3>
                  <p className="mt-1.5 text-[15px] text-muted">{text}</p>
                </div>
              </Reveal>
            ))}
          </div>
        </Container>
      </section>
      <div className="pt-24" />
      <FinalCta />
    </>
  );
}
