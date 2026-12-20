import Image from "next/image";
import type { Picture } from "@/content/pictures";
import { cn } from "@/lib/cn";
import { ButtonLink } from "@/components/ui/Button";

/**
 * The home page's hero pictures: two staggered columns of photos and app
 * screens in one square box that crops the ends, with a question and a button
 * over the lower edge. The top picture of each column loads at once.
 */
export function PhotoCollage({
  columns,
  question,
  action,
}: {
  columns: [Picture[], Picture[]];
  question: string;
  action: { label: string; href: string };
}) {
  return (
    <figure className="relative mx-auto aspect-square w-full max-w-130 overflow-hidden rounded-3xl lg:mr-0">
      <div className="grid grid-cols-2 gap-3">
        {columns.map((pictures, column) => (
          <div key={column} className={cn("grid content-start gap-3", column === 0 && "pt-8")}>
            {pictures.map((p, i) => (
              <div
                key={p.alt}
                className="relative aspect-4/3 overflow-hidden rounded-xl border border-(--border) bg-(--surface)"
              >
                <Image
                  src={p.src}
                  alt={p.alt}
                  fill
                  preload={i === 0}
                  sizes="(min-width: 560px) 254px, 45vw"
                  placeholder="blur"
                  className="object-cover"
                />
              </div>
            ))}
          </div>
        ))}
      </div>
      <figcaption className="absolute inset-x-3 bottom-3 flex items-center justify-between gap-3 rounded-2xl bg-navy p-3 pl-5 text-white dark:bg-(--surface-raised)">
        <span className="font-semibold">{question}</span>
        <ButtonLink href={action.href} variant="inverse">
          {action.label}
        </ButtonLink>
      </figcaption>
    </figure>
  );
}
