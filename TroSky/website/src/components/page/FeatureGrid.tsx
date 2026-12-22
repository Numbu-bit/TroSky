import type { LucideIcon } from "lucide-react";
import { Check, Minus, X } from "lucide-react";
import type { ReactNode } from "react";
import { SectionHeading } from "@/components/sections/SectionHeading";
import { cn } from "@/lib/cn";

export type Feature = { icon?: LucideIcon; title: string; body: string };

/** Page template, part 5: a detail section of titled points from the content doc. */
export function FeatureGrid({
  id,
  title,
  intro,
  items,
  columns = 3,
  after,
  className,
}: {
  id: string;
  title: string;
  intro?: string;
  items: Feature[];
  columns?: 2 | 3;
  /** A closing sentence under the grid. */
  after?: ReactNode;
  className?: string;
}) {
  return (
    <section
      id={id}
      aria-labelledby={`${id}-title`}
      className={cn("mx-auto max-w-300 scroll-mt-24 px-5 py-20 sm:px-8 lg:py-24", className)}
    >
      <SectionHeading id={`${id}-title`} title={title} intro={intro} />
      <ul className={cn("mt-12 grid gap-x-10 gap-y-10 sm:grid-cols-2", columns === 3 && "lg:grid-cols-3")}>
        {items.map((f) => (
          <li key={f.title}>
            {f.icon && <f.icon className="mb-4 size-7 text-route dark:text-emerald" strokeWidth={1.75} aria-hidden />}
            <h3 className="text-xl font-semibold tracking-[-0.01em] text-(--heading)">{f.title}</h3>
            <p className="mt-2 max-w-[48ch] text-[16px] leading-7 text-(--muted)">{f.body}</p>
          </li>
        ))}
      </ul>
      {after && <div className="mt-10 max-w-[65ch] text-[17px] leading-7 text-(--text)">{after}</div>}
    </section>
  );
}

/** Points grouped in columns, e.g. before, during and after a trip. */
export function PhaseColumns({
  id,
  title,
  intro,
  columns,
}: {
  id: string;
  title: string;
  intro?: string;
  columns: { id: string; title: string; items: Feature[] }[];
}) {
  return (
    <section id={id} aria-labelledby={`${id}-title`} className="scroll-mt-24 bg-(--surface) py-20 lg:py-28">
      <div className="mx-auto max-w-300 px-5 sm:px-8">
        <SectionHeading id={`${id}-title`} title={title} intro={intro} />
        <div className="mt-12 grid gap-6 lg:grid-cols-3">
          {columns.map((c) => (
            <div key={c.id} className="rounded-[28px] border border-(--border) bg-(--surface-raised) p-7 sm:p-8">
              <section aria-labelledby={`${c.id}-title`}>
                <h3 id={`${c.id}-title`} className="type-h3 text-(--heading)">
                  {c.title}
                </h3>
                <ul className="mt-6 grid gap-5">
                  {c.items.map((f) => (
                    <li key={f.title} className="flex gap-3">
                      <span aria-hidden className="mt-2 size-2.5 shrink-0 rounded-full bg-(--line)" />
                      <span>
                        <span className="block font-semibold text-(--heading)">{f.title}</span>
                        <span className="mt-1 block text-[16px] leading-7 text-(--muted)">{f.body}</span>
                      </span>
                    </li>
                  ))}
                </ul>
              </section>
            </div>
          ))}
        </div>
      </div>
    </section>
  );
}

const marks = {
  check: { icon: Check, colour: "text-route dark:text-emerald" },
  cross: { icon: X, colour: "text-danger" },
  dash: { icon: Minus, colour: "text-(--muted)" },
};
export type Mark = keyof typeof marks;

/** A plain list of short items: ticked, or with a cross (things not to do) or a dash (neither good nor bad). */
export function CheckList({
  items,
  mark = "check",
  className,
}: {
  items: readonly string[];
  mark?: Mark;
  className?: string;
}) {
  const { icon: Icon, colour } = marks[mark];
  return (
    <ul className={cn("grid gap-3", className)}>
      {items.map((t) => (
        <li key={t} className="flex gap-3 text-[16px] leading-7 text-(--text)">
          <Icon className={cn("mt-1 size-5 shrink-0", colour)} aria-hidden />
          {t}
        </li>
      ))}
    </ul>
  );
}
