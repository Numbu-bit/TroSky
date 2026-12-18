import { ArrowRight } from "lucide-react";
import Link from "next/link";
import type { NetworkRoute } from "@/lib/api/client";
import { MiniLine } from "./RouteLine";

/** A published route as a card: name, ends on a small route line, stop count. No fares. */
export function RouteCard({ route }: { route: NetworkRoute }) {
  return (
    <Link
      href={`/routes/${route.slug}`}
      className="group flex h-full flex-col gap-4 rounded-3xl border border-(--border) bg-(--surface-raised) p-5 transition-colors duration-150 hover:border-emerald focus-visible:border-emerald"
    >
      <span className="flex items-start justify-between gap-3">
        <span className="text-[17px] font-semibold leading-6 text-(--heading)">{route.name}</span>
        <ArrowRight
          className="mt-0.5 size-5 shrink-0 text-route transition-transform duration-150 group-hover:translate-x-0.5 dark:text-emerald"
          aria-hidden
        />
      </span>
      <MiniLine stopCount={route.stop_count} />
      <span className="flex justify-between gap-3 text-sm text-(--muted)">
        <span className="min-w-0 wrap-break-word">{route.origin.name}</span>
        <span className="min-w-0 wrap-break-word text-right">{route.destination.name}</span>
      </span>
      <span className="text-sm font-medium text-(--text)">{route.stop_count} stops</span>
    </Link>
  );
}

/** A titled grid of route cards; renders nothing when there are none. */
export function RouteGrid({
  id,
  title,
  intro,
  routes,
  className,
}: {
  id: string;
  title: string;
  intro?: string;
  routes: NetworkRoute[];
  className?: string;
}) {
  if (routes.length === 0) return null;
  return (
    <section id={id} aria-labelledby={`${id}-title`} className={className}>
      <h2 id={`${id}-title`} className="type-h3 text-(--heading)">
        {title}
      </h2>
      {intro && <p className="mt-2 text-[16px] text-(--muted)">{intro}</p>}
      <ul className="mt-6 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
        {routes.map((r) => (
          <li key={r.slug}>
            <RouteCard route={r} />
          </li>
        ))}
      </ul>
    </section>
  );
}
