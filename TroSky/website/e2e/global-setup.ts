import fs from "node:fs";
import { request, type FullConfig } from "@playwright/test";
import { CRAWL_FILE, parsePage, type CrawledPage } from "./crawl";

/** Extra start points the menus do not link to: a help search with answers, and one without. */
const SEEDS = ["/", "/help?q=fare", "/help?q=zzzz"];
const MAX_PAGES = 500;

/**
 * Crawls the site once, following every internal link from the home page,
 * and saves what it found for the specs to check.
 */
export default async function globalSetup(config: FullConfig) {
  const baseURL = config.projects[0].use.baseURL!;
  const origin = new URL(baseURL).origin;
  const ctx = await request.newContext({ baseURL });
  const pages = new Map<string, CrawledPage>();
  const queue = [...SEEDS];
  const referrers = new Map<string, Set<string>>();

  while (queue.length && pages.size < MAX_PAGES) {
    const url = queue.shift()!;
    if (pages.has(url)) continue;
    const res = await ctx.get(url, { maxRedirects: 0, failOnStatusCode: false });
    const page = parsePage(url, res.status(), await res.text(), origin);
    pages.set(url, page);
    for (const link of page.links) {
      if (!referrers.has(link)) referrers.set(link, new Set());
      referrers.get(link)!.add(url);
      if (!pages.has(link)) queue.push(link);
    }
  }
  await ctx.dispose();

  const result = [...pages.values()].map((p) => ({ ...p, from: [...(referrers.get(p.url) ?? [])] }));
  fs.writeFileSync(CRAWL_FILE, JSON.stringify(result, null, 2));
}
