import fs from "node:fs";
import path from "node:path";

/** What the crawl records about one page. */
export type CrawledPage = {
  /** Path and query, e.g. "/help?q=fare". */
  url: string;
  status: number;
  /** Internal link targets (path and query, no hash). */
  links: string[];
  /** Links with a hash: [path and query, id]. */
  anchors: [string, string][];
  /** href values that go nowhere: "#", "", "javascript:". */
  badHrefs: string[];
  ids: string[];
  title: string;
  description: string | null;
  canonical: string | null;
  /** Link-preview tags: og:* and twitter:* names, each with its first value. */
  social: Record<string, string>;
  noindex: boolean;
  h1Count: number;
  /** Parsed JSON-LD blocks; null for a block that is not valid JSON. */
  jsonLd: (Record<string, unknown> | null)[];
  /** Text of the first h1. */
  h1: string;
  /** Visible FAQ questions and answers. */
  faqs: { q: string; a: string }[];
  /**
   * What a reader or search engine sees, one block per line: body text,
   * alt text, labels, title and meta description (scripts and styles removed).
   */
  text: string;
  /** Pages that link here. */
  from: string[];
};

export const CRAWL_FILE = path.join(__dirname, ".crawl.json");

export function readCrawl(): CrawledPage[] {
  return JSON.parse(fs.readFileSync(CRAWL_FILE, "utf8")) as CrawledPage[];
}

/** One page per canonical URL: drops query-string variants such as /help?q=. */
export function canonicalPages(pages: CrawledPage[]): CrawledPage[] {
  return pages.filter((p) => p.status === 200 && !p.url.includes("?"));
}

/** Dynamic routes whose pages share one template. */
const TEMPLATES = [/^\/routes\/[^/]+$/, /^\/stops\/[^/]+$/, /^\/where-we-run\/[^/]+$/];

/**
 * Every page, except that pages built from the same template (routes, stops,
 * cities) are sampled: the first few of each, plus every noindex page.
 */
export function templateSample(pages: CrawledPage[], perTemplate = 4): CrawledPage[] {
  const counts = new Map<RegExp, number>();
  return pages.filter((p) => {
    const t = TEMPLATES.find((re) => re.test(p.url));
    if (!t || p.noindex) return true;
    counts.set(t, (counts.get(t) ?? 0) + 1);
    return counts.get(t)! <= perTemplate;
  });
}

const decode = (s: string) =>
  s
    .replace(/&quot;/g, '"')
    .replace(/&#x27;/g, "'")
    .replace(/&#39;/g, "'")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&nbsp;/g, " ")
    .replace(/&amp;/g, "&");

/** Visible text of an HTML fragment: tags and React's text-node comments removed. */
const text = (html: string) =>
  decode(html.replace(/<!--[\s\S]*?-->/g, "").replace(/<[^>]+>/g, ""))
    .replace(/\s+/g, " ")
    .trim();

const all = (html: string, re: RegExp) => [...html.matchAll(re)].map((m) => text(m[1]));

/** Mirrors readableText in scripts/copy-check.mjs, which checks the same rules at build time. */
export function readableText(html: string): string {
  const attrs = [...html.matchAll(/\s(?:content|alt|aria-label|title|placeholder)="([^"]*)"/g)].map((m) => m[1]);
  const body = html
    .replace(/<script(?![^>]*application\/ld\+json)[^>]*>[\s\S]*?<\/script>/g, "")
    .replace(/<style[^>]*>[\s\S]*?<\/style>/g, "")
    .replace(/<!--[\s\S]*?-->/g, "")
    .replace(/<\/(?:p|li|h[1-6]|dt|dd|div|section|summary|button|a|label|td|th|figcaption|title)>/g, "\n")
    .replace(/<br\s*\/?>/g, "\n")
    .replace(/<[^>]+>/g, "");
  return decode([body, ...attrs].join("\n")).replace(/[ \t]+/g, " ");
}

function attr(tag: string, name: string): string | null {
  const m = tag.match(new RegExp(`\\s${name}="([^"]*)"`));
  return m ? decode(m[1]) : null;
}

/** Parse the bits of server-rendered HTML the checks need. */
export function parsePage(url: string, status: number, html: string, origin: string): CrawledPage {
  const links = new Set<string>();
  const anchors: [string, string][] = [];
  const badHrefs: string[] = [];
  for (const [tag] of html.matchAll(/<a\s[^>]*>/g)) {
    const href = attr(tag, "href");
    if (href === null) continue;
    if (href === "" || href === "#" || href.startsWith("javascript:")) {
      badHrefs.push(href || "(empty)");
      continue;
    }
    const target = new URL(href, origin + url);
    if (target.origin !== origin) continue;
    if (/\.(svg|png|jpe?g|webp|ico|xml|txt|json)$/.test(target.pathname)) continue;
    const key = target.pathname + target.search;
    if (target.hash) anchors.push([key, decodeURIComponent(target.hash.slice(1))]);
    links.add(key);
  }
  const head = html.slice(0, html.indexOf("</head>") + 1 || undefined);
  const metaTags = [...head.matchAll(/<meta\s[^>]*>/g)].map((m) => m[0]);
  const linkTags = [...head.matchAll(/<link\s[^>]*>/g)].map((m) => m[0]);
  const description = metaTags.find((t) => attr(t, "name") === "description");
  const robots = metaTags.find((t) => attr(t, "name") === "robots");
  const canonical = linkTags.find((t) => attr(t, "rel") === "canonical");
  const jsonLd = [...html.matchAll(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/g)].map((m) => {
    try {
      return JSON.parse(m[1]) as Record<string, unknown>;
    } catch {
      return null;
    }
  });
  const h1Tag = html.match(/<h1\s?[^>]*>([\s\S]*?)<\/h1>/);
  const questions = all(html, /<span data-faq-q="true">([\s\S]*?)<\/span>/g);
  const answers = all(html, /<p data-faq-a="true"[^>]*>([\s\S]*?)<\/p>/g);
  return {
    url,
    status,
    links: [...links],
    anchors,
    badHrefs,
    ids: [...html.matchAll(/\sid="([^"]+)"/g)].map((m) => decode(m[1])),
    title: decode(head.match(/<title>([\s\S]*?)<\/title>/)?.[1] ?? ""),
    description: description ? attr(description, "content") : null,
    canonical: canonical ? attr(canonical, "href") : null,
    social: Object.fromEntries(
      metaTags
        .map((t) => [attr(t, "property") ?? attr(t, "name") ?? "", attr(t, "content") ?? ""] as const)
        .filter(([k]) => /^(og|twitter):/.test(k))
        .reverse(),
    ),
    noindex: Boolean(robots && /noindex/.test(attr(robots, "content") ?? "")),
    h1Count: [...html.matchAll(/<h1[\s>]/g)].length,
    jsonLd,
    h1: h1Tag ? text(h1Tag[1]) : "",
    faqs: questions.map((q, i) => ({ q, a: answers[i] ?? "" })),
    text: readableText(html),
    from: [],
  };
}
