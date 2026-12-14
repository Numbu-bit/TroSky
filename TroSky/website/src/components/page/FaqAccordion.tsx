"use client";

import * as Accordion from "@radix-ui/react-accordion";
import { Plus } from "lucide-react";
import type { Faq } from "@/content/faqs";

/**
 * Questions and answers as an accordion (Radix). Every answer is in the HTML,
 * and without JavaScript all of them are shown open, so the page reads fine
 * without it.
 */
export function FaqAccordion({ items }: { items: Faq[] }) {
  return (
    <Accordion.Root type="single" collapsible className="divide-y divide-(--border) border-y border-(--border)">
      {items.map((item) => (
        <Accordion.Item key={item.q} value={item.q}>
          <Accordion.Header>
            <Accordion.Trigger className="group flex w-full items-center justify-between gap-6 py-6 text-left text-lg font-semibold text-(--heading) transition-colors duration-150 hover:text-route dark:hover:text-emerald">
              <span data-faq-q>{item.q}</span>
              <Plus
                aria-hidden
                className="size-5 shrink-0 transition-transform duration-250 ease-out-soft group-data-[state=open]:rotate-45"
              />
            </Accordion.Trigger>
          </Accordion.Header>
          {/* hidden={false} overrides Radix's own `hidden`; .faq-answer hides
              closed answers only once JavaScript runs (globals.css). */}
          <Accordion.Content forceMount hidden={false} className="faq-answer accordion-content overflow-hidden">
            <p data-faq-a className="max-w-[65ch] pb-6 text-[16px] leading-7 text-(--muted)">
              {item.a}
            </p>
          </Accordion.Content>
        </Accordion.Item>
      ))}
    </Accordion.Root>
  );
}
