import type { MetadataRoute } from "next";
import { api, safe } from "@/lib/api/client";
import { absoluteUrl } from "@/lib/structuredData";

/** Re-built at most every five minutes, like the city and route pages. */
export const revalidate = 300;

/** Every page in the menu and footer. */
const STATIC_PAGES = [
  "/",
  "/about",
  "/how-it-works",
  "/fares",
  "/safety",
  "/where-we-run",
  "/drive",
  "/drive/sign-up",
  "/fleet-owners",
  "/fleet-owners/sign-up",
  "/faq",
  "/help",
  "/contact",
  "/community-guidelines",
  "/delete-account",
  "/security",
];

/** Static pages plus every published city and route. Unpublished data never appears. */
export default async function sitemap(): Promise<MetadataRoute.Sitemap> {
  const cities = (await safe(api.cities())) ?? [];
  const details = await Promise.all(cities.map((c) => safe(api.city(c.slug))));
  const routes = details.flatMap((d) => d?.routes ?? []);
  return [
    ...STATIC_PAGES.map((path) => ({ url: absoluteUrl(path) })),
    ...cities.map((c) => ({ url: absoluteUrl(`/where-we-run/${c.slug}`) })),
    ...routes.map((r) => ({ url: absoluteUrl(`/routes/${r.slug}`) })),
  ];
}
