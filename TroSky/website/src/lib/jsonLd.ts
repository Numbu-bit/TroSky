/**
 * Serialise structured data for a `<script type="application/ld+json">` tag.
 *
 * JSON.stringify does not escape `<`, so text containing `</script>` (a route
 * name from the API, for example) would close the script element early and the
 * rest would be parsed as HTML. Escaping `<` as `<` leaves the JSON
 * unchanged for parsers and makes that impossible (see the Next.js JSON-LD guide).
 */
export function jsonLd(data: unknown): string {
  return JSON.stringify(data).replace(/</g, "\\u003c");
}
