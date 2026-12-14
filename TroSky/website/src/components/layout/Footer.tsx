import Link from "next/link";
import { whereWeRun } from "@/content/copy";
import { site, siteMenu } from "@/lib/site";
import { Logo } from "./Logo";

/**
 * The footer repeats the header's site map in columns (both read `siteMenu`),
 * so it is also the menu for visitors without JavaScript (#site-map). The
 * privacy policy, terms and social accounts appear only once they exist
 * (see site.ts and docs/content-needed.md).
 */
export function Footer() {
  return (
    <footer className="border-t border-(--border) bg-(--surface)">
      <div className="mx-auto grid max-w-300 gap-12 px-5 py-16 sm:px-8 lg:grid-cols-[1fr_2.4fr]">
        <div className="max-w-xs">
          <Logo />
          <p className="mt-5 text-[15px] leading-7 text-(--muted)">{site.tagline}</p>
          <p className="mt-2 text-[15px] leading-7 text-(--muted)">{whereWeRun.note}</p>
        </div>
        <nav
          id="site-map"
          aria-label="Site map"
          className="grid grid-cols-2 gap-8 sm:grid-cols-[repeat(auto-fit,minmax(150px,1fr))]"
        >
          {siteMenu.map((tab) => (
            <div key={tab.id}>
              <h2 className="text-sm font-semibold text-(--heading)">{tab.title}</h2>
              <ul className="mt-4 space-y-3">
                {tab.links.map((link) => (
                  <li key={link.href}>
                    <Link href={link.href} className="link-grow text-[15px] text-(--muted) hover:text-(--heading)">
                      {link.title}
                    </Link>
                  </li>
                ))}
              </ul>
            </div>
          ))}
        </nav>
      </div>
      <div className="border-t border-(--border)">
        <div className="mx-auto flex max-w-300 flex-col gap-4 px-5 py-6 text-sm text-(--muted) sm:flex-row sm:flex-wrap sm:items-center sm:justify-between sm:px-8">
          <p>© {new Date().getFullYear()} TroSky</p>
          {site.legal.length > 0 && (
            <ul aria-label="Legal" className="flex flex-wrap gap-x-6 gap-y-2">
              {site.legal.map((l) => (
                <li key={l.href}>
                  <Link href={l.href} className="link-grow hover:text-(--heading)">
                    {l.label}
                  </Link>
                </li>
              ))}
            </ul>
          )}
          {site.socials.length > 0 && (
            <ul aria-label="TroSky on social media" className="flex flex-wrap gap-x-6 gap-y-2">
              {site.socials.map((s) => (
                <li key={s.href}>
                  <a href={s.href} rel="me noopener" target="_blank" className="link-grow hover:text-(--heading)">
                    {s.label}
                  </a>
                </li>
              ))}
            </ul>
          )}
        </div>
      </div>
    </footer>
  );
}
