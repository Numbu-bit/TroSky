import Image from "next/image";
import Link from "next/link";
import { SectionHeading } from "@/components/sections/SectionHeading";
import type { Picture } from "@/content/pictures";

export type Tile = { title: string; body: string; href: string; picture: Picture; position?: string };

/**
 * What you can do with TroSky: one tile for each thing, with a sentence, a
 * picture and the page that explains it. Phones show the picture and the title
 * only, two in a row. The pictures repeat the titles, so they have no alt text.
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
            className="group relative flex flex-col overflow-hidden rounded-2xl border border-(--border) bg-(--surface) transition-colors duration-150 hover:border-emerald sm:min-h-48 sm:flex-row"
          >
            <div className="order-last flex min-w-0 flex-1 flex-col items-start p-4 sm:order-none sm:p-5">
              <h3 className="text-[15px] leading-snug font-semibold text-(--heading) sm:text-lg">
                {/* The link covers the whole tile. */}
                <Link href={t.href} className="after:absolute after:inset-0">
                  {t.title}
                </Link>
              </h3>
              <p className="mt-1.5 hidden text-[15px] leading-6 text-(--muted) sm:block">{t.body}</p>
              <p aria-hidden className="mt-auto hidden pt-5 sm:block">
                <span className="inline-flex h-9 items-center rounded-full border border-(--border) bg-(--surface-raised) px-4 text-sm font-semibold text-(--heading) transition-colors duration-150 group-hover:border-route group-hover:bg-route group-hover:text-white">
                  Details
                </span>
              </p>
            </div>
            <div className="relative aspect-3/2 w-full shrink-0 bg-(--surface-raised) sm:aspect-auto sm:w-[36%]">
              <Image
                src={t.picture.src}
                alt=""
                fill
                // Wider than the box: it is tall, so a wide photo fills it by its height.
                sizes="(min-width: 640px) 500px, 60vw"
                placeholder="blur"
                className="object-cover"
                style={{ objectPosition: t.position }}
              />
            </div>
          </li>
        ))}
      </ul>
    </section>
  );
}
