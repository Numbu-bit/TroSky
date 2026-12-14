import { cn } from "@/lib/cn";

export type LineStop = { name: string; detail?: string; aside?: string; emphasis?: "start" | "end" | "current" };

/**
 * The TroSky route line: stops as dots on a single continuous line, like a
 * transit map. Used vertically on route pages and the hero.
 */
export function RouteLine({
  stops,
  className,
  dense = false,
}: {
  stops: LineStop[];
  className?: string;
  dense?: boolean;
}) {
  return (
    <ol className={cn("relative", className)}>
      {stops.map((stop, i) => {
        const last = i === stops.length - 1;
        const ends = stop.emphasis === "start" || stop.emphasis === "end";
        return (
          <li key={`${stop.name}-${i}`} className={cn("relative flex gap-4", dense ? "pb-4" : "pb-6", last && "pb-0")}>
            {!last && (
              <span aria-hidden className="absolute left-2.25 top-5 bottom-0 w-0.75 rounded-full bg-(--line)" />
            )}
            <span
              aria-hidden
              className={cn(
                "relative z-10 mt-0.5 grid size-5.25 shrink-0 place-items-center rounded-full border-[3px] border-(--line) bg-(--surface-raised)",
                ends && "bg-(--line)",
                stop.emphasis === "current" && "border-gold bg-gold",
              )}
            >
              {ends && <span className="size-1.75 rounded-full bg-white" />}
            </span>
            <span className="flex min-w-0 flex-1 items-baseline justify-between gap-3">
              <span className="min-w-0">
                <span className={cn("block wrap-break-word text-(--heading)", ends ? "font-semibold" : "font-medium")}>
                  {stop.name}
                </span>
                {stop.detail && <span className="block text-sm text-(--muted)">{stop.detail}</span>}
              </span>
              {stop.aside && <span className="tabular shrink-0 text-sm font-medium text-(--muted)">{stop.aside}</span>}
            </span>
          </li>
        );
      })}
    </ol>
  );
}

/** Compact horizontal line for route cards: origin, a run of stop ticks, destination. */
export function MiniLine({ stopCount }: { stopCount: number }) {
  const middle = Math.max(0, Math.min(stopCount - 2, 6));
  return (
    <div aria-hidden className="relative flex h-3 items-center">
      <span className="absolute inset-x-1.5 h-0.75 rounded-full bg-(--line)" />
      <span className="relative size-3 rounded-full bg-(--line) ring-[3px] ring-(--surface-raised)" />
      <span className="relative flex flex-1 justify-evenly">
        {Array.from({ length: middle }, (_, i) => (
          <span key={i} className="size-1.75 rounded-full border-2 border-(--line) bg-(--surface-raised)" />
        ))}
      </span>
      <span className="relative size-3 rounded-full bg-(--line) ring-[3px] ring-(--surface-raised)" />
    </div>
  );
}
