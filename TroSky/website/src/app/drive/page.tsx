import { Banknote, BarChart3, CalendarCheck, FileClock, Smartphone, Users, Wallet } from "lucide-react";
import type { Metadata } from "next";
import Link from "next/link";
import { BenefitCards } from "@/components/page/BenefitCards";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { EarningsCalculator } from "@/components/page/EarningsCalculator";
import { FaqSection } from "@/components/page/FaqSection";
import { CheckList } from "@/components/page/FeatureGrid";
import { HeroPhoto } from "@/components/page/HeroPicture";
import { PageHero } from "@/components/page/PageHero";
import { RouteSteps } from "@/components/page/RouteSteps";
import { GetTheApp } from "@/components/sections/GetTheApp";
import { SectionHeading } from "@/components/sections/SectionHeading";
import { drive } from "@/content/copy";
import { faqs } from "@/content/faqs";
import { photos } from "@/content/pictures";
import { fig } from "@/lib/facts";
import { appIsLive } from "@/lib/site";
import { pageMeta } from "@/lib/meta";

export const metadata: Metadata = pageMeta({
  title: "Drive with TroSky",
  description: `Drive with TroSky and fill more seats on every trip. Passengers book in advance and pay in the app, and you earn ${fig.driverShare} of the fare for each seat.`,
  path: "/drive",
});

const whyIcons = [Users, Smartphone, Banknote, BarChart3, Wallet];

export default function DrivePage() {
  return (
    <>
      <PageHero
        above={<Breadcrumbs trail={[{ name: "Drive with TroSky", href: "/drive" }]} />}
        title={drive.headline}
        lead={`Passengers book in advance and pay in the app, and you keep ${fig.driverShare} of every fare.`}
        actions={[{ label: drive.button, href: appIsLive ? "#get-the-app" : "/drive/sign-up" }]}
        art={<HeroPhoto picture={photos.driverHand} position="40% 55%" />}
      />

      <BenefitCards
        id="why-drive"
        title="Why drive with TroSky"
        items={drive.why.map((w, i) => ({ ...w, icon: whyIcons[i] }))}
      />

      <section
        id="what-you-need"
        aria-labelledby="what-you-need-title"
        className="scroll-mt-24 bg-(--surface) py-20 lg:py-24"
      >
        <div className="mx-auto max-w-300 px-5 sm:px-8">
          <SectionHeading id="what-you-need-title" title="What you need" />
          <div className="mt-12 grid gap-6 md:grid-cols-2">
            <section
              aria-labelledby="about-you"
              className="rounded-[28px] border border-(--border) bg-(--surface-raised) p-7 sm:p-8"
            >
              <h3 id="about-you" className="type-h3 text-(--heading)">
                About you
              </h3>
              <CheckList items={drive.needYou} className="mt-6" />
              <p className="mt-5 text-[16px] leading-7 text-(--muted)">{drive.optional}</p>
            </section>
            <section
              aria-labelledby="about-vehicle"
              className="rounded-[28px] border border-(--border) bg-(--surface-raised) p-7 sm:p-8"
            >
              <h3 id="about-vehicle" className="type-h3 text-(--heading)">
                About your vehicle
              </h3>
              <CheckList items={drive.needVehicle} className="mt-6" />
              <p className="mt-5 text-[16px] leading-7 text-(--muted)">{drive.photoTips}</p>
            </section>
          </div>
          <p className="mt-8 text-[17px] font-medium text-(--heading)">{drive.vehicleTypes}</p>
          <p className="mt-3 text-[17px] text-(--text)">
            {drive.signUp.owners}{" "}
            <Link href="/fleet-owners/sign-up" className="link-grow font-semibold text-route dark:text-emerald">
              Sign up as a fleet owner
            </Link>
          </p>
        </div>
      </section>

      <RouteSteps
        id="how-it-works-for-drivers"
        title="How it works for drivers"
        steps={drive.steps}
        className="bg-transparent"
      />

      <section
        id="getting-paid"
        aria-labelledby="getting-paid-title"
        className="scroll-mt-24 bg-navy py-20 text-white lg:py-24 dark:bg-night-2"
      >
        <div className="mx-auto grid max-w-300 gap-12 px-5 sm:px-8 lg:grid-cols-[1fr_1.2fr]">
          <SectionHeading
            id="getting-paid-title"
            invert
            title="How you are paid"
            intro={`You earn ${fig.driverShare} of the fare for each seat. The booking fee goes to TroSky.`}
          />
          <ul className="grid gap-6">
            <li className="flex gap-4">
              <BarChart3 className="mt-1 size-6 shrink-0 text-gold" aria-hidden />
              <p className="text-[17px] leading-8">The app shows your earnings for each trip.</p>
            </li>
            <li className="flex gap-4">
              <Banknote className="mt-1 size-6 shrink-0 text-gold" aria-hidden />
              <p className="text-[17px] leading-8">
                Your earnings increase as you complete trips. You can request a withdrawal of {fig.minWithdrawal} or
                more. The TroSky team approves each withdrawal before it is paid.
              </p>
            </li>
            <li className="flex gap-4">
              <Smartphone className="mt-1 size-6 shrink-0 text-gold" aria-hidden />
              <p className="text-[17px] leading-8">Withdraw your earnings to your MTN Mobile Money number.</p>
            </li>
            <li className="flex gap-4">
              <CalendarCheck className="mt-1 size-6 shrink-0 text-gold" aria-hidden />
              <p className="text-[17px] leading-8 text-white/80">
                Fares depend on how far each passenger travels and how many seats are booked, so your earnings differ
                from trip to trip.
              </p>
            </li>
          </ul>
        </div>
      </section>

      <section
        id="calculator"
        aria-labelledby="calculator-title"
        className="mx-auto max-w-300 scroll-mt-24 px-5 pt-20 sm:px-8 lg:pt-24"
      >
        <SectionHeading id="calculator-title" title={drive.calculator.title} intro={drive.calculator.intro} />
        <div className="mt-12">
          <EarningsCalculator
            labels={drive.calculator.labels}
            empty={drive.calculator.empty}
            note={drive.calculator.note}
          />
          <p className="no-js-only rounded-2xl border border-(--border) bg-(--surface) p-5 text-[16px] text-(--text)">
            The calculator requires JavaScript. Without it: multiply the average fare by the seats booked, then take{" "}
            {fig.driverShare}. Leave out the booking fee.
          </p>
        </div>
      </section>

      <section
        id="documents"
        aria-labelledby="documents-title"
        className="mx-auto max-w-300 scroll-mt-24 px-5 py-20 sm:px-8 lg:py-24"
      >
        <div className="flex flex-col gap-6 rounded-[28px] border border-(--border) bg-(--surface) p-7 sm:flex-row sm:p-10">
          <FileClock className="size-10 shrink-0 text-route dark:text-emerald" strokeWidth={1.5} aria-hidden />
          <div>
            <h2 id="documents-title" className="type-h3 text-(--heading)">
              Keeping your documents up to date
            </h2>
            <p className="mt-3 max-w-[65ch] text-[17px] leading-8 text-(--text)">{drive.documents}</p>
          </div>
        </div>
      </section>

      <FaqSection
        title="Questions from drivers"
        items={faqs("become-driver", "driver-pay", "one-account")}
        more={{ label: "View all questions", href: "/faq" }}
      />

      <GetTheApp
        title={drive.button}
        body="Download the app, sign up to drive and upload your driver’s licence, Ghana Card, photo and vehicle documents."
      />
    </>
  );
}
