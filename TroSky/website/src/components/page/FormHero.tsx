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
        priority
        sizes="100vw"
        placeholder="blur"
        className="-z-10 object-cover"
        style={{ objectPosition: position }}
      />
      <div aria-hidden className="absolute inset-0 -z-10 bg-night/35" />
      <div
        className={cn(
          "mx-auto grid max-w-300 items-start gap-6 px-5 sm:px-8 lg:gap-8",
          form ? "lg:grid-cols-2" : "lg:grid-cols-[minmax(0,640px)]",
        )}
      >
        <div className="min-w-0 rounded-4xl bg-(--bg) p-7 shadow-(--shadow-card) sm:p-10">
          {above && <div className="mb-6">{above}</div>}
          <h1 id="page-title" className="type-h1 max-w-[18ch] text-(--heading)">
            {title}
          </h1>
          <p className="type-lead mt-6 max-w-[52ch] text-(--muted)">{lead}</p>
          {children}
        </div>
        {form && <div className="min-w-0 shadow-(--shadow-card) rounded-[28px]">{form}</div>}
      </div>
    </section>
  );
}
