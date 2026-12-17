import type { LucideIcon } from "lucide-react";
import { SectionHeading } from "@/components/sections/SectionHeading";
import { cn } from "@/lib/cn";

export type Benefit = { icon: LucideIcon; title: string; body: string };

/**
 * Page template, part 3: the reasons, as a plain list with a rule above each.
 * Three on most pages; the driver page has five.
 */
export function BenefitCards({
  id,
  title,
  intro,
  items,
  className,
}: {
  id: string;
  title: string;
  intro?: string;
  items: Benefit[];
  className?: string;
}) {
  return (
    <section
      id={id}
      aria-labelledby={`${id}-title`}
      className={cn("mx-auto max-w-300 scroll-mt-24 px-5 py-20 sm:px-8 lg:py-28", className)}
    >
      <SectionHeading id={`${id}-title`} title={title} intro={intro} />
      <ul className="mt-12 grid gap-x-10 gap-y-12 md:grid-cols-3">
        {items.map((b) => (
          <li key={b.title} className="border-t-2 border-(--line) pt-6">
            <b.icon className="size-7 text-route dark:text-emerald" strokeWidth={1.75} aria-hidden />
            <h3 className="type-h3 mt-5 text-(--heading)">{b.title}</h3>
            <p className="mt-3 text-[16px] leading-7 text-(--muted)">{b.body}</p>
          </li>
        ))}
      </ul>
    </section>
  );
}
