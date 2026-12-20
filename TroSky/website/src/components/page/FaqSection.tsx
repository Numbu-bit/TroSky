import Link from "next/link";
import type { Faq } from "@/content/faqs";
import { SectionHeading } from "@/components/sections/SectionHeading";
import { faqPageLd } from "@/lib/structuredData";
import { FaqAccordion } from "./FaqAccordion";
import { JsonLd } from "./JsonLd";

/**
 * Page template, part 4: FAQ accordion plus FAQPage structured data built
 * from the same items. One per page; pages with several FAQ lists (the help
 * centre) emit a single combined FAQPage themselves and pass structuredData={false}.
 */
export function FaqSection({
  id = "faq",
  title = "Frequently asked questions",
  intro,
  items,
  more,
  structuredData = true,
}: {
  id?: string;
  title?: string;
  intro?: string;
  items: Faq[];
  more?: { label: string; href: string };
  structuredData?: boolean;
}) {
  if (items.length === 0) return null;
  const headingId = `${id}-title`;
  return (
    <section
      id={id}
      aria-labelledby={headingId}
      className="mx-auto grid max-w-300 gap-10 px-5 py-16 sm:px-8 lg:grid-cols-[1fr_1.6fr] lg:gap-12 lg:py-24"
    >
      <div>
        <SectionHeading id={headingId} title={title} intro={intro} />
        {more && (
          <p className="mt-6 text-[16px]">
            <Link href={more.href} className="link-grow font-semibold text-route dark:text-emerald">
              {more.label}
            </Link>
          </p>
        )}
      </div>
      <FaqAccordion items={items} />
      {structuredData && <JsonLd data={faqPageLd(items)} />}
    </section>
  );
}
