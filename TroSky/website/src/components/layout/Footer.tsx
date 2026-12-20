import { MapPin } from "lucide-react";
import Link from "next/link";
import { facts } from "@/lib/facts";
import { footerMenu, site } from "@/lib/site";
import { Logo } from "./Logo";

const link = "link-grow text-[15px] text-white/75 hover:text-white";

/**
 * The footer: dark in both themes, with every page of the site in four columns
 * (`footerMenu` in site.ts). It is also the menu for visitors without
 * JavaScript (#site-map). The app stores, the privacy policy, the terms and
 * social accounts appear only once they exist (see site.ts and
 * docs/content-needed.md).
 */
export function Footer() {
  const stores = [
    site.playStoreUrl && { href: site.playStoreUrl, label: "Google Play" },
    site.appStoreUrl && { href: site.appStoreUrl, label: "App Store" },
  ].filter((s): s is { href: string; label: string } => Boolean(s));

  return (
    <footer className="bg-navy text-white dark:bg-night-2">
      <div className="mx-auto max-w-300 px-5 pt-16 pb-10 sm:px-8 lg:pt-20">
        <Link href="/" className="inline-block">
          <span className="sr-only">Home: </span>
          <Logo onDark />
        </Link>
        <p className="mt-6">
          <Link href="/help" className="link-grow text-[17px] font-medium">
            Visit the help centre
          </Link>
        </p>

        <nav id="site-map" aria-label="Site map" className="mt-14 grid grid-cols-2 gap-x-6 gap-y-12 lg:grid-cols-4">
          {footerMenu.map((column) => (
            <div key={column.title}>
              <h2 className="text-lg font-semibold">{column.title}</h2>
              <ul className="mt-5 space-y-4">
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

        <div className="mt-16 flex flex-wrap items-center justify-between gap-x-8 gap-y-5">
          <Link
            href="/where-we-run"
            className="inline-flex h-10 items-center gap-2 rounded-lg bg-white/10 px-4 text-[15px] font-medium transition-colors duration-150 hover:bg-white/15"
          >
            <MapPin className="size-4" aria-hidden />
            {facts.country}
            <span className="sr-only">: see where TroSky operates</span>
          </Link>
          {stores.length > 0 && (
            <ul aria-label="Get the app" className="flex flex-wrap gap-x-6 gap-y-2">
              {stores.map((s) => (
                <li key={s.href}>
                  <a href={s.href} className={link}>
                    {s.label}
                  </a>
                </li>
              ))}
            </ul>
          )}
          {site.socials.length > 0 && (
            <ul aria-label="TroSky on social media" className="flex flex-wrap gap-x-6 gap-y-2">
              {site.socials.map((s) => (
                <li key={s.href}>
                  <a href={s.href} rel="me noopener" target="_blank" className={link}>
                    {s.label}
                  </a>
                </li>
              ))}
            </ul>
          )}
        </div>

        <div className="mt-8 flex flex-col gap-4 border-t border-white/15 pt-8 text-sm text-white/75 sm:flex-row sm:flex-wrap sm:items-center sm:justify-between">
          <p>© {new Date().getFullYear()} TroSky</p>
          {site.legal.length > 0 && (
            <ul aria-label="Legal" className="flex flex-wrap gap-x-8 gap-y-2">
              {site.legal.map((l) => (
                <li key={l.href}>
                  <Link href={l.href} className="link-grow hover:text-white">
                    {l.label}
                  </Link>
                </li>
              ))}
            </ul>
          )}
        </div>
      </div>
    </footer>
  );
}
