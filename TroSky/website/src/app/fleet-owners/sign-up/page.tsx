import type { Metadata } from "next";
import { PartnerForm } from "@/components/forms/PartnerForm";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { FaqSection } from "@/components/page/FaqSection";
import { CheckList } from "@/components/page/FeatureGrid";
import { FormHero } from "@/components/page/FormHero";
import { partners } from "@/content/copy";
import { faqs } from "@/content/faqs";
import { photos } from "@/content/pictures";
import { pageMeta } from "@/lib/meta";

export const metadata: Metadata = pageMeta({
  title: "Sign up as a fleet owner",
  description:
    "Sign up as a fleet owner with one vehicle or more. Tell us about your vehicles, and the TroSky team will contact you to set them up.",
  path: "/fleet-owners/sign-up",
});

/** The fleet owner's form on its own page, reached from the home page and the menu. */
export default function FleetOwnerSignUpPage() {
  return (
    <>
      <FormHero
        picture={photos.blueCoach}
        position="50% 50%"
        above={
          <Breadcrumbs
            trail={[
              { name: "Fleet owners", href: "/fleet-owners" },
              { name: "Sign up", href: "/fleet-owners/sign-up" },
            ]}
          />
        }
        title="Sign up as a fleet owner"
        lead={partners.body}
        form={<PartnerForm />}
      >
        <h2 className="mt-10 text-lg font-semibold text-(--heading)">What fleet owners will be able to do</h2>
        <CheckList items={partners.willBeAble} className="mt-4" />
      </FormHero>

      <FaqSection
        title="Questions from fleet owners"
        items={faqs("owners-join")}
        more={{ label: "View all questions", href: "/faq" }}
      />
    </>
  );
}
