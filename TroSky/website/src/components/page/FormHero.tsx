import type { LucideIcon } from "lucide-react";
import Image from "next/image";
import type { ReactNode } from "react";
import type { Picture } from "@/content/pictures";
import { cn } from "@/lib/cn";

/**
 * The top of a sign-up page as a split screen, in one card: a real photo on the
 * left with a label at its top and the heading at its bottom, the form on the
 * right. Below desktop width the photo runs edge to edge with the form's own
 * card under it, so the breadcrumbs and the heading start on the logo's left
 * edge like every other page (e2e "one left edge").
 *
 * On desktop the photo fills its half and stays in view while the visitor
 * fills in the form, which is taller than most screens: it is as tall as the
 * first screen leaves room for, so the heading at its bottom is in view on a
 * short laptop too (e2e), and sticky below the header. The card clips
 * (overflow-clip) and does not hide its overflow, which would switch sticky
 * off. Under the heading the photo turns into solid navy, so the words keep
 * their contrast whatever the photo shows, in either theme.
 */
export function FormHero({
  picture,
  position = "center",
  above,
  label,
  title,
  lead,
  form,
  after,
}: {
  picture: Picture;
  /** CSS object-position: which part of the photo stays in view. */
  position?: string;
  /** Shown above the card, e.g. <Breadcrumbs />. */
  above?: ReactNode;
  /** A short label on the photo, e.g. "TroSky for drivers". */
  label?: { icon: LucideIcon; text: string };
  title: string;
  lead: string;
  /** The form. None: the photo and the heading take the whole card. */
  form?: ReactNode;
  /** Under the form, e.g. <FormAlternatives />. */
  after?: ReactNode;
}) {
  const Icon = label?.icon;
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
        <div className="min-w-0 bg-night">
          <div className="relative isolate flex flex-col justify-end lg:sticky lg:top-[calc(var(--nav-h-scrolled)+1rem)] lg:h-[calc(100svh-var(--nav-h)-5.5rem)] lg:max-h-full lg:min-h-104">
            <div className="absolute inset-x-0 top-0 -z-10 h-72 sm:h-112 lg:inset-y-0 lg:h-auto">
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
              <div
                aria-hidden
                className="absolute inset-x-0 bottom-0 h-1/2 bg-linear-to-t from-night to-night/0 lg:h-3/4 lg:from-night lg:from-35% lg:via-night/75 lg:via-65%"
              />
            </div>
            {label && Icon && (
              <p className="absolute top-5 left-5 inline-flex items-center gap-2 rounded-full bg-night/70 py-1.5 pr-4 pl-3 text-sm font-semibold text-white ring-1 ring-white/20 backdrop-blur-sm sm:left-8 lg:top-8 lg:left-10">
                <Icon className="size-4 text-gold" aria-hidden />
                {label.text}
              </p>
            )}
            <div className="px-5 pt-60 pb-8 sm:px-8 sm:pt-96 lg:px-10 lg:pt-28 lg:pb-10">
              <h1 id="page-title" className="type-h1 max-w-[18ch] text-white lg:text-[clamp(3rem,4.4vw,4rem)]">
                {title}
              </h1>
              <p className="type-lead mt-5 max-w-[46ch] text-white/85">{lead}</p>
            </div>
          </div>
        </div>
        {form && (
          <div className="min-w-0 px-5 pt-6 sm:px-8 lg:p-10 xl:px-14 lg:*:rounded-none lg:*:border-0 lg:*:bg-transparent lg:*:p-0">
            {form}
            {after}
          </div>
        )}
      </div>
    </section>
  );
}
