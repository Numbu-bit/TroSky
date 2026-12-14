import type { Metadata } from "next";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { FaqSection } from "@/components/page/FaqSection";
import { SeatMapArt } from "@/components/page/Illustrations";
import { PageHero } from "@/components/page/PageHero";
import { RouteSteps } from "@/components/page/RouteSteps";
import { GetTheApp } from "@/components/sections/GetTheApp";
import { passengerSteps } from "@/content/copy";
import { faqs } from "@/content/faqs";
import { pageMeta } from "@/lib/meta";

export const metadata: Metadata = pageMeta({
  title: "How it works for passengers",
  description:
    "From sign-up to a seat in eight steps: search, pick a trip, choose your seat, pay with MTN Mobile Money or your TroSky Wallet, and board with a QR ticket.",
  path: "/how-it-works",
});

export default function HowItWorksPage() {
  return (
    <>
      <PageHero
        above={<Breadcrumbs trail={[{ name: "How it works", href: "/how-it-works" }]} />}
        title="How it works for passengers"
        lead="From sign-up to a seat in eight steps."
        actions={[{ label: "Get the app", href: "#get-the-app" }]}
        art={<SeatMapArt />}
      />
      <RouteSteps id="steps" title="Eight steps to your seat" steps={passengerSteps} />
      <FaqSection
        title="Questions about booking"
        items={faqs("book-for-others", "driver-declines", "board", "email")}
        more={{ label: "All questions", href: "/faq" }}
      />
      <GetTheApp />
    </>
  );
}
