import type { Metadata } from "next";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { FaqSection } from "@/components/page/FaqSection";
import { JsonLd } from "@/components/page/JsonLd";
import { PageHero } from "@/components/page/PageHero";
import { GetTheApp } from "@/components/sections/GetTheApp";
import { allFaqs, faqGroups } from "@/content/faqs";
import { faqPageLd } from "@/lib/structuredData";
import { pageMeta } from "@/lib/meta";

export const metadata: Metadata = pageMeta({
  title: "Frequently asked questions",
  description:
    "Answers for TroSky passengers, drivers and vehicle owners: what TroSky is, fares and payment, cancelling, safety, driving and partnering with TroSky.",
  path: "/faq",
});

export default function FaqPage() {
  return (
    <>
      <PageHero
        above={<Breadcrumbs trail={[{ name: "FAQ", href: "/faq" }]} />}
        title="Frequently asked questions"
        lead="Answers for passengers, drivers and vehicle owners."
      />
      <nav aria-label="Questions by group" className="mx-auto max-w-300 px-5 sm:px-8">
        <ul className="flex flex-wrap gap-2">
          {faqGroups.map((g) => (
            <li key={g.id}>
              <a
                href={`#${g.id}`}
                className="inline-flex h-12 items-center rounded-full border border-(--border) px-5 font-semibold text-(--heading) transition-colors hover:border-emerald"
              >
                {g.title}
              </a>
            </li>
          ))}
        </ul>
      </nav>
      {faqGroups.map((g) => (
        <FaqSection key={g.id} id={g.id} title={g.title} items={g.entries} structuredData={false} />
      ))}
      {/* One FAQPage for the whole page, from the same entries the accordions show. */}
      <JsonLd data={faqPageLd(allFaqs)} />
      <GetTheApp />
    </>
  );
}
