import type { Metadata } from "next";
import { Mail, MessageCircle, Package } from "lucide-react";
import { Container, PageHero } from "@/components/ui/section";

export const metadata: Metadata = { title: "Contact", description: "Get in touch with the Nannos team." };

export default function ContactPage() {
  return (
    <>
      <PageHero eyebrow="Contact" tone="sky" title="Say hello." sub="Questions about an order, the app or wholesale? We usually reply within one business day." />
      <Container className="grid gap-5 pb-24 md:grid-cols-3">
        {[
          { icon: Mail, title: "Email", text: "hello@nannos.example", note: "Replace with your support address" },
          { icon: Package, title: "Order help", text: "Sign in and open your order", note: "Include your order code (NN-…)" },
          { icon: MessageCircle, title: "Community", text: "Discord coming soon", note: "Share your Nannos builds" },
        ].map(({ icon: Icon, title, text, note }) => (
          <div key={title} className="rounded-4xl bg-paper p-8 ring-1 ring-line">
            <Icon className="h-7 w-7 text-coral-deep" aria-hidden />
            <h2 className="mt-5 text-xl font-bold">{title}</h2>
            <p className="mt-1 text-lg">{text}</p>
            <p className="mt-1 text-sm text-muted">{note}</p>
          </div>
        ))}
      </Container>
    </>
  );
}
