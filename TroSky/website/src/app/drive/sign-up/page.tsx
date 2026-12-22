import { ArrowRight, Handshake, SteeringWheel } from "lucide-react";
import type { Metadata } from "next";
import Link from "next/link";
import { DriverForm } from "@/components/forms/DriverForm";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { FormAlternatives } from "@/components/page/FormAlternatives";
import { FormHero } from "@/components/page/FormHero";
import { RouteSteps } from "@/components/page/RouteSteps";
import { GetTheApp } from "@/components/sections/GetTheApp";
import { drive } from "@/content/copy";
import { photos } from "@/content/pictures";
import { appIsLive } from "@/lib/site";
import { pageMeta } from "@/lib/meta";

export const metadata: Metadata = pageMeta({
  title: "Sign up to drive",
  description: appIsLive
    ? "Sign up to drive with TroSky. Download the app, create a work account and upload your documents."
    : "Would you like to drive with TroSky? Leave your details, and the TroSky team will call you when you can sign up.",
  path: "/drive/sign-up",
});

/**
 * Driver sign-up. Until the app is in the stores, the form collects people
 * who want to drive (a `driver` enquiry in the team's inbox); after that,
 * this page sends them to the app.
 */
export default function DriverSignUpPage() {
  return (
    <>
      <FormHero
        picture={photos.driverFromBehind}
        position="32% 50%"
        above={
          <Breadcrumbs
            trail={[
              { name: "Drive with TroSky", href: "/drive" },
              { name: "Sign up", href: "/drive/sign-up" },
            ]}
          />
        }
        label={{ icon: SteeringWheel, text: "TroSky for drivers" }}
        title={drive.signUp.headline}
        lead={appIsLive ? drive.signUp.leadLive : drive.interest.lead}
        form={
          appIsLive ? undefined : (
            <DriverForm title="Your details" lead="The TroSky team uses them to call you about driving with TroSky." />
          )
        }
        after={
          appIsLive ? undefined : (
            <FormAlternatives
              question="Do you own vehicles?"
              link={{ label: "Sign up as a fleet owner", href: "/fleet-owners/sign-up" }}
            />
          )
        }
      />

      <RouteSteps
        id="what-happens-next"
        title={appIsLive ? "How it works for drivers" : "What happens next"}
        steps={appIsLive ? drive.steps : drive.signUp.next}
        className="bg-(--surface)"
      />

      <section aria-labelledby="owners-title" className="mx-auto max-w-300 px-5 py-20 sm:px-8 lg:py-24">
        <div className="flex flex-col gap-6 rounded-[28px] border border-(--border) p-7 sm:flex-row sm:p-10">
          <Handshake className="size-10 shrink-0 text-route dark:text-emerald" strokeWidth={1.5} aria-hidden />
          <div>
            <h2 id="owners-title" className="type-h3 text-(--heading)">
              {drive.signUp.owners}
            </h2>
            <p className="mt-3 max-w-[65ch] text-[17px] leading-8 text-(--text)">
              Register them with TroSky as a fleet owner. The TroSky team completes the set-up for each fleet owner
              directly.
            </p>
            <Link
              href="/fleet-owners/sign-up"
              className="link-grow mt-4 inline-flex items-center gap-1.5 text-[17px] font-semibold text-route dark:text-emerald"
            >
              Sign up as a fleet owner <ArrowRight className="size-4" aria-hidden />
            </Link>
          </div>
        </div>
      </section>

      {appIsLive && <GetTheApp title={drive.button} />}
    </>
  );
}
