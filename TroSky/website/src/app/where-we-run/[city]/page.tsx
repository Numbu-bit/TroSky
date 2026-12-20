import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { RouteGrid } from "@/components/routes/RouteCard";
import { PageHero } from "@/components/page/PageHero";
import { GetTheApp } from "@/components/sections/GetTheApp";
import { whereWeRun } from "@/content/copy";
import { api, orNotFound, safe } from "@/lib/api/client";
import { pageMeta } from "@/lib/meta";

type Props = { params: Promise<{ city: string }> };

/** Published cities only; re-fetched at most every five minutes (ISR). */
export const revalidate = 300;

export async function generateStaticParams(): Promise<{ city: string }[]> {
  // No API at build time: build none now, render each on its first visit.
  return ((await safe(api.cities())) ?? []).map((c) => ({ city: c.slug }));
}

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const city = await orNotFound(api.city((await params).city));
  if (!city) return { title: "City not found", robots: { index: false } };
  return pageMeta({
    title: `Routes in ${city.name}`,
    description: `See the TroSky routes in ${city.name}, ${city.region}. Book one seat on a set route in the TroSky app.`,
    path: `/where-we-run/${city.slug}`,
  });
}

export default async function CityPage({ params }: Props) {
  const city = await orNotFound(api.city((await params).city));
  if (!city) notFound();

  return (
    <>
      <PageHero
        above={
          <Breadcrumbs
            trail={[
              { name: "Where we operate", href: "/where-we-run" },
              { name: city.name, href: `/where-we-run/${city.slug}` },
            ]}
          />
        }
        title={`TroSky in ${city.name}`}
        lead={`This page lists the TroSky routes in ${city.name}, ${city.region}. ${whereWeRun.fareLine}`}
      />

      <div className="mx-auto max-w-300 px-5 pb-20 sm:px-8">
        {city.routes.length > 0 ? (
          <RouteGrid id="routes" title={`Routes in ${city.name}`} routes={city.routes} />
        ) : (
          <p className="max-w-[60ch] text-[17px] leading-8 text-(--text)">
            No routes are listed in {city.name} yet.{" "}
            <Link href="/where-we-run#tell-us" className="link-grow font-semibold text-route dark:text-emerald">
              Tell us where you would like TroSky to operate
            </Link>
            .
          </p>
        )}
      </div>

      <GetTheApp />
    </>
  );
}
