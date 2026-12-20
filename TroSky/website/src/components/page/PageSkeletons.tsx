import type { ReactNode } from "react";
import interchange from "@/assets/photos/accra-interchange-from-above.webp";
import { Skeleton } from "@/components/ui/Skeleton";
import { whereWeRun } from "@/content/copy";
import { cn } from "@/lib/cn";
import { HeroPhoto } from "./HeroPicture";

/**
 * The pages that wait for the TroSky API, drawn in grey blocks. Each uses the
 * same containers, spacing and text sizes as its page, with sample text for
 * the size of the words, so nothing jumps when the content arrives. Change a
 * page's layout and change it here as well: skeletons.spec.ts compares the two.
 */

const CONTAINER = "mx-auto max-w-300 px-5 sm:px-8";

/** PageHero: breadcrumbs, heading, one sentence, and a button or a picture. */
function Hero({
  trail,
  title,
  lead,
  button = false,
  picture,
}: {
  trail: string[];
  title: string;
  lead: string;
  button?: boolean;
  picture?: ReactNode;
}) {
  return (
    <div className="pt-[calc(var(--nav-h)+32px)]">
      <div className={cn(CONTAINER, "grid items-center gap-12 pb-16 lg:pb-24", picture && "lg:grid-cols-[1.15fr_1fr]")}>
        <div className="min-w-0">
          <div className="mb-6 flex flex-wrap items-center gap-1.5 text-sm">
            {["Home", ...trail].map((crumb, i) => (
              // The room on the right is the arrow's. The last one is in medium
              // weight, like the page's: a little wider, so both wrap at the same names.
              <Skeleton key={crumb} className={i < trail.length ? "mr-5" : "font-medium"}>
                {crumb}
              </Skeleton>
            ))}
          </div>
          <div data-part="title" className="type-h1 max-w-[18ch]">
            <Skeleton>{title}</Skeleton>
          </div>
          <div data-part="lead" className="type-lead mt-6 max-w-[52ch]">
            <Skeleton>{lead}</Skeleton>
          </div>
          {button && <Skeleton className="mt-9 h-12 w-34 rounded-full" />}
        </div>
        {picture && (
          <div data-part="picture" className="min-w-0">
            {picture}
          </div>
        )}
      </div>
    </div>
  );
}

/** The "Get the app" box at the end of every page. */
function GetTheAppBox() {
  return (
    <div className={cn(CONTAINER, "pb-24 lg:pb-32")}>
      <div className="rounded-4xl border border-(--border) bg-(--surface) px-7 py-14 sm:px-14 lg:py-20">
        <div className="type-h2">
          <Skeleton>Get the app</Skeleton>
        </div>
        <div className="type-lead mt-4 max-w-xl">
          <Skeleton>
            Find a trotro, minibus or bus travelling in your direction, book one seat and pay only for the distance you
            travel.
          </Skeleton>
        </div>
        <Skeleton className="mt-10 h-13 max-w-100 rounded-2xl" />
      </div>
    </div>
  );
}

/** A form field: its label and its box. */
function Field({ label, className }: { label: string; className?: string }) {
  return (
    <div className={className}>
      <div className="text-sm">
        <Skeleton>{label}</Skeleton>
      </div>
      <Skeleton className="mt-2 h-12 rounded-2xl" />
    </div>
  );
}

/** One row of cards at every width: one on phones, two on tablets, three on desktops. */
const oneRow = ["", "max-sm:hidden", "max-lg:hidden"];

export function WhereWeRunSkeleton() {
  return (
    <>
      <Hero
        trail={["Where we operate"]}
        title="Where TroSky operates"
        lead={whereWeRun.note}
        // The photo does not wait for the API: it loads here, from its own blurred preview.
        picture={<HeroPhoto picture={{ src: interchange, alt: "", source: "" }} />}
      />
      <div className={cn(CONTAINER, "pb-20")}>
        <div className="type-h2">
          <Skeleton>Cities</Skeleton>
        </div>
        <div className="mt-8 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {oneRow.map((hidden) => (
            <div
              key={hidden}
              data-part="card"
              className={cn(
                "flex items-start gap-4 rounded-3xl border border-(--border) bg-(--surface-raised) p-6",
                hidden,
              )}
            >
              <Skeleton className="mt-0.5 size-6 shrink-0 rounded-full" />
              <div>
                <div className="text-lg">
                  <Skeleton>Accra</Skeleton>
                </div>
                <div className="text-sm">
                  <Skeleton>Greater Accra</Skeleton>
                </div>
                <div className="mt-2 text-sm">
                  <Skeleton>3 routes</Skeleton>
                </div>
              </div>
            </div>
          ))}
        </div>
      </div>
      <div className="bg-(--surface) py-20 lg:py-24">
        <div className="mx-auto max-w-190 px-5 sm:px-8">
          <div className="rounded-[28px] border border-(--border) p-6 sm:p-8">
            <div className="text-xl font-bold">
              <Skeleton>{whereWeRun.formTitle}</Skeleton>
            </div>
            <div className="mt-6 grid gap-5 sm:grid-cols-2">
              <Field label="Full name" />
              <Field label="City or town" />
              <Field label="Phone number or email address" className="sm:col-span-2" />
            </div>
            <Skeleton className="mt-17 h-12 w-full rounded-full sm:w-22" />
          </div>
        </div>
      </div>
      <div className={cn(CONTAINER, "grid gap-10 py-16 lg:grid-cols-[1fr_1.6fr] lg:gap-12 lg:py-24")}>
        <div className="type-h2 max-w-2xl">
          <Skeleton>Questions about where TroSky operates</Skeleton>
        </div>
        <div className="h-fit border-y border-(--border) py-6 text-lg">
          <Skeleton>Where can I use TroSky?</Skeleton>
        </div>
      </div>
      <GetTheAppBox />
    </>
  );
}

/** `name` is the city's, read from the page address: "Accra". */
export function CitySkeleton({ name }: { name: string }) {
  return (
    <>
      <Hero
        trail={["Where we operate", name]}
        title={`TroSky in ${name}`}
        lead={`This page lists the TroSky routes in ${name}, Greater Accra. ${whereWeRun.fareLine}`}
      />
      <div className={cn(CONTAINER, "pb-20")}>
        <div className="type-h3">
          <Skeleton>{`Routes in ${name}`}</Skeleton>
        </div>
        <div className="mt-6 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {[0, 1, 2].map((i) => (
            <div
              key={i}
              data-part="card"
              className="flex flex-col gap-4 rounded-3xl border border-(--border) bg-(--surface-raised) p-5"
            >
              <div className="text-[17px] leading-6">
                <Skeleton>Madina – Circle</Skeleton>
              </div>
              <Skeleton className="my-1.25 h-0.5" />
              <div className="flex justify-between gap-3 text-sm">
                <Skeleton>Madina Station</Skeleton>
                <Skeleton>Circle</Skeleton>
              </div>
              <div className="text-sm">
                <Skeleton>5 stops</Skeleton>
              </div>
            </div>
          ))}
        </div>
      </div>
      <GetTheAppBox />
    </>
  );
}

/**
 * `name` is the route's, read from the page address: "Madina Circle". The page
 * writes "Madina – Circle" and names the stops at both ends, so the samples
 * make room for the dash and for "Station".
 */
export function RouteSkeleton({ name }: { name: string }) {
  return (
    <>
      <Hero
        trail={["Where we operate", "Accra", name]}
        title={name.replace(" ", " – ")}
        lead={`This route runs from ${name.replace(/ (\S+)$/, " Station to $1")} Station and calls at 5 stops in Accra.`}
        button
      />
      <div className={cn(CONTAINER, "grid gap-12 pb-20 lg:grid-cols-[1.1fr_1fr]")}>
        <div>
          <div className="type-h3">
            <Skeleton>Stops on this route</Skeleton>
          </div>
          <div className="mt-6">
            {["Madina Station", "University Junction", "Okponglo", "Shiashie", "Circle"].map((stop) => (
              <div key={stop} data-part="stop" className="flex gap-4 pb-6 last:pb-0">
                <Skeleton className="mt-0.5 size-5.25 shrink-0 rounded-full" />
                <div>
                  <Skeleton>{stop}</Skeleton>
                  <div className="text-sm">
                    <Skeleton>Madina</Skeleton>
                  </div>
                </div>
              </div>
            ))}
          </div>
        </div>
        <div data-part="fare" className="h-fit rounded-[28px] border border-(--border) bg-(--surface) p-7 sm:p-8">
          <Skeleton className="size-8 rounded-full" />
          <div className="type-h3 mt-4">
            <Skeleton>What you pay</Skeleton>
          </div>
          <div className="mt-3 text-[17px] leading-8">
            <Skeleton>{whereWeRun.fareLine}</Skeleton>
          </div>
          <div className="mt-3 text-[16px] leading-7">
            <Skeleton>Departure times for this route are shown in the app when you search for a trip.</Skeleton>
          </div>
        </div>
      </div>
      <GetTheAppBox />
    </>
  );
}
