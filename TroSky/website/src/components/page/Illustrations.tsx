import { cn } from "@/lib/cn";

/**
 * Original illustration in the TroSky style: the falling-fare chart on the
 * Fares page. Decorative, so hidden from assistive technology (the text
 * beside it says the same), and it contains no figures, so it can never state
 * anything untrue.
 */

/** One vehicle at four moments: as seats fill, the bar for each rider's fare gets shorter. No amounts. */
export function FareFallsArt({ className }: { className?: string }) {
  const steps = [1, 2, 3, 4];
  return (
    <figure className={cn("rounded-[28px] border border-(--border) bg-(--surface-raised) p-6 sm:p-8", className)}>
      <svg viewBox="0 0 520 260" aria-hidden className="block h-auto w-full">
        <line x1="20" y1="200" x2="500" y2="200" stroke="var(--border)" strokeWidth="3" />
        {steps.map((filled, i) => {
          const x = 40 + i * 120;
          const bar = 150 / (1 + i * 0.75);
          return (
            <g key={filled}>
              <rect
                x={x + 18}
                y={200 - bar}
                width="44"
                height={bar}
                rx="10"
                fill="var(--line)"
                opacity={1 - i * 0.12}
              />
              {/* Four seats per vehicle; the filled ones are booked. */}
              {[0, 1, 2, 3].map((s) => (
                <rect
                  key={s}
                  x={x + 4 + s * 18}
                  y="218"
                  width="14"
                  height="14"
                  rx="4"
                  fill={s < filled ? "var(--line)" : "var(--surface-raised)"}
                  stroke="var(--line)"
                  strokeWidth="2.5"
                />
              ))}
            </g>
          );
        })}
      </svg>
      <figcaption className="mt-4 text-[15px] text-(--muted)">
        The more seats that are already booked, the lower the fare you are quoted.
      </figcaption>
    </figure>
  );
}
