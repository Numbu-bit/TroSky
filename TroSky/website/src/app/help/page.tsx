import { MessageCircle, Search } from "lucide-react";
import type { Metadata } from "next";
import Form from "next/form";
import Link from "next/link";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { FaqSection } from "@/components/page/FaqSection";
import { HeroPhoto } from "@/components/page/HeroPicture";
import { JsonLd } from "@/components/page/JsonLd";
import { PageHero } from "@/components/page/PageHero";
import { Button } from "@/components/ui/Button";
import { allFaqs, faqGroups, faqs, type FaqEntry } from "@/content/faqs";
import { photos } from "@/content/pictures";
import { pageMeta } from "@/lib/meta";
import { faqPageLd } from "@/lib/structuredData";

type Props = { searchParams: Promise<{ q?: string | string[] }> };

function readQuery(raw: string | string[] | undefined): string {
  const q = Array.isArray(raw) ? raw[0] : raw;
  return (q ?? "").trim().slice(0, 100);
}

export async function generateMetadata({ searchParams }: Props): Promise<Metadata> {
  const q = readQuery((await searchParams).q);
  return {
    ...pageMeta({
      title: "Help centre",
      description:
        "Find answers to common questions from TroSky passengers, drivers and fleet owners, and learn how to make a complaint.",
      path: "/help",
    }),
    // Search results are not a page of their own.
    ...(q ? { robots: { index: false, follow: true } } : {}),
  };
}

/** The in-app route for complaints and support, as the content doc puts it. */
const inApp = faqs("contact")[0];

/** Top questions per audience; the full list is on /faq. */
const blocks = [
  {
    id: "passengers",
    title: "Passengers",
    items: faqs("what-is-trosky", "cost", "pay", "board", "cancel", "money-back"),
    more: { label: "View all passenger questions", href: "/faq#passengers" },
  },
  {
    id: "drivers",
    title: "Drivers",
    items: faqs("become-driver", "driver-pay", "one-account"),
    more: { label: "Drive with TroSky", href: "/drive" },
  },
  {
    id: "owners",
    title: "Fleet owners",
    items: faqs("owners-join"),
    more: { label: "Sign up as a fleet owner", href: "/fleet-owners/sign-up" },
  },
];

const groupTitle = new Map(faqGroups.flatMap((g) => g.entries.map((e) => [e.id, g.title] as const)));

/** Questions whose text contains every word of the query. */
function search(query: string): FaqEntry[] {
  const words = query.toLowerCase().split(/\s+/).filter(Boolean);
  return allFaqs.filter((f) => {
    const text = `${f.q} ${f.a}`.toLowerCase();
    return words.every((w) => text.includes(w));
  });
}

export default async function HelpPage({ searchParams }: Props) {
  const q = readQuery((await searchParams).q);
  const results = q ? search(q) : null;

  return (
    <>
      <PageHero
        above={<Breadcrumbs trail={[{ name: "Help centre", href: "/help" }]} />}
        title="How can we help?"
        lead="Find answers to common questions from passengers, drivers and fleet owners."
        art={<HeroPhoto picture={photos.whiteCoach} position="50% 55%" />}
      >
        <Form action="/help" role="search" className="mt-9 flex max-w-xl flex-col gap-3 sm:flex-row">
          <label htmlFor="help-q" className="sr-only">
            Search help
          </label>
          <div className="relative flex-1">
            <Search
              className="pointer-events-none absolute left-4 top-1/2 size-5 -translate-y-1/2 text-(--muted)"
              aria-hidden
            />
            <input
              id="help-q"
              name="q"
              type="search"
              defaultValue={q}
              maxLength={100}
              placeholder="Search, for example: cancel"
              className="h-12 w-full rounded-full border border-(--border) bg-(--surface-raised) pl-12 pr-4 text-[16px] text-(--heading) transition-colors duration-150 placeholder:text-(--muted) focus:border-emerald"
            />
          </div>
          <Button type="submit" size="lg">
            Search
          </Button>
        </Form>
      </PageHero>

      <section aria-labelledby="in-app-title" className="mx-auto max-w-300 px-5 pb-4 sm:px-8">
        <div className="flex flex-col gap-6 rounded-[28px] border border-(--border) bg-(--surface) p-7 sm:flex-row sm:p-10">
          <MessageCircle className="size-10 shrink-0 text-route dark:text-emerald" strokeWidth={1.5} aria-hidden />
          <div>
            <h2 id="in-app-title" className="type-h3 text-(--heading)">
              Do you need help with a trip?
            </h2>
            <p className="mt-3 max-w-[65ch] text-[17px] leading-8 text-(--text)">{inApp.a}</p>
            <p className="mt-3 max-w-[65ch] text-[16px] leading-7 text-(--muted)">
              For a general question, you can also{" "}
              <Link href="/contact" className="link-grow font-semibold text-route dark:text-emerald">
                send us a message
              </Link>
              .
            </p>
          </div>
        </div>
      </section>

      {results ? (
        <section aria-labelledby="results-title" className="mx-auto max-w-300 px-5 py-16 sm:px-8">
          <h2 id="results-title" className="type-h3 text-(--heading)" aria-live="polite">
            {results.length === 0
              ? `No answers match “${q}”`
              : `${results.length} ${results.length === 1 ? "answer" : "answers"} for “${q}”`}
          </h2>
          {results.length === 0 ? (
            <p className="mt-4 max-w-[60ch] text-[16px] leading-7 text-(--muted)">
              Please try other words,{" "}
              <Link href="/faq" className="link-grow font-semibold text-route dark:text-emerald">
                view all questions
              </Link>{" "}
              or{" "}
              <Link href="/contact" className="link-grow font-semibold text-route dark:text-emerald">
                send us a message
              </Link>
              .
            </p>
          ) : (
            <>
              <ul className="mt-8 divide-y divide-(--border) border-y border-(--border)">
                {results.map((r) => (
                  <li key={r.id} className="py-6">
                    <p className="text-sm font-semibold text-route dark:text-emerald">{groupTitle.get(r.id)}</p>
                    <h3 className="mt-1 text-lg font-semibold text-(--heading)">{r.q}</h3>
                    <p className="mt-2 max-w-[65ch] text-[16px] leading-7 text-(--muted)">{r.a}</p>
                  </li>
                ))}
              </ul>
              <p className="mt-6">
                <Link href="/help" className="link-grow font-semibold text-route dark:text-emerald">
                  Back to the help centre
                </Link>
              </p>
            </>
          )}
        </section>
      ) : (
        <div>
          {blocks.map((b) => (
            <FaqSection key={b.id} id={b.id} title={b.title} items={b.items} more={b.more} structuredData={false} />
          ))}
          <JsonLd data={faqPageLd(blocks.flatMap((b) => b.items))} />
        </div>
      )}
    </>
  );
}
