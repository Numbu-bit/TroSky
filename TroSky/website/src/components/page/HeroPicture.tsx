import Image from "next/image";
import type { Picture } from "@/content/pictures";
import { cn } from "@/lib/cn";

/** Hero column is at most about half of the 1200 px page. */
const HERO_SIZES = "(min-width: 1024px) 560px, 100vw";

/** A real photograph, filling the hero's picture box (or another box further down). */
export function HeroPhoto({
  picture,
  position = "center",
  priority = true,
  className,
}: {
  picture: Picture;
  /** CSS object-position: which part stays in view when the box crops. */
  position?: string;
  /** Load at once: true in a hero, false further down the page. */
  priority?: boolean;
  className?: string;
}) {
  return (
    <div
      className={cn(
        "relative aspect-6/5 w-full overflow-hidden rounded-4xl border border-(--border) bg-(--surface)",
        className,
      )}
    >
      <Image
        src={picture.src}
        alt={picture.alt}
        fill
        priority={priority}
        sizes={HERO_SIZES}
        placeholder="blur"
        className="object-cover"
        style={{ objectPosition: position }}
      />
    </div>
  );
}

/**
 * A screen of the real TroSky app in a phone, rising from the bottom of the
 * hero's picture box: the top of the screen shows, the rest is cut off.
 */
export function AppScreen({
  picture,
  caption,
  className,
}: {
  picture: Picture;
  /** Shown under the box, e.g. that the fares in it are examples. */
  caption?: string;
  className?: string;
}) {
  return (
    <figure className={cn("w-full", className)}>
      <div className="relative aspect-6/5 w-full overflow-hidden rounded-4xl border border-(--border) bg-(--surface)">
        <div className="absolute top-[7%] left-1/2 w-[56%] max-w-[320px] -translate-x-1/2 rounded-[2.6rem] bg-navy p-[3%] shadow-(--shadow-card) dark:bg-black">
          <Image
            src={picture.src}
            alt={picture.alt}
            priority
            sizes="(min-width: 1024px) 320px, 56vw"
            placeholder="blur"
            className="block h-auto w-full rounded-[2.1rem]"
          />
        </div>
      </div>
      {caption && <figcaption className="mt-3 text-[14px] text-(--muted)">{caption}</figcaption>}
    </figure>
  );
}
