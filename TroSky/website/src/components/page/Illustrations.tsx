import { cn } from "@/lib/cn";

/**
 * Original illustrations in the TroSky style: the route line and the seat
 * map. Decorative, so hidden from assistive technology (the text beside them
 * says the same), and they contain no figures, so they can never state
 * anything untrue.
 */

const SEATS = [
  // [row, col, state]: "taken" by another rider, "yours", or free.
  [0, 0, "taken"],
  [0, 1, "free"],
  [0, 3, "taken"],
  [1, 0, "free"],
  [1, 1, "taken"],
  [1, 3, "yours"],
  [2, 0, "taken"],
  [2, 1, "free"],
  [2, 3, "free"],
  [3, 0, "free"],
  [3, 1, "taken"],
  [3, 3, "taken"],
] as const;

/** A minibus from above: some seats taken, one gold seat that is yours, on the route line. */
export function SeatMapArt({ className }: { className?: string }) {
  return (
    <div
      data-placeholder="hero-image"
      aria-hidden
      className={cn(
        "relative aspect-6/5 w-full overflow-hidden rounded-4xl border border-(--border) bg-(--surface)",
        className,
      )}
    >
      <svg viewBox="0 0 480 400" className="absolute inset-0 size-full">
        {/* The route line runs under the vehicle, stop to stop. */}
        <path
          d="M-10 330 C 120 330, 150 250, 240 250 S 380 320, 490 300"
          fill="none"
          stroke="var(--line)"
          strokeWidth="8"
          strokeLinecap="round"
        />
        {[
          [40, 330],
          [240, 250],
          [440, 304],
        ].map(([x, y]) => (
          <circle key={x} cx={x} cy={y} r="12" fill="var(--surface-raised)" stroke="var(--line)" strokeWidth="6" />
        ))}
        {/* Vehicle body */}
        <g transform="translate(150 28)">
          <rect width="180" height="250" rx="40" fill="var(--surface-raised)" stroke="var(--heading)" strokeWidth="5" />
          <rect x="22" y="14" width="136" height="26" rx="12" fill="var(--border)" />
          {/* Driver's seat */}
          <rect x="112" y="52" width="40" height="34" rx="10" fill="var(--heading)" opacity="0.85" />
          {SEATS.map(([row, col, state]) => {
            const x = 24 + col * 34;
            const y = 102 + row * 36;
            const fill = state === "yours" ? "#F4B333" : state === "taken" ? "var(--line)" : "var(--surface-raised)";
            return (
              <rect
                key={`${row}-${col}`}
                x={x}
                y={y}
                width="28"
                height="28"
                rx="8"
                fill={fill}
                stroke={state === "yours" ? "#0D1F35" : "var(--line)"}
                strokeWidth={state === "yours" ? 4 : 3}
              />
            );
          })}
        </g>
      </svg>
    </div>
  );
}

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
        The more seats already booked, the lower the fare you are quoted.
      </figcaption>
    </figure>
  );
}
