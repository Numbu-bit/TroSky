import {
  ArrowRight,
  Armchair,
  ClipboardCheck,
  MapPinned,
  QrCode,
  Search,
  Siren,
  UserCheck,
  UserPlus,
  Wallet,
} from "lucide-react";
import type { Metadata } from "next";
import Image from "next/image";
import Link from "next/link";
import { ExploreTiles } from "@/components/page/ExploreTiles";
import { FaqSection } from "@/components/page/FaqSection";
import { AppScreen, HeroPhoto } from "@/components/page/HeroPicture";
import { PageHero } from "@/components/page/PageHero";
import { PhotoCollage } from "@/components/page/PhotoCollage";
import { StepCards } from "@/components/page/StepCards";
import { StreetVideo } from "@/components/page/StreetVideo";
import { GetTheApp } from "@/components/sections/GetTheApp";
import { SectionHeading } from "@/components/sections/SectionHeading";
import { ButtonLink } from "@/components/ui/Button";
import { about, drive, home, partners, safety } from "@/content/copy";
import { faqs } from "@/content/faqs";
import { appDetails, appScreens, photos, streetVideo } from "@/content/pictures";
import { facts } from "@/lib/facts";
import { pageMeta } from "@/lib/meta";
import { site } from "@/lib/site";

export const metadata: Metadata = pageMeta({ description: site.description, path: "/" });

const { explore, steps, city, earn } = home;

const tiles = [
  { ...explore.items.book, href: "/how-it-works", picture: photos.whiteCoach },
  { ...explore.items.share, href: "/fares", picture: photos.blueCoach },
  { ...explore.items.pay, href: "/fares#how-to-pay", picture: appDetails.payMethods, position: "left" },
  { ...explore.items.follow, href: "/safety#trip-safety", picture: appDetails.arriving, position: "left" },
  { ...explore.items.others, href: "/how-it-works#choose-your-seat", picture: appDetails.twoSeats },
  { ...explore.items.family, href: "/safety#trip-safety", picture: { ...photos.interchange, src: streetVideo.poster } },
];

const stepCards = [
  { ...steps.items.signUp, icon: <UserPlus strokeWidth={1.75} />, picture: appDetails.signUp },
  { ...steps.items.search, icon: <Search strokeWidth={1.75} />, picture: appDetails.search },
  { ...steps.items.seat, icon: <Armchair strokeWidth={1.75} />, picture: appDetails.seatMap },
  { ...steps.items.pay, icon: <Wallet strokeWidth={1.75} />, picture: appDetails.payWith },
  { ...steps.items.board, icon: <QrCode strokeWidth={1.75} />, picture: photos.whiteMinibus },
  { ...steps.items.travel, icon: <MapPinned strokeWidth={1.75} />, picture: appDetails.liveMap },
].map(({ id, ...s }) => ({ ...s, href: `/how-it-works#${id}` }));

const earnCards = [
  {
    ...earn.drive,
    link: { label: drive.button, href: "/drive/sign-up" },
    picture: photos.driverFromBehind,
    position: "50% 35%",
  },
  {
    ...earn.own,
    link: { label: "Sign up as a fleet owner", href: "/fleet-owners/sign-up" },
    picture: photos.coaches,
    position: "50% 60%",
  },
];

const safetyPoints = [
  { icon: UserCheck, ...safety.before[0] },
  { icon: ClipboardCheck, ...safety.before[1] },
  { icon: MapPinned, ...safety.during[1] },
  { icon: Siren, ...safety.during[3] },
];

/** The text link that closes a section. */
const more =
  "inline-flex items-center gap-1.5 font-semibold text-route underline decoration-1 underline-offset-[6px] hover:decoration-2 dark:text-emerald";

export default function HomePage() {
  return (
    <>
      <PageHero
        above={
          <p className="flex flex-wrap items-center gap-x-2 gap-y-1 text-[16px] text-(--heading)">
            <MapPinned className="size-4.5 text-route dark:text-emerald" aria-hidden />
            <span className="font-medium">{facts.country}</span>
            <Link
              href="/where-we-run"
              className="underline underline-offset-4 hover:text-route dark:hover:text-emerald"
            >
              Where we operate
            </Link>
          </p>
        }
        title={home.headline}
        lead={home.subheadline}
        actions={[
          { label: "Get the app", href: "#get-the-app" },
          { label: "Drive with TroSky", href: "/drive" },
        ]}
        art={
          <PhotoCollage
            columns={[
              [photos.whiteMinibus, appDetails.seatMap, photos.coaches],
              [photos.driverHand, photos.interchange, photos.blueCoach],
            ]}
            question={home.newHere.question}
            action={{ label: home.newHere.action, href: "/how-it-works" }}
          />
        }
      />

      <ExploreTiles id="explore" title={explore.title} tiles={tiles} />

      <section id="steps" aria-labelledby="steps-title" className="mx-auto max-w-300 px-5 py-16 sm:px-8 lg:py-20">
        <SectionHeading id="steps-title" title={steps.title} />
        <div className="mt-10">
          <StepCards label={steps.title} steps={stepCards} />
        </div>
        <div className="mt-8 flex flex-wrap items-baseline justify-between gap-x-10 gap-y-3">
          <Link href="/how-it-works" className={more}>
            {steps.more}
          </Link>
          <p className="text-[14px] text-(--muted)">{steps.note}</p>
        </div>
      </section>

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
              <div className="rounded-2xl border border-white/15 p-7">
                <dt className="text-sm font-semibold uppercase tracking-[0.08em] text-white/70">Ride-hailing apps</dt>
                <dd className="mt-2 text-lg leading-8">{home.different.rideHailing}</dd>
              </div>
              <div className="rounded-2xl bg-white/8 p-7 ring-2 ring-gold">
                <dt className="text-sm font-semibold uppercase tracking-[0.08em] text-gold">TroSky</dt>
                <dd className="mt-2 text-lg leading-8">{home.different.trosky}</dd>
              </div>
            </dl>
          </div>
        </div>
      </section>

      <section
        id="your-city"
        aria-labelledby="your-city-title"
        className="mx-auto grid max-w-300 items-center gap-10 px-5 py-20 sm:px-8 lg:grid-cols-2 lg:gap-16 lg:py-28"
      >
        <div>
          <SectionHeading id="your-city-title" title={city.title} intro={city.body} />
          <div className="mt-8 flex flex-wrap items-center gap-x-7 gap-y-4">
            <ButtonLink href="/where-we-run" size="lg">
              {city.action}
            </ButtonLink>
            <Link href="/where-we-run#tell-us" className={more}>
              {city.suggest}
            </Link>
          </div>
        </div>
        <HeroPhoto picture={photos.interchange} preload={false} className="aspect-16/9 rounded-2xl" />
      </section>

      <section id="earn" aria-labelledby="earn-title" className="bg-(--surface) py-20 lg:py-28">
        <div className="mx-auto max-w-300 px-5 sm:px-8">
          <SectionHeading id="earn-title" title={earn.title} />
          <ul className="mt-10 grid gap-x-8 gap-y-12 md:grid-cols-2">
            {earnCards.map((c) => (
              <li key={c.title}>
                <div
                  className="relative aspect-16/9 overflow-hidden rounded-2xl bg-(--surface-raised)"
                  data-placeholder="photo"
                >
                  <Image
                    src={c.picture.src}
                    alt={c.picture.alt}
                    fill
                    sizes="(min-width: 1200px) 552px, (min-width: 768px) 45vw, 100vw"
                    placeholder="blur"
                    className="object-cover"
                    style={{ objectPosition: c.position }}
                  />
                </div>
                <h3 className="type-h3 mt-6 text-(--heading)">{c.title}</h3>
                <p className="mt-2 max-w-[52ch] text-[17px] leading-7 text-(--muted)">{c.body}</p>
                <p className="mt-5">
                  <Link href={c.link.href} className={more}>
                    {c.link.label}
                  </Link>
                </p>
              </li>
            ))}
          </ul>
          <p className="mt-10 text-[15px] text-(--muted)">{partners.oneAccount}</p>
        </div>
      </section>

      <section
        id="safety"
        aria-labelledby="safety-title"
        className="mx-auto grid max-w-300 items-center gap-12 px-5 py-20 sm:px-8 lg:grid-cols-2 lg:gap-16 lg:py-28"
      >
        <AppScreen picture={appScreens.homeWithSos} preload={false} className="max-lg:order-last" />
        <div>
          <SectionHeading id="safety-title" title={home.safety.title} intro={home.safety.intro} />
          <ul className="mt-8 grid gap-6">
            {safetyPoints.map((s) => (
              <li key={s.title} className="flex gap-4">
                <span className="grid size-11 shrink-0 place-items-center rounded-xl bg-emerald/12 text-route dark:text-emerald">
                  <s.icon className="size-5.5" strokeWidth={1.75} aria-hidden />
                </span>
                <div>
                  <h3 className="text-lg font-semibold text-(--heading)">{s.title}</h3>
                  <p className="mt-1 text-[16px] leading-7 text-(--muted)">{s.body}</p>
                </div>
              </li>
            ))}
          </ul>
          <p className="mt-9">
            <ButtonLink href="/safety" size="lg" variant="secondary">
              How TroSky keeps you safe
            </ButtonLink>
          </p>
        </div>
      </section>

      <FaqSection
        title="Frequently asked questions"
        items={faqs("what-is-trosky", "different", "cost", "pay", "book-for-others", "where")}
        more={{ label: "View all questions", href: "/faq" }}
      />

      <GetTheApp body={home.getTheApp} phones />
    </>
  );
}
