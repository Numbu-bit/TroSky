import { ArrowRight, Armchair, Car, Handshake, MapPinned, TrendingDown, Users } from "lucide-react";
import type { Metadata } from "next";
import Image from "next/image";
import Link from "next/link";
import { SpotlightGroup } from "@/components/motion/SpotlightGroup";
import { BenefitCards } from "@/components/page/BenefitCards";
import { FaqSection } from "@/components/page/FaqSection";
import { AppScreen } from "@/components/page/HeroPicture";
import { PageHero } from "@/components/page/PageHero";
import { RouteStrip } from "@/components/page/RouteSteps";
import { StreetVideo } from "@/components/page/StreetVideo";
import { GetTheApp } from "@/components/sections/GetTheApp";
import { SectionHeading } from "@/components/sections/SectionHeading";
import { about, drive, home, partners, passengerSteps, safety } from "@/content/copy";
import { faqs } from "@/content/faqs";
import { appScreens, photos, streetVideo } from "@/content/pictures";
import { pageMeta } from "@/lib/meta";
import { site } from "@/lib/site";

export const metadata: Metadata = pageMeta({ description: site.description, path: "/" });

const audiences = [
  {
    icon: Users,
    title: "Passengers",
    body: "Find a trotro, minibus or bus travelling in your direction, book one seat and pay only for the distance you travel.",
    href: "/how-it-works",
    cta: "How it works",
    picture: photos.whiteMinibus,
    position: "center",
  },
  {
    icon: Car,
    title: "Drivers",
    body: drive.headline,
    href: "/drive/sign-up",
    cta: "Sign up to drive",
    picture: photos.driverHand,
    position: "40% 55%",
  },
  {
    icon: Handshake,
    title: "Fleet owners",
    body: "Whether you own one vehicle or a fleet, TroSky helps you to fill seats on every trip.",
    href: "/fleet-owners/sign-up",
    cta: "Sign up as a fleet owner",
    picture: photos.coaches,
    position: "50% 60%",
  },
];

const safetySummary = [safety.before[0], safety.before[1], safety.during[1], safety.during[3]];

export default function HomePage() {
  return (
    <>
      <PageHero
        title={home.headline}
        lead={home.subheadline}
        actions={[
          { label: "Get the app", href: "#get-the-app" },
          { label: "Drive with TroSky", href: "/drive" },
        ]}
        art={<AppScreen picture={appScreens.chooseSeat} />}
      />

      <BenefitCards
        id="reasons"
        title="Three reasons to use TroSky"
        className="pt-4 lg:pt-8"
        items={[
          { icon: TrendingDown, ...home.reasons[0] },
          { icon: Armchair, ...home.reasons[1] },
          { icon: MapPinned, ...home.reasons[2] },
        ]}
      />

      <StreetVideo
        video={streetVideo}
        caption="This aerial view of Accra shows a flyover and the trotro and bus stations beside it."
      />

      <section
        id="different"
        aria-labelledby="different-title"
        className="bg-navy py-20 text-white lg:py-28 dark:bg-night-2"
      >
        <div className="mx-auto grid max-w-300 gap-12 px-5 sm:px-8 lg:grid-cols-[1fr_1.1fr] lg:items-center">
          <div>
            <SectionHeading id="different-title" invert title={home.different.title} intro={home.different.body} />
            <p className="mt-8">
              <Link
                href="/about#why-trosky"
                className="link-grow inline-flex items-center gap-1.5 font-semibold text-white"
              >
                {about.why.title}
                <ArrowRight className="size-4" aria-hidden />
              </Link>
            </p>
          </div>
          <div>
            <dl className="grid gap-4">
              <div className="rounded-[28px] border border-white/15 p-7">
                <dt className="text-sm font-semibold uppercase tracking-[0.08em] text-white/70">Ride-hailing apps</dt>
                <dd className="mt-2 text-lg leading-8">{home.different.rideHailing}</dd>
              </div>
              <div className="rounded-[28px] bg-white/8 p-7 ring-2 ring-gold">
                <dt className="text-sm font-semibold uppercase tracking-[0.08em] text-gold">TroSky</dt>
                <dd className="mt-2 text-lg leading-8">{home.different.trosky}</dd>
              </div>
            </dl>
          </div>
        </div>
      </section>

      <section id="steps" aria-labelledby="steps-title" className="mx-auto max-w-300 px-5 py-20 sm:px-8 lg:py-28">
        <SectionHeading
          id="steps-title"
          title="How it works for passengers"
          intro="TroSky takes you from sign-up to your seat in eight steps."
        />
        <div className="mt-12">
          <RouteStrip steps={passengerSteps} href="/how-it-works" />
        </div>
        <p className="mt-10">
          <Link
            href="/how-it-works"
            className="link-grow inline-flex items-center gap-1.5 font-semibold text-route dark:text-emerald"
          >
            See each step
            <ArrowRight className="size-4" aria-hidden />
          </Link>
        </p>
      </section>

      <section id="audiences" aria-labelledby="audiences-title" className="bg-(--surface) py-20 lg:py-28">
        <div className="mx-auto max-w-300 px-5 sm:px-8">
          <SectionHeading id="audiences-title" title="Passengers, drivers and fleet owners" />
          <SpotlightGroup className="mt-12 grid gap-4 md:grid-cols-3">
            {audiences.map((a) => (
              <Link
                key={a.title}
                href={a.href}
                className="spotlight group flex h-full flex-col rounded-[28px] border border-(--border) bg-(--surface-raised) p-8 transition-shadow duration-200 hover:shadow-(--shadow-card)"
              >
                <div
                  className="relative -mx-3 -mt-3 mb-7 aspect-3/2 overflow-hidden rounded-[20px] bg-(--surface)"
                  data-placeholder="photo"
                >
                  <Image
                    src={a.picture.src}
                    alt=""
                    fill
                    sizes="(min-width: 768px) 360px, 100vw"
                    placeholder="blur"
                    className="object-cover transition-transform duration-300 group-hover:scale-[1.03]"
                    style={{ objectPosition: a.position }}
                  />
                </div>
                <a.icon className="size-8 text-route dark:text-emerald" strokeWidth={1.5} aria-hidden />
                <h3 className="type-h3 mt-6 text-(--heading)">{a.title}</h3>
                <p className="mt-3 flex-1 text-[16px] leading-7 text-(--muted)">{a.body}</p>
                <span className="mt-6 inline-flex items-center gap-1.5 font-semibold text-route dark:text-emerald">
                  {a.cta}
                  <ArrowRight
                    className="size-4 transition-transform duration-200 group-hover:translate-x-1"
                    aria-hidden
                  />
                </span>
              </Link>
            ))}
          </SpotlightGroup>
          <p className="mt-8 text-[15px] text-(--muted)">{partners.oneAccount}</p>
        </div>
      </section>

      <section id="safety" aria-labelledby="safety-title" className="mx-auto max-w-300 px-5 py-20 sm:px-8 lg:py-28">
        <div className="grid gap-12 lg:grid-cols-[1fr_1.3fr]">
          <div>
            <SectionHeading id="safety-title" title="Is TroSky safe?" intro={faqs("safe")[0].a} />
            <p className="mt-8">
              <Link
                href="/safety"
                className="link-grow inline-flex items-center gap-1.5 font-semibold text-route dark:text-emerald"
              >
                How TroSky keeps you safe
                <ArrowRight className="size-4" aria-hidden />
              </Link>
            </p>
          </div>
          <ul className="grid gap-x-10 gap-y-8 sm:grid-cols-2">
            {safetySummary.map((s) => (
              <li key={s.title}>
                <h3 className="text-lg font-semibold text-(--heading)">{s.title}</h3>
                <p className="mt-2 text-[16px] leading-7 text-(--muted)">{s.body}</p>
              </li>
            ))}
          </ul>
        </div>
      </section>

      <FaqSection
        title="Frequently asked questions"
        items={faqs("what-is-trosky", "different", "cost", "pay", "book-for-others", "where")}
        more={{ label: "View all questions", href: "/faq" }}
      />

      <GetTheApp phones />
    </>
  );
}
