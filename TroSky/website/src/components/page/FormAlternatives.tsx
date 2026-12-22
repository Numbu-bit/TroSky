import { Mail, Phone } from "lucide-react";
import Link from "next/link";
import { buttonClass } from "@/components/ui/Button";
import { site } from "@/lib/site";

/**
 * Under a sign-up form: the other ways in. Calling or emailing the TroSky team
 * (where a log-in screen would offer Google or Apple), then a line to the
 * other sign-up page (where it would say "Don't have an account? Sign up").
 * The phone and email appear only once they exist (site.ts).
 */
export function FormAlternatives({
  question,
  link,
}: {
  /** E.g. "Do you own vehicles?" */
  question: string;
  link: { label: string; href: string };
}) {
  const ways = [
    ...(site.supportPhone
      ? [
          {
            href: `tel:${site.supportPhone.replace(/\s/g, "")}`,
            text: "Call us",
            more: ` on ${site.supportPhone}`,
            icon: Phone,
          },
        ]
      : []),
    ...(site.supportEmail
      ? [
          {
            href: `mailto:${site.supportEmail}`,
            text: "Email us",
            more: ` at ${site.supportEmail}`,
            icon: Mail,
          },
        ]
      : []),
  ];

  return (
    <div className="mt-8">
      {ways.length > 0 && (
        <>
          <p className="flex items-center gap-4 text-sm text-(--muted)">
            <span aria-hidden className="h-px flex-1 bg-(--border)" />
            Or talk to the TroSky team
            <span aria-hidden className="h-px flex-1 bg-(--border)" />
          </p>
          <ul className="mt-4 grid grid-cols-2 gap-3">
            {ways.map(({ href, text, more, icon: Icon }) => (
              <li key={href}>
                <a href={href} title={text + more} className={buttonClass("secondary", "md", "w-full")}>
                  <Icon className="size-4.5" strokeWidth={1.75} aria-hidden />
                  {text}
                  {/* Screen readers hear the number or address; the button shows it on hover. */}
                  <span className="sr-only">{more}</span>
                </a>
              </li>
            ))}
          </ul>
        </>
      )}
      <p className="mt-6 text-center text-[15px] text-(--muted)">
        {question}{" "}
        <Link href={link.href} className="link-grow font-semibold text-route dark:text-emerald">
          {link.label}
        </Link>
      </p>
    </div>
  );
}
