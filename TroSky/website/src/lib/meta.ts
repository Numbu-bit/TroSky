import type { Metadata } from "next";
import { site } from "./site";

/**
 * The preview image, 1200 x 630, drawn by `npm run og:image`. Set on every
 * page: a page that sets its own `openGraph` replaces the layout's, image
 * included.
 */
const previewImage = {
  url: "/brand/link-preview-2.png",
  width: 1200,
  height: 630,
  type: "image/png",
  alt: `${site.defaultTitle} Find a trotro, minibus or bus travelling in your direction and pay only for the distance you travel.`,
};

/** The preview tags for one page: Open Graph (WhatsApp, Facebook, LinkedIn) and X. */
function preview(title: string, description: string, path?: string): Pick<Metadata, "openGraph" | "twitter"> {
  return {
    openGraph: {
      type: "website",
      siteName: site.name,
      locale: "en_GH",
      ...(path ? { url: path } : {}),
      title,
      description,
      images: [previewImage],
    },
    twitter: { card: "summary_large_image", title, description, images: [previewImage] },
  };
}

/**
 * A page's title, description and address, for search results and for link
 * previews (WhatsApp, Facebook, X, LinkedIn). Every page builds its metadata
 * with this, so each preview carries the page's own title and description.
 * Every page shares one preview image (`previewImage`).
 *
 * `title` is the page's own title; the layout's template adds "| TroSky" in
 * the browser tab, and the preview title gets the same ending here. Leave it
 * out for the home page, which uses the site's default title.
 */
export function pageMeta({
  title,
  description,
  path,
}: {
  title?: string;
  description: string;
  path: string;
}): Metadata {
  return {
    ...(title ? { title } : {}),
    description,
    alternates: { canonical: path },
    ...preview(title ? `${title} | ${site.name}` : site.defaultTitle, description, path),
  };
}

/** The layout's defaults, for pages that set none (the 404 and error pages). */
export const siteMeta = preview(site.defaultTitle, site.description);
