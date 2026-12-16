"use client";

import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { createContext, useContext, useEffect, useState, type ReactNode } from "react";
import { ExternalLink, LogOut, Menu, X, type LucideIcon } from "lucide-react";
import { Logo } from "@/components/site/logo";
import { fetchMe, signOut, type Me } from "@/lib/client/api";

const MeCtx = createContext<Me | null>(null);
export const useDashMe = () => useContext(MeCtx)!;

export type NavItem = { href: string; label: string; icon: LucideIcon; exact?: boolean };

/** Dashboard frame with a sidebar. Redirects to sign-in when needed. */
export function DashShell({ nav, children, role, title }: { nav: NavItem[]; children: ReactNode; role: "customer" | "admin"; title: string }) {
  const path = usePathname();
  const router = useRouter();
  const [me, setMe] = useState<Me | null | undefined>(undefined);
  const [open, setOpen] = useState(false);

  useEffect(() => {
    fetchMe(true).then((u) => {
      if (!u) router.replace(`/signin?next=${encodeURIComponent(path)}`);
      else if (role === "admin" && u.role !== "admin") router.replace("/account");
      else setMe(u);
    });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);
  useEffect(() => setOpen(false), [path]);

  if (!me)
    return (
      <div className="grid min-h-screen place-items-center">
        <div className="h-10 w-10 animate-spin rounded-full border-4 border-line border-t-coral" role="status" aria-label="Loading" />
      </div>
    );

  const active = (n: NavItem) => (n.exact ? path === n.href : path === n.href || path.startsWith(n.href + "/"));
  const side = (
    <div className="flex h-full flex-col">
      <div className="flex items-center justify-between px-5 py-5">
        <Link href="/"><Logo /></Link>
        <span className={`rounded-full px-2 py-0.5 text-[11px] font-bold uppercase tracking-wider ${role === "admin" ? "bg-coral/20 text-coral-deep" : "bg-sky/30 text-[#174d82]"}`}>
          {title}
        </span>
      </div>
      <nav aria-label={title} className="flex-1 px-3">
        <ul className="grid gap-1">
          {nav.map((n) => (
            <li key={n.href}>
              <Link
                href={n.href}
                aria-current={active(n) ? "page" : undefined}
                className={`flex h-11 items-center gap-3 rounded-2xl px-3 text-[15px] font-semibold transition-colors ${
                  active(n) ? "bg-ink text-cream" : "text-muted hover:bg-ink/5 hover:text-ink"
                }`}
              >
                <n.icon className="h-[18px] w-[18px]" aria-hidden />
                {n.label}
              </Link>
            </li>
          ))}
        </ul>
      </nav>
      <div className="border-t border-line p-3">
        <Link href="/" className="flex h-10 items-center gap-3 rounded-2xl px-3 text-sm font-semibold text-muted hover:bg-ink/5 hover:text-ink">
          <ExternalLink className="h-4 w-4" aria-hidden /> View website
        </Link>
        <div className="mt-2 flex items-center gap-3 rounded-2xl bg-sand/60 p-3">
          <span className="grid h-9 w-9 shrink-0 place-items-center rounded-full bg-coral font-bold uppercase">{me.name.slice(0, 1)}</span>
          <div className="min-w-0 flex-1">
            <p className="truncate text-sm font-bold">{me.name}</p>
            <p className="truncate text-xs text-muted">{me.email}</p>
          </div>
          <button onClick={signOut} className="grid h-9 w-9 cursor-pointer place-items-center rounded-xl hover:bg-ink/10" aria-label="Sign out" title="Sign out">
            <LogOut className="h-4 w-4" />
          </button>
        </div>
      </div>
    </div>
  );

  return (
    <MeCtx.Provider value={me}>
      <div className="min-h-screen bg-[#f7f2ea] lg:grid lg:grid-cols-[260px_1fr]">
        <aside className="sticky top-0 hidden h-screen border-r border-line bg-paper lg:block">{side}</aside>
        <div className="sticky top-0 z-40 flex h-16 items-center justify-between border-b border-line bg-paper/90 px-4 backdrop-blur lg:hidden">
          <Link href="/"><Logo /></Link>
          <button onClick={() => setOpen(true)} className="grid h-11 w-11 place-items-center rounded-full hover:bg-ink/5" aria-label="Open menu">
            <Menu className="h-5 w-5" />
          </button>
        </div>
        {open && (
          <div className="fixed inset-0 z-50 lg:hidden" role="dialog" aria-modal="true">
            <div className="absolute inset-0 bg-ink/40" onClick={() => setOpen(false)} />
            <aside className="absolute inset-y-0 left-0 w-72 bg-paper shadow-lift">
              <button onClick={() => setOpen(false)} className="absolute right-3 top-4 grid h-10 w-10 place-items-center rounded-full hover:bg-ink/5" aria-label="Close menu">
                <X className="h-5 w-5" />
              </button>
              {side}
            </aside>
          </div>
        )}
        <main className="min-w-0 px-4 py-6 sm:px-8 sm:py-10">{children}</main>
      </div>
    </MeCtx.Provider>
  );
}

export function PageTitle({ title, sub, actions }: { title: string; sub?: string; actions?: ReactNode }) {
  return (
    <div className="mb-8 flex flex-wrap items-end justify-between gap-4">
      <div>
        <h1 className="text-3xl font-extrabold sm:text-4xl">{title}</h1>
        {sub && <p className="mt-1.5 text-muted">{sub}</p>}
      </div>
      {actions && <div className="flex flex-wrap gap-2">{actions}</div>}
    </div>
  );
}

export function Panel({ title, action, children, className = "" }: { title?: string; action?: ReactNode; children: ReactNode; className?: string }) {
  return (
    <section className={`rounded-3xl bg-paper p-5 ring-1 ring-line sm:p-6 ${className}`}>
      {(title || action) && (
        <div className="mb-4 flex items-center justify-between gap-3">
          {title && <h2 className="text-lg font-bold">{title}</h2>}
          {action}
        </div>
      )}
      {children}
    </section>
  );
}

export function Empty({ title, text, action }: { title: string; text: string; action?: ReactNode }) {
  return (
    <div className="rounded-3xl border-2 border-dashed border-line p-10 text-center">
      <p className="text-lg font-bold">{title}</p>
      <p className="mx-auto mt-1 max-w-sm text-muted">{text}</p>
      {action && <div className="mt-5 flex justify-center">{action}</div>}
    </div>
  );
}

export function ErrorNote({ error }: { error: string | null }) {
  if (!error) return null;
  return <p role="alert" className="mb-4 rounded-2xl bg-danger/10 px-4 py-3 text-sm font-semibold text-danger">{error}</p>;
}

export function Skeleton({ className = "h-40" }: { className?: string }) {
  return <div className={`animate-pulse rounded-3xl bg-paper ring-1 ring-line ${className}`} />;
}
