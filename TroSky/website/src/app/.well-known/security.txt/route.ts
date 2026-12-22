import { site } from "@/lib/site";
import { absoluteUrl } from "@/lib/structuredData";

/** Written at build time, so a site nobody has rebuilt for this long stops vouching for its contact. */
const VALID_DAYS = 180;

export const dynamic = "force-static";

/** Where to report a security problem, for researchers and their tools (RFC 9116). */
export function GET() {
  const expires = new Date(Date.now() + VALID_DAYS * 24 * 60 * 60 * 1000);
  const lines = [
    // The first contact is the preferred one; at least one is required.
    ...(site.supportEmail ? [`Contact: mailto:${site.supportEmail}`] : []),
    `Contact: ${absoluteUrl("/security")}`,
    `Expires: ${expires.toISOString()}`,
    "Preferred-Languages: en",
    `Canonical: ${absoluteUrl("/.well-known/security.txt")}`,
    `Policy: ${absoluteUrl("/security")}`,
  ];
  return new Response(`${lines.join("\n")}\n`, { headers: { "Content-Type": "text/plain; charset=utf-8" } });
}
