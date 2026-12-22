import { Bell, Bookmark, History, LifeBuoy, Phone, Route, Scale } from "lucide-react";
import type { Metadata } from "next";
import Link from "next/link";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { FaqSection } from "@/components/page/FaqSection";
import { FeatureGrid, PhaseColumns } from "@/components/page/FeatureGrid";
import { AppScreen } from "@/components/page/HeroPicture";
import { NoteBox } from "@/components/page/NoteBox";
import { PageHero } from "@/components/page/PageHero";
import { GetTheApp } from "@/components/sections/GetTheApp";
import { safety } from "@/content/copy";
import { faqs } from "@/content/faqs";
import { guidelines } from "@/content/policies";
import { appScreens } from "@/content/pictures";
import { pageMeta } from "@/lib/meta";

export const metadata: Metadata = pageMeta({
  title: "Safety",
  description:
    "The TroSky team checks every driver and vehicle before they carry passengers. Track your trip, share it with your family and press the SOS button to alert the TroSky safety team.",
  path: "/safety",
});

const otherIcons = [Bookmark, Route, History, Bell, LifeBuoy];

export default function SafetyPage() {
  return (
    <>
      <PageHero
        above={<Breadcrumbs trail={[{ name: "Safety", href: "/safety" }]} />}
        title="Safety"
        lead={faqs("safe")[0].a}
        actions={[{ label: "Get the app", href: "#get-the-app" }]}
        art={<AppScreen picture={appScreens.homeWithSos} />}
      />

      <section aria-labelledby="emergency-title" className="mx-auto max-w-300 px-5 pb-16 sm:px-8">
        <div className="flex gap-4 rounded-[28px] border border-(--border) bg-(--surface-raised) p-7 sm:p-8">
          <Phone className="mt-1 size-7 shrink-0 text-route dark:text-emerald" strokeWidth={1.75} aria-hidden />
          <div>
            <h2 id="emergency-title" className="type-h3 text-(--heading)">
              {safety.emergency.title}
            </h2>
            <p className="mt-2 max-w-[65ch] text-[17px] leading-7 text-(--text)">
              {safety.emergency.before}{" "}
              <a href={`tel:${safety.emergency.number}`} className="link-grow font-semibold text-(--heading)">
                {safety.emergency.number}
              </a>{" "}
              {safety.emergency.after}
            </p>
          </div>
        </div>
      </section>

      <PhaseColumns
        id="trip-safety"
        title="Before, during and after the trip"
        columns={[
          { id: "before", title: "Before the trip", items: safety.before },
          { id: "during", title: "During the trip", items: safety.during },
          { id: "after", title: "After the trip", items: safety.after },
        ]}
      />

      <div className="mx-auto max-w-300 px-5 pt-20 sm:px-8 lg:pt-24">
        <NoteBox id="community-guidelines" icon={Scale} title={guidelines.title}>
          <p>{guidelines.lead}</p>
          <p>
            <Link href="/community-guidelines" className="link-grow font-semibold text-route dark:text-emerald">
              Read the community guidelines
            </Link>
          </p>
        </NoteBox>
      </div>

      <FeatureGrid
        id="other-features"
        title="Other features of the app"
        items={safety.otherFeatures.map((f, i) => ({ ...f, icon: otherIcons[i] }))}
      />

      <FaqSection
        title="Questions about safety"
        items={faqs("family-follow", "board")}
        more={{ label: "View all questions", href: "/faq" }}
      />
      <GetTheApp />
    </>
  );
}
