import type { LucideIcon } from "lucide-react";
import type { ReactNode } from "react";
import { SpotlightGroup } from "@/components/motion/SpotlightGroup";
import { SectionHeading } from "@/components/sections/SectionHeading";
import { cn } from "@/lib/cn";

export type Benefit = { icon: LucideIcon; title: string; body: string };

/**
 * Page template, part 3: reason cards, with the dark-mode cursor spotlight.
 * Three on most pages; the driver page has five, and the About page two.
 */
export function BenefitCards({
  id,
  title,
  intro,
  items,
  after,
  className,
}: {
  id: string;
  title: string;
  intro?: string;
  items: Benefit[];
  /** Shown under the cards, e.g. links. */
  after?: ReactNode;
  className?: string;
}) {
  const five = items.length > 3;
  return (
    <section
      id={id}
      aria-labelledby={`${id}-title`}
      className={cn("mx-auto max-w-300 scroll-mt-24 px-5 py-20 sm:px-8 lg:py-28", className)}
    >
      <SectionHeading id={`${id}-title`} title={title} intro={intro} />
      <SpotlightGroup
        className={cn(
          "mt-12 grid gap-4",
          items.length === 2 ? "md:grid-cols-2" : "md:grid-cols-3",
          five && "lg:grid-cols-6",
        )}
      >
        {items.map((b, i) => (
          <div key={b.title} className={cn(five && (i < 3 ? "lg:col-span-2" : "lg:col-span-3"))}>
            <article className="spotlight h-full rounded-[28px] border border-(--border) bg-(--surface) p-8 transition-shadow duration-200 hover:shadow-(--shadow-card)">
              <span className="grid size-12 place-items-center rounded-2xl bg-emerald/12 text-route dark:text-emerald">
                <b.icon className="size-6" strokeWidth={1.75} aria-hidden />
              </span>
              <h3 className="type-h3 mt-8 text-(--heading)">{b.title}</h3>
              <p className="mt-3 text-[16px] leading-7 text-(--muted)">{b.body}</p>
            </article>
          </div>
        ))}
      </SpotlightGroup>
      {after}
    </section>
  );
}
