import type { Metadata } from "next";
import { Bluetooth, Gamepad2, LayoutGrid, Package, SlidersHorizontal, Timer } from "lucide-react";
import { FaceCanvas } from "@/components/face-canvas";
import { LinkButton } from "@/components/ui/button";
import { Reveal } from "@/components/ui/reveal";
import { Container, PageHero, SectionHeading } from "@/components/ui/section";
import { Phone } from "@/components/site/phone";

export const metadata: Metadata = { title: "The Nannos app", description: "The free companion app for Android and iOS: games, focus timer, device settings and order tracking." };

const features = [
  { icon: Gamepad2, title: "All the games", text: "Nine games, from chess (rated 500 to 2000) to Memory Match and Nannos Says. Pick a level before every game." },
  { icon: Timer, title: "Focus timer", text: "Start Pomodoro sessions and see your streaks." },
  { icon: Bluetooth, title: "One-tap pairing", text: "Bluetooth LE. Works offline, no Wi-Fi setup." },
  { icon: SlidersHorizontal, title: "Device controls", text: "Brightness, volume, personality, night mode, updates." },
  { icon: LayoutGrid, title: "Your Nannos in 3D", text: "See your exact design on the home screen." },
  { icon: Package, title: "Order tracking", text: "Follow your build from printing to delivery." },
];

export default function AppPage() {
  return (
    <>
      <PageHero
        eyebrow="Companion app"
        tone="sky"
        title={<>One app. Every game, timer and setting.</>}
        sub="The Nannos app for Android and iOS is where the games live and where you control your Nannos. Your products, orders and devices show up as soon as you sign in."
      >
        <LinkButton href="/signup">Create an account</LinkButton>
        <LinkButton href="/games" variant="secondary">See the games</LinkButton>
      </PageHero>
      <Container className="pb-24">
        <div className="grid items-center gap-16 lg:grid-cols-[1fr_1.1fr]">
          <Reveal className="flex justify-center gap-5">
            <Phone className="hidden rotate-[-5deg] sm:block">
              <div className="flex h-full flex-col items-center justify-center gap-4 bg-ink p-6 text-center text-cream">
                <FaceCanvas expression="happy" size={110} />
                <p className="font-display text-xl font-bold">Hi, I&apos;m Nannos!</p>
                <p className="text-xs text-cream/60">Let&apos;s get you set up.</p>
                <span className="mt-4 rounded-full bg-coral px-5 py-2 text-sm font-bold text-ink">Get started</span>
              </div>
            </Phone>
            <Phone className="rotate-[3deg]">
              <div className="h-full p-4 pt-10">
                <p className="text-xs text-muted">Good evening</p>
                <p className="font-display text-xl font-bold">Your Nannos</p>
                <div className="mt-3 grid aspect-square place-items-center rounded-3xl bg-gradient-to-b from-[#fff1dc] to-[#f3e8ff]">
                  <FaceCanvas expression="idle" size={96} />
                </div>
                <div className="mt-3 grid grid-cols-2 gap-2 text-xs font-bold">
                  {["Games", "Focus", "Moods", "Settings"].map((x, i) => (
                    <span key={x} className={`rounded-2xl p-3 ${["bg-lilac/60", "bg-butter", "bg-mint/60", "bg-blush/60"][i]}`}>{x}</span>
                  ))}
                </div>
              </div>
            </Phone>
          </Reveal>
          <div>
            <SectionHeading eyebrow="Inside the app" tone="sky" title="Built like your favourite apps" />
            <div className="mt-10 grid gap-4 sm:grid-cols-2">
              {features.map(({ icon: Icon, title, text }, i) => (
                <Reveal key={title} delay={(i % 2) * 0.06}>
                  <div className="h-full rounded-3xl bg-paper p-6 ring-1 ring-line">
                    <Icon className="h-6 w-6 text-coral-deep" aria-hidden />
                    <h3 className="mt-4 text-lg font-bold">{title}</h3>
                    <p className="mt-1 text-[15px] text-muted">{text}</p>
                  </div>
                </Reveal>
              ))}
            </div>
          </div>
        </div>
      </Container>
      <section className="bg-paper py-24">
        <Container>
          <SectionHeading eyebrow="Pairing" title="Up and running in three steps" center />
          <ol className="mx-auto mt-14 grid max-w-4xl gap-5 sm:grid-cols-3">
            {[
              ["Switch it on", "Nannos wakes up and shows a pairing code on its face."],
              ["Open the app", "Tap Add Nannos. It finds yours over Bluetooth."],
              ["Say hi", "Confirm the code. Your Nannos is linked to your account."],
            ].map(([t, d], i) => (
              <Reveal as="li" key={t} delay={i * 0.08} className="rounded-3xl bg-cream p-7 ring-1 ring-line">
                <span className="font-display text-5xl font-extrabold text-coral">{i + 1}</span>
                <h3 className="mt-3 text-xl font-bold">{t}</h3>
                <p className="mt-1 text-muted">{d}</p>
              </Reveal>
            ))}
          </ol>
        </Container>
      </section>
    </>
  );
}
