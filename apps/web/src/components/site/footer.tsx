import Link from "next/link";
import { Logo } from "./logo";
import { Container } from "../ui/section";

const cols = [
  { title: "Nannos", links: [["Features", "/features"], ["Games", "/games"], ["Customize", "/customize"], ["Tech specs", "/specs"]] },
  { title: "Companion", links: [["The app", "/app"], ["My Nannos", "/account"], ["Order status", "/account/orders"]] },
  { title: "Company", links: [["About", "/about"], ["FAQ", "/faq"], ["Contact", "/contact"]] },
];

export function Footer() {
  return (
    <footer className="mt-auto bg-ink text-cream">
      <Container className="py-16">
        <div className="grid gap-12 md:grid-cols-[1.4fr_repeat(3,1fr)]">
          <div>
            <Logo className="text-cream [&_rect]:fill-cream [&_circle:first-of-type]:fill-ink" />
            <p className="mt-4 max-w-xs text-cream/70">A tiny desk buddy with a big personality. Designed to keep you company, keep you focused, and beat you at checkers.</p>
          </div>
          {cols.map((c) => (
            <div key={c.title}>
              <h3 className="text-sm font-bold uppercase tracking-[0.14em] text-cream/50">{c.title}</h3>
              <ul className="mt-4 grid gap-2.5">
                {c.links.map(([label, href]) => (
                  <li key={href}>
                    <Link href={href} className="text-cream/85 transition-colors hover:text-butter">
                      {label}
                    </Link>
                  </li>
                ))}
              </ul>
            </div>
          ))}
        </div>
        <div className="mt-14 flex flex-col justify-between gap-4 border-t border-cream/10 pt-6 text-sm text-cream/50 sm:flex-row">
          <p>© {new Date().getFullYear()} Nannos. Made with care, one robot at a time.</p>
          <p>Prototype website · orders are requests, no payment taken</p>
        </div>
      </Container>
    </footer>
  );
}
