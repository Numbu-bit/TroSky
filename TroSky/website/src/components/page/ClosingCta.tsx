import type { ReactNode } from "react";
import { ButtonLink } from "@/components/ui/Button";
import { cn } from "@/lib/cn";

/**
 * Page template, last part: the closing call to action. Either one action
 * (e.g. get the app) or, as children, a form. `art` (e.g. <AppPhones />)
 * sits beside the text on wide screens and under it on phones, running off
 * the box's lower edge.
 */
export function ClosingCta({
  id = "get-started",
  title,
  body,
  action,
  art,
  children,
}: {
  id?: string;
  title: string;
  body: string;
  action?: { label: string; href: string };
  art?: ReactNode;
  children?: ReactNode;
}) {
  const headingId = `${id}-title`;
  return (
    <section id={id} aria-labelledby={headingId} className="mx-auto max-w-300 px-5 pb-24 sm:px-8 lg:pb-32">
      <div className="relative overflow-hidden rounded-4xl bg-route px-7 py-14 text-white sm:px-14 lg:py-20">
        <svg
          aria-hidden
          viewBox="0 0 600 200"
          className="pointer-events-none absolute -right-10 bottom-0 w-155 max-w-none opacity-25"
        >
          <path
            d="M0 170 C 140 170, 170 60, 300 60 S 470 140, 620 40"
            fill="none"
            stroke="#fff"
            strokeWidth="6"
            strokeLinecap="round"
          />
          {[
            [0, 170],
            [160, 130],
            [300, 60],
            [450, 105],
            [600, 48],
          ].map(([x, y]) => (
            <circle key={x} cx={x} cy={y} r="11" fill="#0B7E57" stroke="#fff" strokeWidth="6" />
          ))}
        </svg>
        <div className={cn("relative", art && "grid gap-12 lg:grid-cols-[1.1fr_1fr] lg:items-center")}>
          <div className="min-w-0">
            <div className="max-w-xl">
              <h2 id={headingId} className="type-h2">
                {title}
              </h2>
              <p className="type-lead mt-4 text-white">{body}</p>
              {action && (
                <div className="mt-9">
                  <ButtonLink href={action.href} variant="inverse" size="lg">
                    {action.label}
                  </ButtonLink>
                </div>
              )}
            </div>
            {children && <div className="mt-10">{children}</div>}
          </div>
          {art && <div className="-mb-24 min-w-0 lg:-mb-32">{art}</div>}
        </div>
      </div>
    </section>
  );
}
