import type { Metadata } from "next";
import { Suspense } from "react";
import { OrderForm } from "@/components/studio/order-form";
import { Container, Eyebrow } from "@/components/ui/section";

export const metadata: Metadata = { title: "Request your order", description: "Send an order request for your custom Nannos." };

export default function OrderPage() {
  return (
    <section className="pb-24 pt-28 sm:pt-32">
      <Container>
        <Eyebrow>Order request</Eyebrow>
        <h1 className="mt-4 text-4xl font-extrabold sm:text-5xl">Almost yours</h1>
        <p className="mt-3 max-w-xl text-lg text-muted">No payment today. We&apos;ll confirm details and the final price with you before we start printing.</p>
        <Suspense>
          <OrderForm />
        </Suspense>
      </Container>
    </section>
  );
}
