import {
  ArrowRight,
  Banknote,
  CalendarCheck,
  CalendarClock,
  CircleHelp,
  ClipboardCheck,
  Clock,
  Compass,
  Lightbulb,
  MessagesSquare,
  ShieldCheck,
  Target,
  UsersRound,
} from "lucide-react";
import type { Metadata } from "next";
import Link from "next/link";
import { BenefitCards } from "@/components/page/BenefitCards";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { FeatureGrid } from "@/components/page/FeatureGrid";
import { HeroPhoto } from "@/components/page/HeroPicture";
import { PageHero } from "@/components/page/PageHero";
import { RouteSteps } from "@/components/page/RouteSteps";
import { GetTheApp } from "@/components/sections/GetTheApp";
import { SectionHeading } from "@/components/sections/SectionHeading";
import { ButtonLink } from "@/components/ui/Button";
import { about } from "@/content/copy";
import { photos } from "@/content/pictures";
import { pageMeta } from "@/lib/meta";

export const metadata: Metadata = pageMeta({
  title: "About us",
  description:
    "Learn why we started TroSky, what our name means, and our mission, vision, values and plan for shared transport in Ghana.",
  path: "/about",
});

const whyIcons = [Clock, CalendarClock, Banknote, CircleHelp];
const missionIcons = [Target, Compass];
const valueIcons = [ShieldCheck, CalendarCheck, UsersRound, Lightbulb, ClipboardCheck];

export default function AboutPage() {
  return (
    <>
      <PageHero
        above={<Breadcrumbs trail={[{ name: about.title, href: "/about" }]} />}
        title={about.title}
        lead={about.lead}
        art={<HeroPhoto picture={photos.whiteMinibus} />}
      />

      <FeatureGrid
        id="why-trosky"
        title={about.why.title}
        intro={about.why.intro}
        columns={2}
        items={about.why.items.map((w, i) => ({ ...w, icon: whyIcons[i] }))}
        after={
          <>
            <p>{about.why.after}</p>
            <ul className="mt-5 flex flex-wrap gap-x-8 gap-y-3">
              {about.why.links.map((l) => (
                <li key={l.href}>
                  <Link
                    href={l.href}
                    className="link-grow inline-flex items-center gap-1.5 font-semibold text-route dark:text-emerald"
                  >
                    {l.label}
                    <ArrowRight className="size-4" aria-hidden />
                  </Link>
                </li>
              ))}
            </ul>
          </>
        }
      />

      <section
        id="our-name"
        aria-labelledby="our-name-title"
        className="scroll-mt-24 bg-navy py-20 text-white lg:py-24 dark:bg-night-2"
      >
        <div className="mx-auto max-w-300 px-5 sm:px-8">
          <SectionHeading id="our-name-title" invert title={about.name.title} intro={about.name.body} />
        </div>
      </section>

      <BenefitCards
        id="mission-and-vision"
        title={about.mission.title}
        items={about.mission.items.map((m, i) => ({ ...m, icon: missionIcons[i] }))}
        className="lg:pb-16"
      />

      <FeatureGrid
        id="values"
        title={about.values.title}
        items={about.values.items.map((v, i) => ({ ...v, icon: valueIcons[i] }))}
        className="pt-4 lg:pt-8"
      />

      <RouteSteps id="plan" title={about.plan.title} steps={about.plan.steps} note={about.plan.note} />

      <section
        id="work-with-us"
        aria-labelledby="work-with-us-title"
        className="mx-auto max-w-300 scroll-mt-24 px-5 py-20 sm:px-8 lg:py-24"
      >
        <div className="flex flex-col gap-6 rounded-[28px] border border-(--border) p-7 sm:flex-row sm:p-10">
          <MessagesSquare className="size-10 shrink-0 text-route dark:text-emerald" strokeWidth={1.5} aria-hidden />
          <div className="min-w-0">
            <h2 id="work-with-us-title" className="type-h3 text-(--heading)">
              {about.workWithUs.title}
            </h2>
            <p className="mt-3 max-w-[65ch] text-[17px] leading-8 text-(--text)">{about.workWithUs.body}</p>
            <div className="mt-6 flex flex-wrap gap-3">
              {about.workWithUs.links.map((l, i) => (
                <ButtonLink key={l.href} href={l.href} variant={i === 0 ? "primary" : "secondary"}>
                  {l.label}
                </ButtonLink>
              ))}
            </div>
          </div>
        </div>
      </section>

      <GetTheApp />
    </>
  );
}
