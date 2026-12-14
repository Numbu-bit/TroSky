import { ChevronRight } from "lucide-react";
import Link from "next/link";
import { breadcrumbLd, type Crumb } from "@/lib/structuredData";
import { JsonLd } from "./JsonLd";

/**
 * Visible breadcrumb trail plus matching BreadcrumbList structured data.
 * Pass the trail without Home; the last crumb is the current page.
 */
export function Breadcrumbs({ trail, className }: { trail: Crumb[]; className?: string }) {
  const crumbs = [{ name: "Home", href: "/" }, ...trail];
  return (
    <nav aria-label="Breadcrumb" className={className}>
      <ol className="flex flex-wrap items-center gap-1.5 text-sm text-(--muted)">
        {crumbs.map((c, i) => {
          const last = i === crumbs.length - 1;
          return (
            <li key={c.href} className="flex items-center gap-1.5">
              {last ? (
                <span aria-current="page" className="font-medium text-(--heading)">
                  {c.name}
                </span>
              ) : (
                <>
                  <Link href={c.href} className="link-grow hover:text-(--heading)">
                    {c.name}
                  </Link>
                  <ChevronRight className="size-3.5" aria-hidden />
                </>
              )}
            </li>
          );
        })}
      </ol>
      <JsonLd data={breadcrumbLd(crumbs)} />
    </nav>
  );
}
