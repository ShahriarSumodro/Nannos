import { ArrowRight } from "lucide-react";
import { FaceCanvas } from "@/components/face-canvas";
import { LinkButton } from "@/components/ui/button";
import { Reveal } from "@/components/ui/reveal";
import { Container } from "@/components/ui/section";

export function FinalCta() {
  return (
    <section className="pb-24 pt-8 sm:pb-32">
      <Container>
        <Reveal>
          <div className="relative overflow-hidden rounded-5xl bg-coral px-8 py-16 text-center sm:px-16 sm:py-24">
            <div className="absolute -left-10 -top-10 h-52 w-52 rounded-full bg-butter/60 blur-2xl" aria-hidden />
            <div className="absolute -bottom-16 -right-10 h-64 w-64 rounded-full bg-lilac/60 blur-2xl" aria-hidden />
            <div className="relative">
              <FaceCanvas expression="love" color="#FF8FD1" size={96} className="mx-auto" />
              <h2 className="mx-auto mt-6 max-w-2xl text-4xl font-extrabold sm:text-6xl text-balance">Ready to meet your Nannos?</h2>
              <p className="mx-auto mt-4 max-w-lg text-lg text-ink/75">
                Design it in 3D, send an order request, and track it from printing to your doorstep.
              </p>
              <div className="mt-9 flex flex-wrap justify-center gap-3">
                <LinkButton href="/customize" size="lg">
                  Start designing <ArrowRight className="h-4 w-4" aria-hidden />
                </LinkButton>
                <LinkButton href="/faq" size="lg" variant="secondary">
                  Read the FAQ
                </LinkButton>
              </div>
            </div>
          </div>
        </Reveal>
      </Container>
    </section>
  );
}
