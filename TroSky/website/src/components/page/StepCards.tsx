"use client";

import { ChevronLeft, ChevronRight } from "lucide-react";
import Image from "next/image";
import Link from "next/link";
import { useEffect, useRef, useState, type FocusEvent, type ReactNode } from "react";
import type { Picture } from "@/content/pictures";
import { cn } from "@/lib/cn";

export type StepCard = {
  title: string;
  body: string;
  href: string;
  picture: Picture;
  /** Drawn by the server page: a function cannot be handed to a client component. */
  icon: ReactNode;
};

const arrow =
  "grid size-12 place-items-center rounded-full bg-route text-white transition-colors duration-150 hover:bg-route-dark aria-disabled:cursor-default aria-disabled:bg-(--surface) aria-disabled:text-(--muted)";

/**
 * Steps as a row of photo cards, each with a square icon tile over the photo's
 * lower left corner, that scrolls sideways: three in view on wide
 * screens, two on tablets, one on phones. It moves only when the reader swipes,
 * scrolls, tabs to a card or presses Previous or Next. Without JavaScript the
 * cards wrap onto several rows and the buttons are hidden.
 */
export function StepCards({ label, steps }: { label: string; steps: StepCard[] }) {
  const row = useRef<HTMLOListElement>(null);
  /** The cards in view, counted from 1; null until measured. */
  const [view, setView] = useState<{ from: number; to: number } | null>(null);

  useEffect(() => {
    const el = row.current;
    if (!el) return;
    const measure = () => {
      const cards = [...el.children] as HTMLElement[];
      const step = cards.length > 1 ? cards[1].offsetLeft - cards[0].offsetLeft : el.clientWidth;
      const first = Math.round(el.scrollLeft / step);
      const inView = Math.max(1, Math.round(el.clientWidth / step));
      const to = Math.min(cards.length, first + inView);
      setView((v) => (v?.from === first + 1 && v.to === to ? v : { from: first + 1, to }));
    };
    const observer = new ResizeObserver(measure);
    observer.observe(el);
    el.addEventListener("scroll", measure, { passive: true });
    return () => {
      observer.disconnect();
      el.removeEventListener("scroll", measure);
    };
  }, []);

  function move(direction: 1 | -1) {
    const el = row.current;
    if (!el) return;
    const still = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    el.scrollBy({ left: direction * el.clientWidth, behavior: still ? "instant" : "smooth" });
  }

  /** Tabbing to a card that is partly out of view brings all of it in. */
  function onFocus(e: FocusEvent<HTMLElement>) {
    const el = row.current;
    const card = e.target.closest("li");
    if (!el || !card || !e.target.matches(":focus-visible")) return;
    const box = el.getBoundingClientRect();
    const at = card.getBoundingClientRect();
    if (at.left < box.left || at.right > box.right) el.scrollTo({ left: card.offsetLeft - el.offsetLeft });
  }

  return (
    <div role="group" aria-label={label}>
      {/* The padding leaves room for the focus ring, which the scrolling box would cut off. */}
      <ol
        ref={row}
        onFocus={onFocus}
        className="step-cards -mx-1 flex snap-x snap-mandatory scroll-px-1 gap-6 overflow-x-auto p-1 lg:gap-8"
      >
        {steps.map((s, i) => (
          <li
            key={s.title}
            className="group relative w-[86%] shrink-0 snap-start sm:w-[calc((100%-1.5rem)/2)] lg:w-[calc((100%-4rem)/3)]"
          >
            <div className="relative pb-9">
              <div
                className="relative ml-12 aspect-5/3 overflow-hidden rounded-2xl border border-(--border) bg-(--surface)"
                data-placeholder="photo"
              >
                <Image
                  src={s.picture.src}
                  alt={s.picture.alt}
                  fill
                  sizes="(min-width: 1024px) 312px, (min-width: 640px) 45vw, 74vw"
                  placeholder="blur"
                  className="object-cover"
                />
              </div>
              <span
                aria-hidden
                className="absolute bottom-0 left-0 grid size-17 place-items-center rounded-lg bg-navy text-white shadow-(--shadow-card) dark:bg-white dark:text-navy sm:size-22 [&>svg]:size-8 sm:[&>svg]:size-10"
              >
                {s.icon}
              </span>
            </div>
            <h3 className="mt-5 text-xl font-semibold text-(--heading)">
              {/* The link covers the whole card. */}
              <Link
                href={s.href}
                className="group-hover:text-route after:absolute after:inset-0 dark:group-hover:text-emerald"
              >
                <span className="sr-only">Step {i + 1}: </span>
                {s.title}
              </Link>
            </h3>
            <p className="mt-2 text-[16px] leading-7 text-(--muted)">{s.body}</p>
          </li>
        ))}
      </ol>
      <div className={cn("js-only mt-8 flex items-center justify-end gap-3", !view && "invisible")}>
        <p aria-live="polite" aria-atomic className="tabular mr-2 text-[15px] font-medium text-(--heading)">
          {view && (
            <>
              <span className="sr-only">{view.from === view.to ? "Step " : "Steps "}</span>
              {view.from === view.to ? view.from : `${view.from} to ${view.to}`} of {steps.length}
            </>
          )}
        </p>
        <button
          type="button"
          aria-label="Previous steps"
          aria-disabled={view?.from === 1}
          onClick={() => move(-1)}
          className={arrow}
        >
          <ChevronLeft className="size-5" aria-hidden />
        </button>
        <button
          type="button"
          aria-label="Next steps"
          aria-disabled={view?.to === steps.length}
          onClick={() => move(1)}
          className={arrow}
        >
          <ChevronRight className="size-5" aria-hidden />
        </button>
      </div>
    </div>
  );
}
