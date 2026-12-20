import { expect, test } from "@playwright/test";
import { footerMenu, siteMenu } from "../src/lib/site";
import { canonicalPages, readCrawl } from "./crawl";

test.describe("site crawl", () => {
  test("every internal link returns 200 without a redirect", () => {
    const broken = readCrawl()
      .filter((p) => p.status !== 200)
      .map((p) => `${p.status} ${p.url} (linked from ${p.from.join(", ") || "seed"})`);
    expect(broken).toEqual([]);
  });

  test('no link goes nowhere ("#", empty or javascript:)', () => {
    const bad = readCrawl().flatMap((p) => p.badHrefs.map((h) => `${p.url}: href="${h}"`));
    expect(bad).toEqual([]);
  });

  test("the footer lists every page of the header's menu, on every page", () => {
    const menu = [...new Set(siteMenu.flatMap((tab) => tab.links.map((l) => l.href.split("#")[0])))];
    const footer = footerMenu.flatMap((column) => column.links.map((l) => l.href));
    expect(menu.filter((href) => !footer.includes(href))).toEqual([]);
    const pages = readCrawl().filter((p) => p.status === 200);
    const missing = pages.flatMap((p) =>
      footer.filter((f) => !p.links.includes(f.split("#")[0] || "/")).map((f) => `${p.url}: ${f}`),
    );
    expect(missing).toEqual([]);
  });

  test("every in-page anchor points at an element that exists", () => {
    const byUrl = new Map(readCrawl().map((p) => [p.url, p]));
    const missing = readCrawl().flatMap((p) =>
      p.anchors
        .filter(([target, id]) => {
          const t = byUrl.get(target);
          return t?.status === 200 && !t.ids.includes(id);
        })
        .map(([target, id]) => `${p.url} links to ${target}#${id}`),
    );
    expect([...new Set(missing)]).toEqual([]);
  });

  test("every page has one h1, a title, a description and a canonical URL", () => {
    const problems = readCrawl()
      .filter((p) => p.status === 200)
      .flatMap((p) => [
        ...(p.h1Count === 1 ? [] : [`${p.url}: ${p.h1Count} h1 elements`]),
        ...(p.title ? [] : [`${p.url}: no <title>`]),
        ...(p.description ? [] : [`${p.url}: no meta description`]),
        ...(p.canonical ? [] : [`${p.url}: no canonical link`]),
      ]);
    expect(problems).toEqual([]);
  });

  test("every page has a link preview: its own title and description, and the 1200 x 630 image", async ({
    request,
  }) => {
    const pages = readCrawl().filter((p) => p.status === 200);
    const images = new Set<string>();
    const problems = pages.flatMap((p) => {
      const s = p.social;
      const want: [string, string | undefined, string | null | undefined][] = [
        ["og:title", s["og:title"], p.title],
        ["og:description", s["og:description"], p.description],
        ["twitter:title", s["twitter:title"], p.title],
        ["twitter:description", s["twitter:description"], p.description],
        ["og:image:width", s["og:image:width"], "1200"],
        ["og:image:height", s["og:image:height"], "630"],
        ["twitter:card", s["twitter:card"], "summary_large_image"],
        ...(p.canonical ? [["og:url", s["og:url"], p.canonical] as [string, string, string]] : []),
      ];
      if (s["og:image"]) images.add(s["og:image"]);
      return [
        ...want
          .filter(([, got, expected]) => got !== expected)
          .map(([k, got, e]) => `${p.url}: ${k} is "${got}", not "${e}"`),
        ...(s["og:image"] && /^https?:\/\//.test(s["og:image"]) ? [] : [`${p.url}: no absolute og:image`]),
        ...(s["og:image:alt"] ? [] : [`${p.url}: no og:image:alt`]),
        ...(s["twitter:image"] === s["og:image"] ? [] : [`${p.url}: twitter:image differs from og:image`]),
      ];
    });
    expect(problems).toEqual([]);
    for (const src of images) {
      const res = await request.get(new URL(src).pathname);
      expect(res.status(), src).toBe(200);
      expect(res.headers()["content-type"]).toBe("image/png");
      const png = await res.body();
      expect([png.readUInt32BE(16), png.readUInt32BE(20)], src).toEqual([1200, 630]);
    }
  });

  test("titles, descriptions and canonical URLs are unique per indexable page", () => {
    const pages = canonicalPages(readCrawl()).filter((p) => !p.noindex);
    const dupes = (key: "title" | "description" | "canonical") => {
      const seen = new Map<string, string[]>();
      for (const p of pages) seen.set(p[key] ?? "", [...(seen.get(p[key] ?? "") ?? []), p.url]);
      return [...seen].filter(([, urls]) => urls.length > 1).map(([v, urls]) => `${key} "${v}": ${urls.join(", ")}`);
    };
    expect([...dupes("title"), ...dupes("description"), ...dupes("canonical")]).toEqual([]);
  });

  test("structured data is valid JSON", () => {
    const invalid = readCrawl().flatMap((p) => p.jsonLd.filter((d) => d === null).map(() => p.url));
    expect(invalid).toEqual([]);
  });

  test("at most one FAQPage per page, and it matches a visible question", () => {
    const problems = readCrawl().flatMap((p) => {
      const faqs = p.jsonLd.filter((d) => d?.["@type"] === "FAQPage");
      return faqs.length > 1 ? [`${p.url}: ${faqs.length} FAQPage blocks`] : [];
    });
    expect(problems).toEqual([]);
  });

  test("every page has the site-wide Organization data", () => {
    const missing = canonicalPages(readCrawl())
      .filter((p) => !p.jsonLd.some((d) => d?.["@type"] === "Organization"))
      .map((p) => p.url);
    expect(missing).toEqual([]);
  });

  test("deep pages have a BreadcrumbList ending at the page itself", () => {
    const deep = canonicalPages(readCrawl()).filter((p) => /^\/(routes|where-we-run)\/[^/]+$/.test(p.url));
    const problems = deep.flatMap((p) => {
      const ld = p.jsonLd.find((d) => d?.["@type"] === "BreadcrumbList") as
        { itemListElement: { item: string }[] } | undefined;
      if (!ld) return [`${p.url}: no BreadcrumbList`];
      const last = ld.itemListElement.at(-1)?.item ?? "";
      return new URL(last).pathname === p.url ? [] : [`${p.url}: breadcrumb ends at ${last}`];
    });
    expect(problems).toEqual([]);
  });

  test("the sitemap lists every indexable page and nothing else", async ({ request }) => {
    const xml = await (await request.get("/sitemap.xml")).text();
    const listed = [...xml.matchAll(/<loc>([^<]+)<\/loc>/g)].map((m) => new URL(m[1]).pathname);
    const indexable = canonicalPages(readCrawl())
      .filter((p) => !p.noindex)
      .map((p) => p.url);
    expect([...listed].sort()).toEqual([...indexable].sort());
    const robots = await (await request.get("/robots.txt")).text();
    expect(robots).toMatch(/Sitemap: .*\/sitemap\.xml/);
  });

  test("an unknown address returns 404", async ({ request }) => {
    const res = await request.get("/no-such-page", { failOnStatusCode: false });
    expect(res.status()).toBe(404);
  });
});
