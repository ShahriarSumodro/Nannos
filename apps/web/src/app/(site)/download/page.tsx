import type { Metadata } from "next";
import { Download, Globe, Smartphone } from "lucide-react";
import { Container, PageHero } from "@/components/ui/section";
import { btn } from "@/components/ui/button";

export const metadata: Metadata = { title: "Download the app", description: "Install the Nannos companion app on Android, or open the web preview." };

export default function DownloadPage() {
  return (
    <>
      <PageHero
        eyebrow="Get the app"
        tone="sky"
        title="Nannos in your pocket"
        sub="Preview build. The Android app installs straight from here; the app tells you when a new version is ready."
      />
      <Container className="grid gap-5 pb-24 md:grid-cols-2">
        <div className="rounded-4xl bg-paper p-8 ring-1 ring-line">
          <Smartphone className="h-8 w-8 text-coral-deep" aria-hidden />
          <h2 className="mt-5 text-2xl font-bold">Android</h2>
          <p className="mt-2 text-muted">
            Download the APK on your phone and open it. Android will ask to allow installs from your browser the first time.
          </p>
          <span aria-disabled="true" className={btn("primary", "lg", "mt-6 opacity-50 pointer-events-none")}>
            <Download className="h-4 w-4" aria-hidden /> APK coming with the next build
          </span>
          <p className="mt-3 text-sm text-muted">Until then, use the web preview on the right.</p>
        </div>
        <div className="rounded-4xl bg-paper p-8 ring-1 ring-line">
          <Globe className="h-8 w-8 text-coral-deep" aria-hidden />
          <h2 className="mt-5 text-2xl font-bold">Web preview (any phone, iPhone too)</h2>
          <p className="mt-2 text-muted">
            Always the latest version, nothing to install. Add it to your home screen. Bluetooth pairing works in Chrome on Android; on iPhone it needs the App Store app.
          </p>
          <a href="https://nannos-app.noteeveryday.workers.dev" className={btn("secondary", "lg", "mt-6")}>
            Open web app
          </a>
        </div>
      </Container>
    </>
  );
}
