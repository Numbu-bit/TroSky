import { jsonLd } from "@/lib/jsonLd";

/** Structured data for search engines. Always escaped through jsonLd(). */
export function JsonLd({ data }: { data: unknown }) {
  return <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: jsonLd(data) }} />;
}
