import type { Metadata } from "next";
import Link from "next/link";
import { ContactForm } from "@/components/forms/ContactForm";
import { Breadcrumbs } from "@/components/page/Breadcrumbs";
import { faqs } from "@/content/faqs";
import { site } from "@/lib/site";
import { pageMeta } from "@/lib/meta";

export const metadata: Metadata = pageMeta({
  title: "Contact us",
  description: "Send the TroSky team a general question. For help with a trip, open Help in the TroSky app.",
  path: "/contact",
});

const inApp = faqs("contact")[0];

export default function ContactPage() {
  return (
    <div className="mx-auto grid max-w-300 gap-14 px-5 pb-28 pt-[calc(var(--nav-h)+32px)] sm:px-8 lg:grid-cols-[1fr_1.3fr]">
      <div>
        <Breadcrumbs trail={[{ name: "Contact", href: "/contact" }]} className="mb-6" />
        <h1 id="page-title" className="type-h1 text-(--heading)">
          Contact TroSky
        </h1>
        <p className="type-lead mt-6 max-w-[42ch] text-(--muted)">
          Send the TroSky team a general question. We will reply by phone or email.
        </p>
        <ul className="mt-8 grid max-w-[46ch] gap-4 text-[16px] leading-7 text-(--text)">
          <li>
            <strong className="text-(--heading)">Help with a trip:</strong> {inApp.a}
          </li>
          <li>
            <strong className="text-(--heading)">Do you own vehicles?</strong>{" "}
            <Link href="/fleet-owners/sign-up" className="link-grow font-semibold text-route dark:text-emerald">
              Sign up as a fleet owner
            </Link>
          </li>
          <li>
            <strong className="text-(--heading)">Would you like to drive with TroSky?</strong>{" "}
            <Link href="/drive/sign-up" className="link-grow font-semibold text-route dark:text-emerald">
              Sign up to drive
            </Link>
          </li>
        </ul>
        {(site.supportEmail || site.supportPhone) && (
          <dl className="mt-8 space-y-4 text-[16px]">
            {site.supportEmail && (
              <div>
                <dt className="text-sm text-(--muted)">Email</dt>
                <dd>
                  <a href={`mailto:${site.supportEmail}`} className="link-grow font-semibold text-(--heading)">
                    {site.supportEmail}
                  </a>
                </dd>
              </div>
            )}
            {site.supportPhone && (
              <div>
                <dt className="text-sm text-(--muted)">Phone</dt>
                <dd>
                  <a
                    href={`tel:${site.supportPhone.replace(/\s/g, "")}`}
                    className="link-grow font-semibold text-(--heading)"
                  >
                    {site.supportPhone}
                  </a>
                </dd>
              </div>
            )}
          </dl>
        )}
      </div>
      <div>
        <ContactForm />
      </div>
    </div>
  );
}
