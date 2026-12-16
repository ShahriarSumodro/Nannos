import { Hero } from "@/components/site/home/hero";
import { Marquee } from "@/components/site/home/marquee";
import { Bento } from "@/components/site/home/bento";
import { Story } from "@/components/site/home/story";
import { GamesTeaser } from "@/components/site/home/games-teaser";
import { StudioTeaser } from "@/components/site/home/studio-teaser";
import { SpecsStrip } from "@/components/site/home/specs-strip";
import { FinalCta } from "@/components/site/home/final-cta";

export default function Home() {
  return (
    <>
      <Hero />
      <Marquee />
      <Bento />
      <Story />
      <GamesTeaser />
      <StudioTeaser />
      <SpecsStrip />
      <FinalCta />
    </>
  );
}
