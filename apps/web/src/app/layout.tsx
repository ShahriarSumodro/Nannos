import type { Metadata, Viewport } from "next";
import { Outfit, Work_Sans } from "next/font/google";
import { PageTracker } from "@/components/page-tracker";
import "./globals.css";

const display = Outfit({ variable: "--font-display", subsets: ["latin"], weight: ["400", "500", "600", "700", "800"] });
const bodyFont = Work_Sans({ variable: "--font-body", subsets: ["latin"] });

export const metadata: Metadata = {
  metadataBase: new URL("https://nannos-web.noteeveryday.workers.dev"),
  title: { default: "Nannos — the little desk buddy that plays with you", template: "%s · Nannos" },
  description:
    "Nannos is a tiny desk robot with a living face. It keeps you focused, reacts to your touch, and plays chess, checkers and more with you through the Nannos app.",
  openGraph: { type: "website", siteName: "Nannos" },
};

export const viewport: Viewport = { themeColor: "#fff8ef" };

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" className={`${display.variable} ${bodyFont.variable} h-full`}>
      <body className="min-h-full flex flex-col">
        {children}
        <PageTracker />
      </body>
    </html>
  );
}
