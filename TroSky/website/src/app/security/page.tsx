import { KeyRound, Mail } from "lucide-react";
import type { Metadata } from "next";
import Link from "next/link";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { ListCards } from "@/components/page/ListCards";
import { NoteBox } from "@/components/page/NoteBox";
import { PageHero } from "@/components/page/PageHero";
import { security } from "@/content/policies";
import { pageMeta } from "@/lib/meta";
import { site } from "@/lib/site";

export const metadata: Metadata = pageMeta({
  title: "Report a security problem",
  description: "How to tell the TroSky team about a security weakness in the TroSky app, website or server.",
  path: "/security",
});

/** The disclosure policy that /.well-known/security.txt points to. */
export default function SecurityPage() {
  return (
    <>
      <PageHero
        above={<Breadcrumbs trail={[{ name: "Report a security problem", href: "/security" }]} />}
        title={security.title}
        lead={security.lead}
      />
      <div className="mx-auto grid max-w-300 gap-6 px-5 pb-28 sm:px-8">
        <NoteBox id="how-to-report" icon={Mail} title="How to report it">
          <p>
            {site.supportEmail ? (
              <>
                Send an email to{" "}
                <a
                  href={`mailto:${site.supportEmail}?subject=${encodeURIComponent("Security report")}`}
                  className="link-grow font-semibold break-words text-(--heading)"
                >
                  {site.supportEmail}
                </a>{" "}
                with “Security report” as the subject.
              </>
            ) : (
              <>
                Please use the{" "}
                <Link href="/contact" className="link-grow font-semibold text-route dark:text-emerald">
                  contact form
                </Link>
                .
              </>
            )}{" "}
            {security.note}
          </p>
        </NoteBox>
        <ListCards
          level={2}
          cards={[
            { id: "what-to-send", title: security.include.title, items: security.include.items },
            { id: "please-do-not", title: security.rules.title, items: security.rules.items, mark: "cross" },
          ]}
        />
        <NoteBox id="your-account" icon={KeyRound} title={security.account.title}>
          <p>{security.account.body}</p>
        </NoteBox>
      </div>
    </>
  );
}
