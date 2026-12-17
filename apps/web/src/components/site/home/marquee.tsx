const words = ["Living face", "Pomodoro focus", "Chess", "Checkers", "Reversi", "Connect Four", "Memory Match", "Rock Paper Scissors", "Touch & shake", "Moods", "Alarms", "Made to order"];

export function Marquee() {
  const row = [...words, ...words];
  return (
    <div className="relative overflow-hidden border-y border-ink/10 bg-ink py-5 text-cream" aria-hidden>
      <div className="marquee flex w-max gap-10 whitespace-nowrap font-display text-2xl font-bold sm:text-3xl">
        {row.map((w, i) => (
          <span key={i} className="flex items-center gap-10">
            {w}
            <svg viewBox="0 0 20 20" className="h-5 w-5 text-coral" fill="currentColor">
              <path d="M10 0l2.6 7.4L20 10l-7.4 2.6L10 20l-2.6-7.4L0 10l7.4-2.6z" />
            </svg>
          </span>
        ))}
      </div>
    </div>
  );
}
