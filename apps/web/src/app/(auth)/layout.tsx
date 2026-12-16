import Link from "next/link";
import { FaceCanvas } from "@/components/face-canvas";
import { Logo } from "@/components/site/logo";

export default function AuthLayout({ children }: { children: React.ReactNode }) {
  return (
    <div className="grid min-h-screen lg:grid-cols-2">
      <div className="flex flex-col px-6 py-8 sm:px-12">
        <Link href="/" aria-label="Back to home"><Logo /></Link>
        <div className="flex flex-1 items-center">
          <div className="mx-auto w-full max-w-sm py-12">{children}</div>
        </div>
      </div>
      <div className="relative hidden overflow-hidden bg-ink lg:grid lg:place-items-center">
        <div className="absolute -right-20 -top-20 h-96 w-96 rounded-full bg-coral/40 blur-3xl" aria-hidden />
        <div className="absolute -bottom-24 -left-10 h-96 w-96 rounded-full bg-lilac/30 blur-3xl" aria-hidden />
        <div className="relative text-center text-cream">
          <div className="mx-auto grid h-64 w-72 place-items-center rounded-[3.5rem] bg-[#F4EBDD] shadow-lift">
            <FaceCanvas expression="happy" size={190} />
          </div>
          <p className="mt-10 font-display text-3xl font-bold">Welcome back, friend.</p>
          <p className="mt-2 text-cream/60">Your Nannos missed you.</p>
        </div>
      </div>
    </div>
  );
}
