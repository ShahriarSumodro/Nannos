"use client";

import { motion, useReducedMotion, useScroll, useTransform } from "motion/react";
import { useRef } from "react";
import { ArrowRight, Gamepad2, Hand, Timer } from "lucide-react";
import { NannosStage } from "@/components/nannos-stage";
import { LinkButton } from "@/components/ui/button";
import { Container } from "@/components/ui/section";
import { DEFAULT_CONFIG } from "@/lib/nannos-config";

const chips = [
  { icon: Timer, text: "Focus 24:59", cls: "left-[2%] top-[22%] bg-butter", r: "-6deg" },
  { icon: Gamepad2, text: "Your move!", cls: "right-[0%] top-[12%] bg-mint", r: "5deg" },
  { icon: Hand, text: "Pet me", cls: "right-[6%] bottom-[16%] bg-blush", r: "-4deg" },
];

export function Hero() {
  const ref = useRef<HTMLElement>(null);
  const reduce = useReducedMotion();
  const { scrollYProgress } = useScroll({ target: ref, offset: ["start start", "end start"] });
  const y = useTransform(scrollYProgress, [0, 1], [0, reduce ? 0 : 120]);
  const fade = useTransform(scrollYProgress, [0, 0.7], [1, reduce ? 1 : 0]);

  return (
    <section ref={ref} className="relative overflow-hidden pt-28 sm:pt-32">
      <div className="grain absolute inset-0 -z-10 opacity-70" aria-hidden />
      <div className="absolute -right-40 top-10 -z-10 h-[38rem] w-[38rem] rounded-full bg-butter/40 blur-3xl" aria-hidden />
      <div className="absolute -left-40 bottom-0 -z-10 h-[30rem] w-[30rem] rounded-full bg-lilac/30 blur-3xl" aria-hidden />
      <Container className="grid items-center gap-6 pb-16 lg:grid-cols-[1.05fr_1fr] lg:pb-24">
        <motion.div style={{ opacity: fade }}>
          <motion.p
            initial={reduce ? false : { opacity: 0, y: 12 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.6 }}
            className="inline-flex items-center gap-2 rounded-full bg-paper px-3 py-1.5 text-sm font-semibold shadow-soft ring-1 ring-line"
          >
            <span className="h-2 w-2 animate-pulse rounded-full bg-coral" aria-hidden />
            Now taking early order requests
          </motion.p>
          <motion.h1
            initial={reduce ? false : { opacity: 0, y: 24 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.8, delay: 0.08, ease: [0.22, 1, 0.36, 1] }}
            className="mt-6 text-[3.4rem] font-extrabold leading-[0.95] sm:text-7xl lg:text-[5.4rem] text-balance"
          >
            Your desk just got a <span className="relative whitespace-nowrap text-coral">best friend.</span>
          </motion.h1>
          <motion.p
            initial={reduce ? false : { opacity: 0, y: 24 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.8, delay: 0.18, ease: [0.22, 1, 0.36, 1] }}
            className="mt-6 max-w-xl text-lg leading-relaxed text-muted sm:text-xl"
          >
            Nannos is a pocket-sized robot with a living face. It keeps you focused, giggles when you pet it, and
            watches the board while you play chess, checkers and more on your phone.
          </motion.p>
          <motion.div
            initial={reduce ? false : { opacity: 0, y: 24 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.8, delay: 0.28, ease: [0.22, 1, 0.36, 1] }}
            className="mt-9 flex flex-wrap gap-3"
          >
            <LinkButton href="/customize" size="lg">
              Build your Nannos <ArrowRight className="h-4 w-4" aria-hidden />
            </LinkButton>
            <LinkButton href="/games" size="lg" variant="secondary">
              See it play
            </LinkButton>
          </motion.div>
          <p className="mt-6 text-sm text-muted">From $79 · Free companion app for Android & iOS</p>
        </motion.div>

        <motion.div style={{ y }} className="relative">
          <div className="absolute inset-x-[12%] bottom-[8%] top-[18%] -z-10 rounded-full bg-coral/20 blur-2xl" aria-hidden />
          <NannosStage
            config={DEFAULT_CONFIG}
            followPointer
            className="mx-auto aspect-square w-full max-w-[560px]"
            label="Nannos, a small robot with a round screen face, wearing a red hoodie. Its eyes follow your cursor."
          />
          {chips.map(({ icon: Icon, text, cls, r }, i) => (
            <motion.div
              key={text}
              initial={reduce ? false : { opacity: 0, scale: 0.8 }}
              animate={{ opacity: 1, scale: 1 }}
              transition={{ delay: 0.6 + i * 0.15, type: "spring", stiffness: 260, damping: 18 }}
              className={`floaty absolute hidden items-center gap-2 rounded-2xl px-3.5 py-2 text-sm font-bold shadow-lift sm:flex ${cls}`}
              style={{ ["--r" as string]: r, animationDelay: `${i * 0.8}s` }}
              aria-hidden
            >
              <Icon className="h-4 w-4" /> {text}
            </motion.div>
          ))}
        </motion.div>
      </Container>
    </section>
  );
}
