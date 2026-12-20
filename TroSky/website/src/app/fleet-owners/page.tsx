import { UserRound } from "lucide-react";
import type { Metadata } from "next";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { FaqSection } from "@/components/page/FaqSection";
import { CheckList } from "@/components/page/FeatureGrid";
import { HeroPhoto } from "@/components/page/HeroPicture";
import { PageHero } from "@/components/page/PageHero";
import { SectionHeading } from "@/components/sections/SectionHeading";
import { partners } from "@/content/copy";
import { faqs } from "@/content/faqs";
import { photos } from "@/content/pictures";
import { pageMeta } from "@/lib/meta";

export const metadata: Metadata = pageMeta({
  title: "TroSky for fleet owners",
  description:
    "Register your vehicles with TroSky, whether you own one vehicle or a fleet. Tell us about them, and the TroSky team will contact you to set them up.",
  path: "/fleet-owners",
});

export default function FleetOwnersPage() {
  return (
    <>
      <PageHero
        above={<Breadcrumbs trail={[{ name: "Fleet owners", href: "/fleet-owners" }]} />}
        title={partners.headline}
        lead={partners.body}
        actions={[{ label: "Sign up as a fleet owner", href: "/fleet-owners/sign-up" }]}
        art={<HeroPhoto picture={photos.coaches} position="50% 60%" />}
      />

      <section
        id="coming-soon"
        aria-labelledby="coming-soon-title"
        className="scroll-mt-24 bg-(--surface) py-20 lg:py-24"
      >
        <div className="mx-auto grid max-w-300 gap-12 px-5 sm:px-8 lg:grid-cols-[1fr_1.2fr]">
          <div>
            <p className="eyebrow mb-4 inline-flex rounded-full bg-gold/20 px-3 py-1 text-(--heading)">Coming soon</p>
            <SectionHeading
              id="coming-soon-title"
              title="What fleet owners will be able to do"
              intro="Until then, the TroSky team completes the set-up for each fleet owner directly."
            />
          </div>
          <CheckList items={partners.willBeAble} />
        </div>
      </section>

      <section aria-labelledby="one-account-title" className="mx-auto max-w-300 px-5 pt-20 sm:px-8 lg:pt-24">
        <div className="flex flex-col gap-6 rounded-[28px] border border-(--border) p-7 sm:flex-row sm:p-10">
          <UserRound className="size-10 shrink-0 text-route dark:text-emerald" strokeWidth={1.5} aria-hidden />
          <div>
            <h2 id="one-account-title" className="type-h3 text-(--heading)">
              Do you own a vehicle and also drive it?
            </h2>
            <p className="mt-3 max-w-[65ch] text-[17px] leading-8 text-(--text)">{partners.oneAccount}</p>
          </div>
        </div>
      </section>

      <FaqSection
        title="Questions from fleet owners"
        items={faqs("owners-join")}
        more={{ label: "View all questions", href: "/faq" }}
      />
    </>
  );
}
