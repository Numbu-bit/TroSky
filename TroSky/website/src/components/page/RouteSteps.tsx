import Link from "next/link";
import type { ReactNode } from "react";
import { SectionHeading } from "@/components/sections/SectionHeading";
import { cn } from "@/lib/cn";

export type RouteStep = { id?: string; title: string; body: string };

/**
 * Page template, part 4: numbered steps drawn as the TroSky route line, each
 * step a stop. Only for things that really happen in this order. `aside`
 * (e.g. <AppTour />) stands beside the steps, and below them on phones.
 */
export function RouteSteps({
  id,
  title,
  intro,
  steps,
  note,
  aside,
  className,
}: {
  id: string;
  title: string;
  intro?: string;
  steps: RouteStep[];
  /** A small line under the steps. */
  note?: string;
  aside?: ReactNode;
  className?: string;
}) {
  return (
    <section
      id={id}
      aria-labelledby={`${id}-title`}
      className={cn("scroll-mt-24 bg-(--surface) py-20 lg:py-28", className)}
    >
      <div className="mx-auto max-w-300 px-5 sm:px-8">
        <SectionHeading id={`${id}-title`} title={title} intro={intro} />
        <div
          className={cn(
            "mt-12",
            aside &&
              "grid gap-14 md:grid-cols-[minmax(0,1fr)_14rem] md:gap-10 lg:grid-cols-[minmax(0,1fr)_17rem] lg:gap-16",
          )}
        >
          <ol className="max-w-3xl">
            {steps.map((s, i) => {
              const last = i === steps.length - 1;
              return (
                <li key={s.title} id={s.id} className="relative flex scroll-mt-28 gap-5 pb-10 last:pb-0">
                  {!last && (
                    <span aria-hidden className="absolute left-5.25 top-11 bottom-0 w-0.75 rounded-full bg-(--line)" />
                  )}
                  <span
                    aria-hidden
                    className={cn(
                      "tabular relative z-10 grid size-11 shrink-0 place-items-center rounded-full border-[3px] border-(--line) text-[15px] font-bold",
                      i === 0 || last ? "bg-(--line) text-white" : "bg-(--surface-raised) text-(--heading)",
                    )}
                  >
                    {i + 1}
                  </span>
                  <div className="pt-1.5">
                    <h3 className="text-xl font-bold tracking-[-0.01em] text-(--heading)">
                      <span className="sr-only">Step {i + 1}: </span>
                      {s.title}
                    </h3>
                    <p className="mt-2 max-w-[60ch] text-[16px] leading-7 text-(--muted)">{s.body}</p>
                  </div>
                </li>
              );
            })}
          </ol>
          {aside}
        </div>
        {note && <p className="mt-10 text-[15px] text-(--muted)">{note}</p>}
      </div>
    </section>
  );
}

/**
 * The steps as a compact horizontal route line (vertical on phones), each stop
 * linking to its full explanation.
 */
export function RouteStrip({ steps, href }: { steps: Required<Pick<RouteStep, "id" | "title">>[]; href: string }) {
  return (
    <ol className="relative grid gap-4 sm:grid-cols-4 lg:grid-cols-8 lg:gap-2">
      <span
        aria-hidden
        className="absolute left-3.75 top-4 bottom-4 w-0.75 rounded-full bg-(--line) sm:hidden lg:left-4 lg:right-4 lg:top-3.75 lg:bottom-auto lg:block lg:h-0.75 lg:w-auto"
      />
      {steps.map((s, i) => (
        <li key={s.id} className="relative">
          <Link
            href={`${href}#${s.id}`}
            className="group flex items-center gap-3 rounded-2xl lg:flex-col lg:items-start lg:gap-3"
          >
            <span
              aria-hidden
              className="tabular relative z-10 grid size-8 shrink-0 place-items-center rounded-full border-[3px] border-(--line) bg-(--bg) text-[13px] font-bold text-(--heading) transition-colors duration-150 group-hover:bg-(--line) group-hover:text-white"
            >
              {i + 1}
            </span>
            <span className="text-[15px] font-semibold leading-snug text-(--heading) group-hover:text-route dark:group-hover:text-emerald">
              <span className="sr-only">Step {i + 1}: </span>
              {s.title}
            </span>
          </Link>
        </li>
      ))}
    </ol>
  );
}
