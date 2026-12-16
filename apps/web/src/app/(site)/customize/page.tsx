import type { Metadata } from "next";
import { Studio } from "@/components/studio/studio";
import { Container, Eyebrow } from "@/components/ui/section";

export const metadata: Metadata = {
  title: "Customize your Nannos in 3D",
  description: "Pick the shell colour, outfit, hair, headwear, eyes and accessories for your Nannos in a live 3D studio.",
};

export default function CustomizePage() {
  return (
    <section className="pb-24 pt-28 sm:pt-32">
      <Container className="max-w-7xl">
        <div className="mb-8 max-w-2xl">
          <Eyebrow tone="butter">3D Studio</Eyebrow>
          <h1 className="mt-4 text-4xl font-extrabold sm:text-6xl">Design your Nannos</h1>
          <p className="mt-3 text-lg text-muted">Every part you pick is printed, dyed and assembled for you. Spin it, poke it, try on moods.</p>
        </div>
        <Studio />
      </Container>
    </section>
  );
}
