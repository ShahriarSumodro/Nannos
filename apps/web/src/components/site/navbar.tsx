"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useState } from "react";
import { Menu, X, UserRound } from "lucide-react";
import { Logo } from "./logo";
import { btn } from "../ui/button";
import { useMe } from "@/lib/client/api";

export const NAV = [
  { href: "/features", label: "Features" },
  { href: "/games", label: "Games" },
  { href: "/customize", label: "Customize" },
  { href: "/app", label: "App" },
  { href: "/specs", label: "Specs" },
  { href: "/faq", label: "FAQ" },
];

export function Navbar() {
  const path = usePathname();
  const me = useMe();
  const [open, setOpen] = useState(false);
  const [scrolled, setScrolled] = useState(false);
  useEffect(() => {
    const on = () => setScrolled(window.scrollY > 12);
    on();
    window.addEventListener("scroll", on, { passive: true });
    return () => window.removeEventListener("scroll", on);
  }, []);
  useEffect(() => setOpen(false), [path]);

  const account = me ? (me.role === "admin" ? "/admin" : "/account") : "/signin";

  return (
    <header className="fixed inset-x-0 top-0 z-50 px-3 pt-3 sm:px-5">
      <nav
        aria-label="Main"
        className={`mx-auto flex h-16 max-w-6xl items-center justify-between rounded-full pl-5 pr-2 transition-all duration-300 ${
          scrolled || open ? "bg-paper/85 shadow-soft ring-1 ring-line backdrop-blur-xl" : "bg-transparent"
        }`}
      >
        <Link href="/" aria-label="Nannos home">
          <Logo />
        </Link>
        <ul className="hidden items-center gap-1 lg:flex">
          {NAV.map((n) => (
            <li key={n.href}>
              <Link
                href={n.href}
                className={`rounded-full px-4 py-2 text-[15px] font-medium transition-colors ${
                  path === n.href ? "bg-ink/5 text-ink" : "text-muted hover:text-ink"
                }`}
              >
                {n.label}
              </Link>
            </li>
          ))}
        </ul>
        <div className="flex items-center gap-2">
          <Link href={account} className={btn("ghost", "sm", "hidden sm:inline-flex")}>
            <UserRound className="h-4 w-4" aria-hidden />
            {me === undefined ? "Account" : me ? (me.role === "admin" ? "Admin" : "My Nannos") : "Sign in"}
          </Link>
          <Link href="/customize" className={btn("primary", "sm", "hidden sm:inline-flex")}>
            Build yours
          </Link>
          <button
            className="grid h-11 w-11 place-items-center rounded-full hover:bg-ink/5 lg:hidden"
            onClick={() => setOpen((o) => !o)}
            aria-expanded={open}
            aria-label={open ? "Close menu" : "Open menu"}
          >
            {open ? <X className="h-5 w-5" /> : <Menu className="h-5 w-5" />}
          </button>
        </div>
      </nav>
      {open && (
        <div className="mx-auto mt-2 max-w-6xl rounded-3xl bg-paper p-3 shadow-lift ring-1 ring-line lg:hidden">
          <ul className="grid gap-1">
            {NAV.map((n) => (
              <li key={n.href}>
                <Link href={n.href} className="block rounded-2xl px-4 py-3 text-lg font-medium hover:bg-ink/5">
                  {n.label}
                </Link>
              </li>
            ))}
          </ul>
          <div className="mt-2 grid grid-cols-2 gap-2">
            <Link href={account} className={btn("secondary", "md")}>
              {me ? "My account" : "Sign in"}
            </Link>
            <Link href="/customize" className={btn("primary", "md")}>
              Build yours
            </Link>
          </div>
        </div>
      )}
    </header>
  );
}
