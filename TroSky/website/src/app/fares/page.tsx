import { CircleCheck, Lock, Receipt, Route, Smartphone, Users, Wallet } from "lucide-react";
import type { Metadata } from "next";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { FaqSection } from "@/components/page/FaqSection";
import { FeatureGrid } from "@/components/page/FeatureGrid";
import { FareFallsArt } from "@/components/page/Illustrations";
import { PageHero } from "@/components/page/PageHero";
import { GetTheApp } from "@/components/sections/GetTheApp";
import { SectionHeading } from "@/components/sections/SectionHeading";
import { fares } from "@/content/copy";
import { faqs } from "@/content/faqs";
import { fig } from "@/lib/facts";
import { pageMeta } from "@/lib/meta";

export const metadata: Metadata = pageMeta({
  title: "Fares, payments, cancellations and refunds",
  description: `You pay for the distance you travel, and the fare decreases as more seats are booked. Pay with MTN Mobile Money or your TroSky Wallet. TroSky adds a booking fee of ${fig.bookingFee} per seat.`,
  path: "/fares",
});

const fareIcons = [Route, Users, CircleCheck, Lock, Receipt];

export default function FaresPage() {
  return (
    <>
      <PageHero
        above={<Breadcrumbs trail={[{ name: "Fares and payments", href: "/fares" }]} />}
        title="Fares, payments, cancellations and refunds"
        lead="This page explains what you will pay, how to pay and how to receive a refund."
        actions={[{ label: "Get the app", href: "#get-the-app" }]}
        art={<FareFallsArt />}
      />

      <FeatureGrid
        id="how-fares-work"
        title="How fares work"
        items={fares.howFaresWork.map((f, i) => ({ ...f, icon: fareIcons[i] }))}
        after={fares.savings}
      />

      <section
        id="how-to-pay"
        aria-labelledby="how-to-pay-title"
        className="scroll-mt-24 bg-(--surface) py-20 lg:py-24"
      >
        <div className="mx-auto grid max-w-300 gap-12 px-5 sm:px-8 lg:grid-cols-[1fr_1.3fr]">
          <SectionHeading id="how-to-pay-title" title="How to pay" intro={fares.seatHold} />
          <ul className="grid gap-4 sm:grid-cols-2">
            {fares.howToPay.map((p, i) => {
              const Icon = i === 0 ? Smartphone : Wallet;
              return (
                <li key={p.title} className="rounded-[28px] border border-(--border) bg-(--surface-raised) p-7">
                  <Icon className="size-7 text-route dark:text-emerald" strokeWidth={1.75} aria-hidden />
                  <h3 className="mt-4 text-xl font-semibold text-(--heading)">{p.title}</h3>
                  <p className="mt-2 text-[16px] leading-7 text-(--muted)">{p.body}</p>
                </li>
              );
            })}
          </ul>
        </div>
      </section>

      <FeatureGrid id="cancelling-and-refunds" title="Cancellations and refunds" items={fares.refunds} />

      <FaqSection
        title="Questions about fares"
        items={faqs("cost", "fare-change", "pay", "cancel", "money-back")}
        more={{ label: "View all questions", href: "/faq" }}
      />
      <GetTheApp />
    </>
  );
}
