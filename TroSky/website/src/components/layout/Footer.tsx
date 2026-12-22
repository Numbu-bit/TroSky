import { Mail, MapPin, Phone } from "lucide-react";
import Link from "next/link";
import { facts } from "@/lib/facts";
import { footerMenu, site } from "@/lib/site";
import { Logo } from "./Logo";

/* Light in the light theme, navy in the dark theme, where the dark values
   are the ones the footer always had. */
const soft = "text-(--muted) dark:text-white/75";
const rule = "border-(--border) dark:border-white/20";
const link = `link-grow text-[15px] ${soft} hover:text-(--heading)`;
const tile =
  "grid size-11 place-items-center rounded-xl border border-(--border) bg-(--surface-raised) text-(--heading) transition-colors duration-150 hover:border-navy/35 " +
  "dark:border-white/20 dark:bg-transparent dark:hover:border-white/45 dark:hover:bg-white/10";

/**
 * The footer: TroSky and how to reach it on the left, every page of the site in
 * four columns on the right (`footerMenu` in site.ts), and one line below. It
 * follows the theme: a light grey card in the light theme, navy in the dark
 * one. A card on desktop, the full width of the screen on smaller ones. It is
 * also the menu for visitors without JavaScript (#site-map). The app stores,
 * the privacy policy, the terms and social accounts appear only once they
 * exist (see site.ts and docs/content-needed.md).
 */
export function Footer() {
  const reach = [
    ...(site.supportEmail
      ? [{ href: `mailto:${site.supportEmail}`, label: `Email the TroSky team at ${site.supportEmail}`, icon: Mail }]
      : []),
    ...(site.supportPhone
      ? [
          {
            href: `tel:${site.supportPhone.replace(/\s/g, "")}`,
            label: `Call the TroSky team on ${site.supportPhone}`,
            icon: Phone,
          },
        ]
      : []),
  ];
  const elsewhere = [
    ...(site.playStoreUrl ? [{ href: site.playStoreUrl, label: "Google Play" }] : []),
    ...(site.appStoreUrl ? [{ href: site.appStoreUrl, label: "App Store" }] : []),
    ...site.socials,
  ];

  return (
    <footer className="relative isolate text-(--heading) lg:pb-4">
      {/* The card. The text keeps the page's own left edge, whatever the card's. */}
      <div
        aria-hidden
        className="absolute inset-0 -z-10 rounded-t-[28px] border-t border-(--border) bg-(--surface) lg:inset-x-4 lg:bottom-4 lg:rounded-[32px] lg:border"
      />
      <div className="mx-auto max-w-300 px-5 pt-14 pb-8 sm:px-8 lg:pt-16">
        <div className="grid gap-y-12 lg:grid-cols-[15rem_minmax(0,1fr)] lg:gap-x-12 xl:grid-cols-[17rem_minmax(0,1fr)] xl:gap-x-16">
          <div>
            <Link href="/" className="inline-block">
              <span className="sr-only">Home: </span>
              <Logo preload={false} />
            </Link>
            <p className={`mt-5 max-w-[34ch] text-[15px] leading-6 ${soft}`}>
              TroSky is {facts.country}’s shared transport app. Book one seat and pay only for the distance you travel.
            </p>
            {reach.length > 0 && (
              <ul aria-label="Contact TroSky" className="mt-6 flex gap-3">
                {reach.map(({ href, label, icon: Icon }) => (
                  <li key={href}>
                    <a href={href} aria-label={label} title={label} className={tile}>
                      <Icon className="size-5" strokeWidth={1.75} aria-hidden />
                    </a>
                  </li>
                ))}
              </ul>
            )}
            {elsewhere.length > 0 && (
              <ul aria-label="TroSky elsewhere" className="mt-6 flex flex-wrap gap-x-5 gap-y-2">
                {elsewhere.map((s) => (
                  <li key={s.href}>
                    <a href={s.href} rel="me noopener" target="_blank" className={link}>
                      {s.label}
                    </a>
                  </li>
                ))}
              </ul>
            )}
          </div>

          <nav
            id="site-map"
            aria-label="Site map"
            className={`grid grid-cols-2 gap-x-6 gap-y-10 md:grid-cols-[repeat(4,auto)] md:justify-between lg:border-l lg:pl-12 xl:pl-16 ${rule}`}
          >
            {footerMenu.map((column) => (
              <div key={column.title}>
                <h2 className="text-[17px] font-semibold">{column.title}</h2>
                <ul className="mt-5 space-y-3.5">
                  {column.links.map((l) => (
                    <li key={l.href}>
                      <Link href={l.href} className={link}>
                        {l.label}
                      </Link>
                    </li>
                  ))}
                </ul>
              </div>
            ))}
          </nav>
        </div>

        {/* The space on the right keeps these links clear of the back-to-top button (BackToTop.tsx). */}
        <div
          className={`mt-12 flex flex-col gap-4 border-t pt-6 text-sm sm:flex-row sm:flex-wrap sm:items-center sm:justify-between sm:pr-16 min-[1400px]:pr-0 ${rule} ${soft}`}
        >
          <p>© {new Date().getFullYear()} TroSky. All rights reserved.</p>
          <ul aria-label="Legal and location" className="flex flex-wrap items-center gap-x-8 gap-y-2">
            {site.legal.map((l) => (
              <li key={l.href}>
                <Link href={l.href} className="link-grow hover:text-(--heading)">
                  {l.label}
                </Link>
              </li>
            ))}
            <li className="flex">
              <Link href="/where-we-run" className="link-grow inline-flex items-center gap-1.5 hover:text-(--heading)">
                <MapPin className="size-4" aria-hidden />
                {facts.country}
                <span className="sr-only">: see where TroSky operates</span>
              </Link>
            </li>
          </ul>
        </div>
      </div>
    </footer>
  );
}
