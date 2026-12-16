import { Reveal } from "@/components/ui/reveal";
import { Container } from "@/components/ui/section";

const specs = [
  ["1.75″", "round AMOLED, 466×466"],
  ["ESP32-S3", "dual-core 240 MHz brain"],
  ["BLE 5", "instant phone pairing"],
  ["1000 mAh", "battery, USB-C charging"],
];

export function SpecsStrip() {
  return (
    <section className="py-20">
      <Container>
        <div className="grid gap-px overflow-hidden rounded-4xl bg-line ring-1 ring-line sm:grid-cols-2 lg:grid-cols-4">
          {specs.map(([big, small], i) => (
            <Reveal key={big} delay={i * 0.06} className="bg-paper p-8">
              <p className="font-display text-4xl font-extrabold">{big}</p>
              <p className="mt-2 text-muted">{small}</p>
            </Reveal>
          ))}
        </div>
      </Container>
    </section>
  );
}
