import { FaceCanvas } from "@/components/face-canvas";
import { LinkButton } from "@/components/ui/button";

export default function NotFound() {
  return (
    <div className="grid min-h-screen place-items-center px-6 text-center">
      <div>
        <FaceCanvas expression="surprised" size={140} className="mx-auto" />
        <h1 className="mt-8 text-5xl font-extrabold">Page not found</h1>
        <p className="mt-3 text-muted">Nannos looked everywhere. This page isn&apos;t here.</p>
        <LinkButton href="/" className="mt-8">Back home</LinkButton>
      </div>
    </div>
  );
}
