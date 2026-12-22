import { Info } from "lucide-react";
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { LoadProblem } from "@/components/page/LoadProblem";
import { PageHero } from "@/components/page/PageHero";
import { RouteGrid } from "@/components/routes/RouteCard";
import { RouteLine } from "@/components/routes/RouteLine";
import { GetTheApp } from "@/components/sections/GetTheApp";
import { whereWeRun } from "@/content/copy";
import { api, orNotFound, safe, type NetworkRoute } from "@/lib/api/client";
import { pageMeta } from "@/lib/meta";

type Props = { params: Promise<{ slug: string }> };

/** Published routes only; re-fetched at most every five minutes (ISR). */
export const revalidate = 300;

export async function generateStaticParams(): Promise<{ slug: string }[]> {
  // No API at build time: build none now, render each on its first visit.
  const cities = (await safe(api.cities())) ?? [];
  const details = await Promise.all(cities.map((c) => safe(api.city(c.slug))));
  return details.flatMap((d) => d?.routes ?? []).map((r) => ({ slug: r.slug }));
}

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const route = await orNotFound(api.route((await params).slug));
  if (!route) return { title: "Route not found", robots: { index: false } };
  return pageMeta({
    title: `${route.name}: route in ${route.city.name}`,
    description: `Book one seat on the TroSky route from ${route.origin.name} to ${route.destination.name}, ${route.city.name}. See every stop on the route.`,
    path: `/routes/${route.slug}`,
  });
}

const others = (routes: NetworkRoute[] | undefined, slug: string) => (routes ?? []).filter((r) => r.slug !== slug);

export default async function RoutePage({ params }: Props) {
  const route = await orNotFound(api.route((await params).slug));
  if (!route) notFound();
  const { origin, destination, city } = route;
  // Connections are extras: a failed lookup leaves them out instead of failing the page.
  const [atOrigin, atDestination] = await Promise.all([
    safe(api.stopRoutes(origin.slug)),
    safe(api.stopRoutes(destination.slug)),
  ]);

  return (
    <>
      <PageHero
        above={
          <Breadcrumbs
            trail={[
              { name: "Where we operate", href: "/where-we-run" },
              { name: city.name, href: `/where-we-run/${city.slug}` },
              { name: route.name, href: `/routes/${route.slug}` },
            ]}
          />
        }
        title={route.name}
        lead={`This route runs from ${origin.name} to ${destination.name} and calls at ${route.stop_count} stops in ${city.name}.`}
        actions={[{ label: "Get the app", href: "#get-the-app" }]}
      />

      <div className="mx-auto grid max-w-300 gap-12 px-5 pb-20 sm:px-8 lg:grid-cols-[1.1fr_1fr]">
        <section aria-labelledby="stops-title">
          <h2 id="stops-title" className="type-h3 text-(--heading)">
            Stops on this route
          </h2>
          <RouteLine
            className="mt-6"
            stops={route.stops.map((s, i) => ({
              name: s.name,
              detail: s.locality,
              emphasis: i === 0 ? "start" : i === route.stops.length - 1 ? "end" : undefined,
            }))}
          />
        </section>

        <section
          aria-labelledby="fare-title"
          className="h-fit rounded-[28px] border border-(--border) bg-(--surface) p-7 sm:p-8"
        >
          <Info className="size-8 text-route dark:text-emerald" strokeWidth={1.5} aria-hidden />
          <h2 id="fare-title" className="mt-4 type-h3 text-(--heading)">
            What you pay
          </h2>
          <p className="mt-3 text-[17px] leading-8 text-(--text)">{whereWeRun.fareLine}</p>
          <p className="mt-3 text-[16px] leading-7 text-(--muted)">
            Departure times for this route are shown in the app when you search for a trip.
          </p>
        </section>
      </div>

      <div className="mx-auto grid max-w-300 gap-16 px-5 pb-20 sm:px-8">
        {(!atOrigin || !atDestination) && (
          <LoadProblem className="max-w-190" title="Connecting routes could not be loaded">
            The problem is on our side. Please try again in a few minutes.
          </LoadProblem>
        )}
        <RouteGrid
          id="onward"
          title={`Onward routes from ${destination.name}`}
          routes={others(atDestination?.routes_from, route.slug)}
        />
        <RouteGrid
          id="from-origin"
          title={`Other routes from ${origin.name}`}
          routes={others(atOrigin?.routes_from, route.slug)}
        />
        <RouteGrid
          id="to-destination"
          title={`Other routes to ${destination.name}`}
          routes={others(atDestination?.routes_to, route.slug)}
        />
      </div>

      <GetTheApp />
    </>
  );
}
