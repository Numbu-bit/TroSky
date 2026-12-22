import { MessageSquareWarning, Phone, Scale } from "lucide-react";
import type { Metadata } from "next";
import Link from "next/link";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { PhaseColumns } from "@/components/page/FeatureGrid";
import { NoteBox } from "@/components/page/NoteBox";
import { PageHero } from "@/components/page/PageHero";
import { safety } from "@/content/copy";
import { guidelines } from "@/content/policies";
import { pageMeta } from "@/lib/meta";

export const metadata: Metadata = pageMeta({
  title: "Community guidelines",
  description:
    "How passengers, drivers and fleet owners treat each other on TroSky trips, and what happens when someone breaks the guidelines.",
  path: "/community-guidelines",
});

export default function CommunityGuidelinesPage() {
  return (
    <>
      <PageHero
        above={
          <Breadcrumbs
            trail={[
              { name: "Safety", href: "/safety" },
              { name: "Community guidelines", href: "/community-guidelines" },
            ]}
          />
        }
        title={guidelines.title}
        lead={guidelines.lead}
      />

      <PhaseColumns
        id="guidelines"
        title="What we expect"
        columns={[
          { id: "everyone", title: "Everyone", items: guidelines.everyone },
          { id: "passengers", title: "Passengers", items: guidelines.passengers },
          { id: "drivers", title: "Drivers", items: guidelines.drivers },
        ]}
      />

      <div className="mx-auto grid max-w-300 gap-6 px-5 py-20 sm:px-8 lg:py-24">
        <NoteBox id="emergency" icon={Phone} title={safety.emergency.title}>
          <p>
            {safety.emergency.before}{" "}
            <a href={`tel:${safety.emergency.number}`} className="link-grow font-semibold text-(--heading)">
              {safety.emergency.number}
            </a>{" "}
            {safety.emergency.after}
          </p>
        </NoteBox>
        <NoteBox id="report" icon={MessageSquareWarning} title={guidelines.report.title}>
          <p>{guidelines.report.body}</p>
          <p>
            <Link href="/contact" className="link-grow font-semibold text-route dark:text-emerald">
              {guidelines.report.action}
            </Link>
          </p>
        </NoteBox>
        <NoteBox id="breaking-the-guidelines" icon={Scale} title={guidelines.breaking.title}>
          <p>{guidelines.breaking.body}</p>
        </NoteBox>
      </div>
    </>
  );
}
