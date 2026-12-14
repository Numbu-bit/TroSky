import type { ReactNode } from "react";
import { Magnetic } from "@/components/motion/Magnetic";
import { ButtonLink } from "@/components/ui/Button";
import { cn } from "@/lib/cn";

export type HeroAction = { label: string; href: string };

type Props = {
  /** Optional small label above the H1. */
  eyebrow?: string;
  title: string;
  /** One sentence. */
  lead: string;
  /** One or two pills: the first is filled and magnetic, the second outlined. */
  actions?: [HeroAction] | [HeroAction, HeroAction];
  /** Hero image or illustration. */
  art?: ReactNode;
  /** Shown above the eyebrow, e.g. <Breadcrumbs />. */
  above?: ReactNode;
  /** Extra content under the actions, e.g. a search box. */
  children?: ReactNode;
};

const rise = (ms: number) => ({ "--rise-delay": `${ms}ms` }) as React.CSSProperties;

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
          {eyebrow && <p className="eyebrow hero-rise mb-4 text-route dark:text-emerald">{eyebrow}</p>}
          <h1 id="page-title" className="type-h1 hero-rise-text max-w-[18ch] text-(--heading)" style={rise(60)}>
            {title}
          </h1>
          <p className="type-lead hero-rise-text mt-6 max-w-[52ch] text-(--muted)" style={rise(140)}>
            {lead}
          </p>
          {actions && (
            <div className="hero-rise mt-9 flex flex-wrap gap-3" style={rise(220)}>
              <Magnetic>
                <ButtonLink href={actions[0].href} size="lg">
                  {actions[0].label}
                </ButtonLink>
              </Magnetic>
              {actions[1] && (
                <ButtonLink href={actions[1].href} size="lg" variant="secondary">
                  {actions[1].label}
                </ButtonLink>
              )}
            </div>
          )}
          {children}
        </div>
        {art && (
          <div className="hero-rise min-w-0" style={rise(260)}>
            {art}
          </div>
        )}
      </div>
    </section>
  );
}
