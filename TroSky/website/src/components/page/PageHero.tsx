import type { CSSProperties, ReactNode } from "react";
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

/**
 * Page template, parts 1 and 2: H1, one sentence, one or two pills, then the
 * hero illustration. On opening they rise into place one after another
 * (.rise in globals.css). The heading only moves, so it can be read from the
 * first frame; CSS alone does it, so nothing waits for JavaScript.
 */
export function PageHero({ eyebrow, title, lead, actions, art, above, children }: Props) {
  const parts = [eyebrow && "eyebrow", "title", "lead", (actions || children) && "actions", art && "art"].filter(
    Boolean,
  );
  /** The part's place in the order, counting only the parts this page has. */
  const rise = (part: string) => ({ "--rise": parts.indexOf(part) }) as CSSProperties;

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
          {eyebrow && (
            <p className="rise-fade eyebrow mb-4 text-route dark:text-emerald" style={rise("eyebrow")}>
              {eyebrow}
            </p>
          )}
          <h1 id="page-title" className="rise type-h1 max-w-[18ch] text-(--heading)" style={rise("title")}>
            {title}
          </h1>
          <p className="rise-fade type-lead mt-6 max-w-[52ch] text-(--muted)" style={rise("lead")}>
            {lead}
          </p>
          {actions && (
            <div className="rise-fade mt-9 flex flex-wrap gap-3" style={rise("actions")}>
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
          {children && (
            <div className="rise-fade" style={rise("actions")}>
              {children}
            </div>
          )}
        </div>
        {art && (
          <div className="rise-fade min-w-0" style={rise("art")}>
            {art}
          </div>
        )}
      </div>
    </section>
  );
}
