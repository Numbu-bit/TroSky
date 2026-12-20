import { ArrowRight, MapPin } from "lucide-react";
import type { Metadata } from "next";
import Link from "next/link";
import { CityRequestForm } from "@/components/forms/CityRequestForm";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { FaqSection } from "@/components/page/FaqSection";
import { HeroPhoto } from "@/components/page/HeroPicture";
import { LoadProblem } from "@/components/page/LoadProblem";
import { PageHero } from "@/components/page/PageHero";
import { GetTheApp } from "@/components/sections/GetTheApp";
import { whereWeRun } from "@/content/copy";
import { faqs } from "@/content/faqs";
import { photos } from "@/content/pictures";
import { api, needed } from "@/lib/api/client";
import { pageMeta } from "@/lib/meta";

/** Cities come from the published network; fetched again at most every five minutes. */
export const revalidate = 300;

export const metadata: Metadata = pageMeta({
  title: "Where TroSky operates",
  description: `${whereWeRun.note} See the cities where TroSky operates, or tell us where you would like TroSky next.`,
  path: "/where-we-run",
});

export default async function WhereWeRunPage() {
  // Only published cities: null when the API could not be reached (see `needed`).
  const cities = await needed(api.cities());

  return (
    <>
      <PageHero
        above={<Breadcrumbs trail={[{ name: "Where we operate", href: "/where-we-run" }]} />}
        title="Where TroSky operates"
        lead={whereWeRun.note}
        art={<HeroPhoto picture={photos.interchange} />}
      />

      {cities === null && (
        <section aria-labelledby="cities-title" className="mx-auto max-w-300 px-5 pb-20 sm:px-8">
          <h2 id="cities-title" className="type-h2 text-(--heading)">
            Cities
          </h2>
          <LoadProblem className="mt-8 max-w-190" title="The list of cities could not be loaded">
            The problem is on our side. Please try again in a few minutes.
          </LoadProblem>
        </section>
      )}

      {cities && cities.length > 0 && (
        <section aria-labelledby="cities-title" className="mx-auto max-w-300 px-5 pb-20 sm:px-8">
          <h2 id="cities-title" className="type-h2 text-(--heading)">
            Cities
          </h2>
          <ul className="mt-8 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
            {cities.map((c) => (
              <li key={c.slug}>
                <Link
                  href={`/where-we-run/${c.slug}`}
                  className="group flex h-full items-start gap-4 rounded-3xl border border-(--border) bg-(--surface-raised) p-6 transition-colors duration-150 hover:border-emerald focus-visible:border-emerald"
                >
                  <MapPin className="mt-0.5 size-6 shrink-0 text-route dark:text-emerald" aria-hidden />
                  <span className="min-w-0 flex-1">
                    <span className="block text-lg font-semibold text-(--heading)">{c.name}</span>
                    <span className="block text-sm text-(--muted)">{c.region}</span>
                    <span className="mt-2 block text-sm font-medium text-(--text)">
                      {c.route_count === 1 ? "1 route" : `${c.route_count} routes`}
                    </span>
                  </span>
                  <ArrowRight
                    className="mt-1 size-5 shrink-0 text-route transition-transform duration-150 group-hover:translate-x-0.5 dark:text-emerald"
                    aria-hidden
                  />
                </Link>
              </li>
            ))}
          </ul>
        </section>
      )}

      <section id="tell-us" aria-label={whereWeRun.formTitle} className="scroll-mt-24 bg-(--surface) py-20 lg:py-24">
        <div className="mx-auto max-w-190 px-5 sm:px-8">
          <CityRequestForm title={whereWeRun.formTitle} />
        </div>
      </section>

      <FaqSection
        title="Questions about where TroSky operates"
        items={faqs("where")}
        more={{ label: "View all questions", href: "/faq" }}
      />

      <GetTheApp />
    </>
  );
}
