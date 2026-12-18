import type { ReactNode } from "react";
import { ButtonLink } from "@/components/ui/Button";
import { cn } from "@/lib/cn";

export type HeroAction = { label: string; href: string };

type Props = {
  /** Optional small label above the H1. */
  eyebrow?: string;
  title: string;
  /** One sentence. */
  lead: string;
  /** One or two pills: the first is filled, the second outlined. */
  actions?: [HeroAction] | [HeroAction, HeroAction];
  /** Hero image or illustration. */
  art?: ReactNode;
  /** Shown above the eyebrow, e.g. <Breadcrumbs />. */
  above?: ReactNode;
  /** Extra content under the actions, e.g. a search box. */
  children?: ReactNode;
};

/** Page template, parts 1 and 2: H1, one sentence, one or two pills, then the hero illustration. */
export function PageHero({ eyebrow, title, lead, actions, art, above, children }: Props) {
  return (
    <section aria-labelledby="page-title" className="relative overflow-hidden pt-[calc(var(--nav-h)+32px)]">
      <div
        className={cn(
          "mx-auto grid max-w-300 items-center gap-12 px-5 pb-16 sm:px-8 lg:pb-24",
          art && "lg:grid-cols-[1.15fr_1fr]",
        )}
      >
        <div className="min-w-0">
          {above && <div className="mb-6">{above}</div>}
          {eyebrow && <p className="eyebrow mb-4 text-route dark:text-emerald">{eyebrow}</p>}
          <h1 id="page-title" className="type-h1 max-w-[18ch] text-(--heading)">
            {title}
          </h1>
          <p className="type-lead mt-6 max-w-[52ch] text-(--muted)">{lead}</p>
          {actions && (
            <div className="mt-9 flex flex-wrap gap-3">
              <ButtonLink href={actions[0].href} size="lg">
                {actions[0].label}
              </ButtonLink>
              {actions[1] && (
                <ButtonLink href={actions[1].href} size="lg" variant="secondary">
                  {actions[1].label}
                </ButtonLink>
              )}
            </div>
          )}
          {children}
        </div>
        {art && <div className="min-w-0">{art}</div>}
      </div>
    </section>
  );
}
