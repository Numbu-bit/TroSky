import Image from "next/image";
import type { ReactNode } from "react";
import type { Picture } from "@/content/pictures";
import { cn } from "@/lib/cn";

/**
 * The top of a sign-up page: a real photo across the whole width, with the
 * heading on a solid panel and the form on its own card in front of it. The
 * text never sits on the photo itself, so it keeps its contrast whatever the
 * photo shows, in either theme; a light navy layer only quietens the photo.
 * The photo starts below the menu bar, which is see-through at the top of the
 * page and would otherwise lose its links on a dark photo.
 */
export function FormHero({
  picture,
  position = "center",
  above,
  title,
  lead,
  children,
  form,
}: {
  picture: Picture;
  /** CSS object-position: which part of the photo stays in view. */
  position?: string;
  /** Shown above the heading, e.g. <Breadcrumbs />. */
  above?: ReactNode;
  title: string;
  lead: string;
  /** Extra content under the lead. */
  children?: ReactNode;
  /** The form, on its own card. None: the heading panel stands alone. */
  form?: ReactNode;
}) {
  return (
    <section
      aria-labelledby="page-title"
      className="relative isolate mt-(--nav-h) overflow-hidden pt-24 pb-16 lg:pt-16 lg:pb-24"
    >
      <Image
        src={picture.src}
        alt={picture.alt}
        fill
        preload
        sizes="100vw"
        placeholder="blur"
        className="-z-10 object-cover"
        data-placeholder="photo"
        style={{ objectPosition: position }}
      />
      <div aria-hidden className="absolute inset-0 -z-10 bg-night/35" />
      {/* Below desktop width the heading panel runs edge to edge with the
          site's own side spacing, so the breadcrumbs and heading start on the
          logo's left edge like every other page (e2e "one left edge"). */}
      <div
        className={cn(
          "mx-auto grid max-w-300 items-start gap-6 lg:gap-8 lg:px-8",
          form ? "lg:grid-cols-2" : "lg:grid-cols-[minmax(0,640px)]",
        )}
      >
        <div className="min-w-0 bg-(--bg) px-5 py-8 sm:px-8 lg:rounded-4xl lg:p-10 lg:shadow-(--shadow-card)">
          {above && <div className="mb-6">{above}</div>}
          <h1 id="page-title" className="type-h1 max-w-[18ch] text-(--heading)">
            {title}
          </h1>
          <p className="type-lead mt-6 max-w-[52ch] text-(--muted)">{lead}</p>
          {children}
        </div>
        {form && <div className="min-w-0 px-5 sm:px-8 lg:px-0">{form}</div>}
      </div>
    </section>
  );
}
