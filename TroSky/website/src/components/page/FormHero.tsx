import Image from "next/image";
import type { ReactNode } from "react";
import type { Picture } from "@/content/pictures";
import { cn } from "@/lib/cn";

/**
 * The top of a sign-up page as a split screen: a real photo with the heading on
 * the left, the form on the right, in one card. Below desktop width the photo
 * runs edge to edge with the form's own card under it, so the breadcrumbs and
 * the heading start on the logo's left edge like every other page (e2e "one
 * left edge").
 *
 * The photo fills the top and fades into solid navy, where the heading sits,
 * so the words keep their contrast whatever the photo shows, in either theme.
 * On desktop the heading is sticky to the bottom of the window: the forms are
 * taller than most screens, and it would otherwise start below the fold. That
 * is why the card clips (overflow-clip) and does not hide its overflow, which
 * would switch sticky off.
 */
export function FormHero({
  picture,
  position = "center",
  above,
  title,
  lead,
  form,
}: {
  picture: Picture;
  /** CSS object-position: which part of the photo stays in view. */
  position?: string;
  /** Shown above the card, e.g. <Breadcrumbs />. */
  above?: ReactNode;
  title: string;
  lead: string;
  /** The form. None: the photo and the heading take the whole card. */
  form?: ReactNode;
}) {
  return (
    <section
      aria-labelledby="page-title"
      className="mx-auto max-w-300 pt-[calc(var(--nav-h)+1.25rem)] pb-16 lg:px-8 lg:pt-[calc(var(--nav-h)+1.75rem)] lg:pb-24"
    >
      {above && <div className="mb-5 px-5 sm:px-8 lg:mb-6 lg:px-0">{above}</div>}
      <div
        className={cn(
          "grid lg:overflow-clip lg:rounded-4xl lg:border lg:border-(--border) lg:bg-(--surface) lg:shadow-(--shadow-card)",
          form && "lg:grid-cols-2",
        )}
      >
        <div className="relative isolate flex min-w-0 flex-col justify-end bg-night lg:min-h-140">
          <div className="absolute inset-x-0 top-0 -z-10 h-72 sm:h-112 lg:h-[clamp(20rem,100svh-14rem,42rem)] lg:max-h-4/5">
            <Image
              src={picture.src}
              alt={picture.alt}
              fill
              preload
              sizes="(min-width: 1024px) 64rem, 100vw"
              placeholder="blur"
              className="object-cover"
              data-placeholder="photo"
              style={{ objectPosition: position }}
            />
            <div aria-hidden className="absolute inset-x-0 bottom-0 h-1/2 bg-linear-to-t from-night to-night/0" />
          </div>
          <div className="px-5 pt-60 pb-8 sm:px-8 sm:pt-96 lg:sticky lg:bottom-0 lg:bg-linear-to-t lg:from-night lg:from-55% lg:via-night/85 lg:via-75% lg:to-night/0 lg:px-10 lg:pt-28 lg:pb-10">
            <h1 id="page-title" className="type-h1 max-w-[18ch] text-white lg:text-[clamp(3rem,4.4vw,4rem)]">
              {title}
            </h1>
            <p className="type-lead mt-5 max-w-[46ch] text-white/85">{lead}</p>
          </div>
        </div>
        {form && (
          <div className="min-w-0 px-5 pt-6 sm:px-8 lg:p-10 lg:*:rounded-none lg:*:border-0 lg:*:bg-transparent lg:*:p-0">
            {form}
          </div>
        )}
      </div>
    </section>
  );
}
