import type { Metadata } from "next";
import { AppTour } from "@/components/page/AppTour";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { FaqSection } from "@/components/page/FaqSection";
import { AppScreen } from "@/components/page/HeroPicture";
import { PageHero } from "@/components/page/PageHero";
import { RouteSteps } from "@/components/page/RouteSteps";
import { GetTheApp } from "@/components/sections/GetTheApp";
import { passengerSteps } from "@/content/copy";
import { faqs } from "@/content/faqs";
import { appScreens, appTour } from "@/content/pictures";
import { pageMeta } from "@/lib/meta";

export const metadata: Metadata = pageMeta({
  title: "How it works for passengers",
  description:
    "Learn how to use TroSky in eight steps: search, choose a trip and a seat, pay with MTN Mobile Money or your TroSky Wallet and board with a QR ticket.",
  path: "/how-it-works",
});

export default function HowItWorksPage() {
  return (
    <>
      <PageHero
        above={<Breadcrumbs trail={[{ name: "How it works", href: "/how-it-works" }]} />}
        title="How it works for passengers"
        lead="TroSky takes you from sign-up to your seat in eight steps."
        actions={[{ label: "Get the app", href: "#get-the-app" }]}
        art={<AppScreen picture={appScreens.searchResults} caption="The fares in this picture are examples." />}
      />
      <RouteSteps
        id="steps"
        title="Eight steps to your seat"
        steps={passengerSteps}
        aside={<AppTour screens={appTour} note="The fares in these pictures are examples." />}
      />
      <FaqSection
        title="Questions about booking"
        items={faqs("book-for-others", "driver-declines", "board", "email")}
        more={{ label: "View all questions", href: "/faq" }}
      />
      <GetTheApp />
    </>
  );
}
