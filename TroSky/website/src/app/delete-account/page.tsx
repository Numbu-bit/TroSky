import type { Metadata } from "next";
import { DeleteAccountForm } from "@/components/forms/DeleteAccountForm";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { CheckList } from "@/components/page/FeatureGrid";
import { ListCards } from "@/components/page/ListCards";
import { PageHero } from "@/components/page/PageHero";
import { RouteSteps } from "@/components/page/RouteSteps";
import { SectionHeading } from "@/components/sections/SectionHeading";
import { deleteAccount as copy } from "@/content/policies";
import { pageMeta } from "@/lib/meta";
import { site } from "@/lib/site";

export const metadata: Metadata = pageMeta({
  title: "Delete your account",
  description:
    "Delete your TroSky account in the app, or ask the TroSky team to delete it for you. See what is deleted and what is kept.",
  path: "/delete-account",
});

/**
 * How to delete a TroSky account, with or without the app. Its address goes in
 * Google Play's Data safety form ("Delete account URL"), so it must not change.
 */
export default function DeleteAccountPage() {
  return (
    <>
      <PageHero
        above={<Breadcrumbs trail={[{ name: "Delete your account", href: "/delete-account" }]} />}
        title={copy.title}
        lead={copy.lead}
        actions={[
          { label: "Ask us to delete it", href: "#request" },
          { label: "See the steps in the app", href: "#in-the-app" },
        ]}
      />

      <section id="before-you-start" aria-labelledby="before-title" className="mx-auto max-w-300 px-5 pb-20 sm:px-8">
        <SectionHeading id="before-title" title={copy.beforeYouStart.title} intro={copy.beforeYouStart.intro} />
        <CheckList items={copy.beforeYouStart.items} className="mt-8" />
      </section>

      <RouteSteps id="in-the-app" title={copy.steps.title} intro={copy.steps.intro} steps={copy.steps.items} />

      <section id="your-data" aria-labelledby="data-title" className="mx-auto max-w-300 px-5 py-20 sm:px-8 lg:py-24">
        <SectionHeading id="data-title" title={copy.data.title} />
        <div className="mt-12">
          <ListCards
            cards={[
              { id: "deleted", title: copy.data.deletedTitle, items: copy.data.deleted },
              { id: "kept", title: copy.data.keptTitle, items: copy.data.kept, mark: "dash" },
            ]}
          />
        </div>
        <div className="mt-8 max-w-[65ch] space-y-4 text-[17px] leading-8 text-(--text)">
          <p>{copy.data.why}</p>
          <p>{copy.data.more}</p>
        </div>
      </section>

      <section id="request" aria-label={copy.form.title} className="mx-auto max-w-190 px-5 pb-28 sm:px-8">
        <DeleteAccountForm title={copy.form.title} lead={copy.form.lead} next={copy.form.next} />
        {site.supportEmail && (
          <p className="mt-6 text-[16px] leading-7 text-(--muted)">
            You can also send your request by email to{" "}
            <a
              href={`mailto:${site.supportEmail}?subject=${encodeURIComponent("Delete my TroSky account")}`}
              className="link-grow font-semibold break-words text-(--heading)"
            >
              {site.supportEmail}
            </a>
            .
          </p>
        )}
      </section>
    </>
  );
}
