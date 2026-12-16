import type { Metadata } from "next";
import { LinkButton } from "@/components/ui/button";
import { Reveal } from "@/components/ui/reveal";
import { Container, PageHero } from "@/components/ui/section";

export const metadata: Metadata = { title: "FAQ", description: "Answers about ordering, shipping, the app, games and caring for your Nannos." };

const faqs: [string, [string, string][]][] = [
  ["Ordering", [
    ["How does ordering work right now?", "You design your Nannos in the 3D studio and send an order request. No payment is taken online yet. We confirm the details and price with you, then start building."],
    ["Can I change or cancel my order?", "Yes, while it is still 'requested' or 'confirmed' you can cancel it from your account. Once printing starts, contact us and we'll do our best."],
    ["How long does it take?", "Each Nannos is printed and assembled to order. Most orders ship within 2–3 weeks of confirmation."],
    ["Where can I see my order?", "Sign in on this website or in the app and open Orders. Every step — printing, assembling, shipped — appears in the timeline."],
  ]],
  ["The app & games", [
    ["Do I need the app?", "Nannos works on its own (moods, touch, timer), but games, settings and updates live in the free app for Android and iOS."],
    ["Can I play without a Nannos?", "Yes. All games run in the app. When a Nannos is paired it joins in and reacts to the game."],
    ["Does it need Wi-Fi?", "No. The app talks to Nannos over Bluetooth LE. Wi-Fi is only used, optionally, for firmware updates."],
  ]],
  ["Your Nannos", [
    ["Can I swap outfits later?", "Yes. Outfits, hats and accessories are separate parts. Order new ones any time."],
    ["How long does the battery last?", "Up to about 6 hours of typical use. It can also stay plugged into USB-C all day."],
    ["Is it safe for kids?", "Nannos is designed for ages 8 and up. It contains small parts and a lithium battery, so younger children should play with an adult."],
  ]],
];

export default function FaqPage() {
  return (
    <>
      <PageHero eyebrow="FAQ" tone="butter" title="Questions, answered." sub="Can't find what you're looking for? Get in touch and a human (or a Nannos) will reply.">
        <LinkButton href="/contact" variant="secondary">Contact us</LinkButton>
      </PageHero>
      <Container className="grid max-w-4xl gap-12 pb-24">
        {faqs.map(([section, items]) => (
          <Reveal key={section}>
            <h2 className="text-2xl font-bold">{section}</h2>
            <div className="mt-4 divide-y divide-line rounded-3xl bg-paper ring-1 ring-line">
              {items.map(([q, a]) => (
                <details key={q} className="group px-6 py-5 [&_summary::-webkit-details-marker]:hidden">
                  <summary className="flex cursor-pointer items-center justify-between gap-4 text-lg font-semibold">
                    {q}
                    <span className="grid h-8 w-8 shrink-0 place-items-center rounded-full bg-sand text-xl transition-transform group-open:rotate-45" aria-hidden>
                      +
                    </span>
                  </summary>
                  <p className="mt-3 leading-relaxed text-muted">{a}</p>
                </details>
              ))}
            </div>
          </Reveal>
        ))}
      </Container>
    </>
  );
}
