import type { Metadata } from "next";
import { Reveal } from "@/components/ui/reveal";
import { Container, PageHero } from "@/components/ui/section";

export const metadata: Metadata = { title: "Tech specs", description: "Nannos hardware: ESP32-S3, 1.75-inch round AMOLED touch display, BLE 5, 6-axis IMU, speaker and 1000 mAh battery." };

const groups: [string, [string, string][]][] = [
  ["Brain", [["Processor", "ESP32-S3, dual-core Xtensa LX7 @ 240 MHz"], ["Memory", "8 MB PSRAM · 16 MB flash"], ["Wireless", "Bluetooth 5 LE · 2.4 GHz Wi-Fi (for updates)"]]],
  ["Face", [["Display", "1.75″ round AMOLED, 466 × 466 px"], ["Touch", "Capacitive touch screen"], ["Frame rate", "Up to 60 fps animations"]]],
  ["Senses", [["Motion", "6-axis IMU (accelerometer + gyroscope)"], ["Head touch", "Capacitive pad under the shell"], ["Sound", "Dual microphones · 1 W speaker"]]],
  ["Power", [["Battery", "1000 mAh Li-Po, 3.7 V"], ["Charging", "USB-C, ~1.5 h to full"], ["Runtime", "Up to 6 h on battery (typical use)"]]],
  ["Body", [["Size", "≈ 9 × 7 × 10 cm (H × D × W)"], ["Weight", "≈ 140 g"], ["Material", "Matte PLA shell, fabric outfits, swappable parts"]]],
  ["App", [["Platforms", "Android 8+ · iOS 15+"], ["Games", "Chess, checkers, Reversi, Connect Four, tic tac toe, Dots & Boxes, Memory Match, Rock Paper Scissors, Nannos Says"], ["Updates", "Over-the-air firmware through the app"]]],
];

export default function SpecsPage() {
  return (
    <>
      <PageHero eyebrow="Tech specs" tone="mint" title="Tiny body. Serious hardware." sub="Prototype specifications. Final numbers may change slightly before the first production run." />
      <Container className="pb-24">
        <div className="grid gap-5 md:grid-cols-2">
          {groups.map(([title, rows], i) => (
            <Reveal key={title} delay={(i % 2) * 0.06}>
              <section className="h-full rounded-4xl bg-paper p-8 ring-1 ring-line">
                <h2 className="text-2xl font-bold">{title}</h2>
                <dl className="mt-5 divide-y divide-line">
                  {rows.map(([k, v]) => (
                    <div key={k} className="grid grid-cols-[8rem_1fr] gap-4 py-3">
                      <dt className="font-semibold text-muted">{k}</dt>
                      <dd>{v}</dd>
                    </div>
                  ))}
                </dl>
              </section>
            </Reveal>
          ))}
        </div>
      </Container>
    </>
  );
}
