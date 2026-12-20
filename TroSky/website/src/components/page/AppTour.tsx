"use client";

import { ChevronLeft, ChevronRight } from "lucide-react";
import Image from "next/image";
import { useRef, useState, type KeyboardEvent } from "react";
import type { Picture } from "@/content/pictures";
import { cn } from "@/lib/cn";

const arrow =
  "grid size-11 place-items-center rounded-full border border-(--border) text-(--heading) transition-colors duration-150 hover:border-emerald hover:text-route dark:hover:text-emerald";

/**
 * Screens of the real TroSky app in one phone, shown one at a time. It never
 * moves by itself: only the buttons, the dots and the left and right arrow
 * keys change the screen, and each change is read out ("Screen 2 of 3: Choose a
 * trip"). Without JavaScript the first screen shows and the controls are
 * hidden. The cross-fade is .app-screen in globals.css.
 */
export function AppTour({
  screens,
  note,
  className,
}: {
  screens: { title: string; picture: Picture }[];
  /** Shown under the phone, e.g. that the fares are examples. */
  note: string;
  className?: string;
}) {
  const [current, setCurrent] = useState(0);
  const dots = useRef<HTMLDivElement>(null);

  /** Shows screen `to`, going round at either end. */
  function show(to: number) {
    const next = (to + screens.length) % screens.length;
    setCurrent(next);
    // Arrow keys on a dot: the focus goes with the active dot.
    if (dots.current?.contains(document.activeElement)) (dots.current.children[next] as HTMLElement).focus();
  }

  function onKeyDown(e: KeyboardEvent) {
    const step = { ArrowLeft: -1, ArrowRight: 1 }[e.key];
    if (!step || e.altKey || e.ctrlKey || e.metaKey) return;
    e.preventDefault();
    show(current + step);
  }

  return (
    <div
      role="group"
      aria-roledescription="carousel"
      aria-label="Screens of the TroSky app"
      onKeyDown={onKeyDown}
      className={cn("mx-auto w-full max-w-68", className)}
    >
      <div className="rounded-[2.4rem] bg-navy p-2.5 shadow-(--shadow-card) dark:bg-night">
        <div className="isolate grid overflow-hidden rounded-[1.9rem]">
          {screens.map((s, i) => (
            <Image
              key={s.title}
              src={s.picture.src}
              alt={s.picture.alt}
              aria-hidden={i !== current}
              data-current={i === current}
              sizes="272px"
              placeholder="blur"
              className="app-screen col-start-1 row-start-1 block h-auto w-full"
            />
          ))}
        </div>
      </div>
      <p aria-live="polite" aria-atomic className="mt-5 text-center font-semibold text-(--heading)">
        <span className="sr-only">
          Screen {current + 1} of {screens.length}:{" "}
        </span>
        {screens[current].title}
      </p>
      <div className="js-only mt-3 flex items-center justify-between">
        <button type="button" aria-label="Previous screen" onClick={() => show(current - 1)} className={arrow}>
          <ChevronLeft className="size-5" aria-hidden />
        </button>
        <div ref={dots} className="flex">
          {screens.map((s, i) => (
            <button
              key={s.title}
              type="button"
              aria-label={`Show screen ${i + 1}: ${s.title}`}
              aria-current={i === current}
              onClick={() => show(i)}
              className="group grid h-8 min-w-8 place-items-center px-1"
            >
              <span
                className={cn(
                  "h-2.5 rounded-full transition-[width,background-color] duration-300 ease-out-soft",
                  i === current
                    ? "w-7 bg-route dark:bg-emerald"
                    : "w-2.5 bg-(--muted) group-hover:bg-route dark:group-hover:bg-emerald",
                )}
              />
            </button>
          ))}
        </div>
        <button type="button" aria-label="Next screen" onClick={() => show(current + 1)} className={arrow}>
          <ChevronRight className="size-5" aria-hidden />
        </button>
      </div>
      <p className="mt-4 text-center text-[14px] text-(--muted)">{note}</p>
    </div>
  );
}
