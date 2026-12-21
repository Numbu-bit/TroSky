import { ArrowRight, type LucideIcon } from "lucide-react";
import Link from "next/link";
import { SectionHeading } from "@/components/sections/SectionHeading";

export type Tile = { title: string; body: string; href: string; icon: LucideIcon };

/**
 * What you can do with TroSky: one card for each thing, with an icon, a
 * sentence and the page that explains it. No pictures: the cards are read,
 * not looked at. Phones show the icon and the title only, two in a row.
 */
export function ExploreTiles({ id, title, tiles }: { id: string; title: string; tiles: Tile[] }) {
  return (
    <section
      id={id}
      aria-labelledby={`${id}-title`}
      className="mx-auto max-w-300 px-5 pt-8 pb-16 sm:px-8 lg:pt-10 lg:pb-20"
    >
      <SectionHeading id={`${id}-title`} title={title} />
      <ul className="mt-10 grid grid-cols-2 gap-3 sm:gap-4 lg:grid-cols-3">
        {tiles.map((t) => (
          <li
            key={t.title}
            className="group relative flex flex-col items-start rounded-2xl border border-(--border) bg-(--surface) p-4 transition-colors duration-150 hover:border-emerald sm:p-6"
          >
            <span className="grid size-10 shrink-0 place-items-center rounded-xl bg-emerald/12 text-route sm:size-11 dark:text-emerald">
              <t.icon className="size-5 sm:size-5.5" strokeWidth={1.75} aria-hidden />
            </span>
            <h3 className="mt-4 text-[15px] leading-snug font-semibold text-(--heading) sm:mt-5 sm:text-lg">
              {/* The link covers the whole card. */}
              <Link href={t.href} className="after:absolute after:inset-0 after:rounded-2xl">
                {t.title}
              </Link>
            </h3>
            <p className="mt-1.5 hidden text-[15px] leading-6 text-(--muted) sm:block">{t.body}</p>
            <p
              aria-hidden
              className="mt-auto hidden items-center gap-1.5 pt-5 text-sm font-semibold text-route sm:inline-flex dark:text-emerald"
            >
              Details
              <ArrowRight className="size-4 transition-transform duration-150 group-hover:translate-x-0.5" />
            </p>
          </li>
        ))}
      </ul>
    </section>
  );
}
