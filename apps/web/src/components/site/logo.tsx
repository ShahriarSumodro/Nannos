export function Logo({ className = "" }: { className?: string }) {
  return (
    <span className={`inline-flex items-center gap-2 font-display text-xl font-extrabold tracking-tight ${className}`}>
      <svg viewBox="0 0 40 40" className="h-8 w-8" aria-hidden>
        <rect x="3" y="6" width="34" height="28" rx="10" fill="var(--ink)" />
        <circle cx="20" cy="20" r="10" fill="#0b0a10" />
        <ellipse cx="16" cy="19.5" rx="2.2" ry="3" fill="var(--glow)" />
        <ellipse cx="24" cy="19.5" rx="2.2" ry="3" fill="var(--glow)" />
        <circle cx="3.5" cy="20" r="3" fill="var(--coral)" />
        <circle cx="36.5" cy="20" r="3" fill="var(--coral)" />
      </svg>
      nannos
    </span>
  );
}
