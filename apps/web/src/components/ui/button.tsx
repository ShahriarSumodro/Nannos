import Link from "next/link";
import type { ComponentProps, ReactNode } from "react";

type Variant = "primary" | "secondary" | "ghost" | "coral" | "danger";
type Size = "sm" | "md" | "lg";

const base =
  "inline-flex items-center justify-center gap-2 rounded-full font-semibold transition-[transform,background-color,box-shadow,color] duration-200 active:scale-[0.97] disabled:opacity-50 disabled:pointer-events-none cursor-pointer select-none";
const variants: Record<Variant, string> = {
  primary: "bg-ink text-cream hover:bg-ink-2 shadow-soft hover:shadow-lift",
  secondary: "bg-paper text-ink ring-1 ring-line hover:ring-ink/30 shadow-soft",
  ghost: "text-ink hover:bg-ink/5",
  coral: "bg-coral text-ink hover:bg-[#ff7f62] shadow-soft hover:shadow-lift",
  danger: "bg-danger text-white hover:bg-[#b92a22]",
};
const sizes: Record<Size, string> = {
  sm: "h-9 px-4 text-sm",
  md: "h-11 px-5 text-[15px]",
  lg: "h-14 px-7 text-base",
};

export const btn = (v: Variant = "primary", s: Size = "md", extra = "") => `${base} ${variants[v]} ${sizes[s]} ${extra}`;

export function Button({
  variant = "primary",
  size = "md",
  className = "",
  ...rest
}: ComponentProps<"button"> & { variant?: Variant; size?: Size }) {
  return <button className={btn(variant, size, className)} {...rest} />;
}

export function LinkButton({
  href,
  variant = "primary",
  size = "md",
  className = "",
  children,
}: {
  href: string;
  variant?: Variant;
  size?: Size;
  className?: string;
  children: ReactNode;
}) {
  return (
    <Link href={href} className={btn(variant, size, className)}>
      {children}
    </Link>
  );
}
