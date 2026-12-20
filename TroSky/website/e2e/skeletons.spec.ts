import http from "node:http";
import type { AddressInfo } from "node:net";
import AxeBuilder from "@axe-core/playwright";
import { expect, test, type Page } from "@playwright/test";

/**
 * Skeletons shown while moving to a page that is slow to arrive
 * (components/page/PageLoading.tsx), and what must stay true beside them:
 * whole pages without JavaScript, real 404s and the error page.
 *
 * The city and route pages need an API that is slow on purpose. These tests
 * start a small one where the site looks for the API (http://localhost:8000),
 * which answers only for addresses that start with "stub-" and drops every
 * other call, so the other tests still see no API. They are skipped when a
 * real API has that port or the site was built for another address.
 */
const SLOW_MS = 1_500;
const run = Date.now().toString(36).slice(-4);
/** Addresses nobody has opened yet, so the site must ask the API. */
let count = 0;
const fresh = (end: string) => `stub-${run}${(count += 1)}-${end}`;

const nameOf = (slug: string) => slug.replace(/-/g, " ").replace(/\b[a-z]/g, (c) => c.toUpperCase());
const place = (name: string) => ({ slug: `stub-${name.toLowerCase().replace(/ /g, "-")}`, name, locality: "Accra" });

function answer(path: string): { status: number; body: unknown } | null {
  const slug = path.match(/\/(?:cities|routes|stops)\/(stub-[^/]+)$/)?.[1];
  if (!slug) return null;
  if (slug.endsWith("-nowhere")) return { status: 404, body: { error: { code: "not_found", message: "Not found" } } };
  if (slug.endsWith("-down")) return { status: 503, body: { error: { code: "unavailable", message: "Down" } } };
  const city = { slug: "stub-accra", name: "Accra", region: "Greater Accra" };
  const name = nameOf(slug); // "Stub 1 Madina Circle" runs from "Stub 1 Madina Station" to "Circle Station"
  const origin = place(name.replace(/ \w+$/, " Station"));
  const stops = ["Madina Station", "Legon", "Okponglo", "Shiashie", "Circle Station"].map(place);
  const route = { slug, name, city, origin, destination: stops[4], stop_count: 5 };
  if (path.includes("/stops/")) return { status: 200, body: { stop: stops[0], routes_from: [], routes_to: [] } };
  if (path.includes("/routes/")) return { status: 200, body: { ...route, name: name.replace(" ", " – "), stops } };
  return { status: 200, body: { ...city, slug, name, routes: [route, route, route] } };
}

const api = http.createServer((req, res) => {
  const found = answer(new URL(req.url ?? "/", "http://localhost").pathname);
  if (!found) return void req.socket.destroy();
  setTimeout(() => {
    res.writeHead(found.status, { "Content-Type": "application/json" });
    res.end(JSON.stringify(found.body));
  }, SLOW_MS);
});

const skeleton = (page: Page) => page.locator("[data-skeleton]");

/** Moves to another page the way a link does. */
const follow = (page: Page, url: string) =>
  page.evaluate(
    (to) => (window as unknown as { next: { router: { push(u: string): void } } }).next.router.push(to),
    url,
  );

/** Holds back everything the browser asks about a page, as a slow connection would. Returns a function that lets go. */
async function holdBack(page: Page, path: string) {
  let letGo = () => {};
  const held = new Promise<void>((resolve) => (letGo = resolve));
  await page.route(
    (url) => url.pathname === path && url.searchParams.has("_rsc"),
    async (route) => {
      await held;
      await route.continue().catch(() => undefined); // the page may have moved on
    },
  );
  return letGo;
}

/** Records what the page shows and says from now on, change by change. */
const watch = (page: Page) =>
  page.evaluate(() => {
    const seen: string[] = [];
    const look = () => {
      const now = document.querySelector("[data-skeleton]") ? "skeleton" : "page";
      const said = document.querySelector("main > [aria-live]")?.textContent;
      const entry = said ? `${now}, says ${said}` : now;
      if (seen.at(-1) !== entry) seen.push(entry);
    };
    look();
    new MutationObserver(look).observe(document.body, { childList: true, subtree: true, characterData: true });
    (window as unknown as { seen: string[] }).seen = seen;
  });
const seen = (page: Page) => page.evaluate(() => (window as unknown as { seen: string[] }).seen);

/** Where each element stands on the page: left, top, width and height. */
const boxes = (page: Page, selector: string) =>
  page.locator(selector).evaluateAll((els) =>
    els
      .filter((el) => (el as HTMLElement).offsetParent)
      .map((el) => {
        const r = el.getBoundingClientRect();
        return [r.left, r.top + window.scrollY, r.width, r.height].map(Math.round);
      }),
  );

const sideways = (page: Page) =>
  page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);

/** Opens a page and waits until its links work inside the page (React has taken over). */
async function open(page: Page, url: string) {
  await page.goto(url, { waitUntil: "load" });
  await page.waitForFunction(() => {
    const main = document.querySelector("main");
    return main && Object.keys(main).some((key) => key.startsWith("__react"));
  });
  await page.waitForTimeout(200); // its effects
}

test.describe("a slow connection", () => {
  test("waits 200 ms before it shows anything", async ({ page }) => {
    await holdBack(page, "/where-we-run");
    await page.clock.install();
    await open(page, "/contact");
    await page.clock.pauseAt(Date.now() + 60_000);
    await follow(page, "/where-we-run");
    await page.clock.runFor(190);
    await expect(skeleton(page)).toHaveCount(0);
    await page.clock.runFor(100);
    await expect(skeleton(page)).toBeVisible();
  });

  test("shows the skeleton, says Loading once, and the page takes its place without a jump", async ({ page }) => {
    for (const width of [1280, 768, 375, 360, 320]) {
      await page.setViewportSize({ width, height: 800 });
      const letGo = await holdBack(page, "/where-we-run");
      await open(page, "/contact");
      await page.evaluate(() => window.scrollTo({ top: 600, behavior: "instant" }));
      await watch(page);
      await follow(page, "/where-we-run");

      await expect(skeleton(page)).toBeVisible();
      await expect(skeleton(page)).toHaveAttribute("aria-hidden", "true");
      expect(await page.evaluate(() => window.scrollY)).toBe(0);
      expect(await sideways(page), `sideways scroll at ${width} px`).toBe(0);
      const before = {
        title: await boxes(page, "[data-skeleton] [data-part=title]"),
        lead: await boxes(page, "[data-skeleton] [data-part=lead]"),
        photo: await boxes(page, "[data-skeleton] [data-placeholder=photo]"),
      };

      letGo();
      await expect(page).toHaveURL(/\/where-we-run$/);
      await expect(page.getByRole("heading", { level: 1 })).toHaveText("Where TroSky operates");
      await expect(skeleton(page)).toHaveCount(0);
      expect(await seen(page)).toEqual(["page", "skeleton, says Loading", "page"]);
      // The parts are already in place, so they do not rise in as on other openings.
      expect(await page.locator("h1").evaluate((el) => getComputedStyle(el).animationName)).toBe("none");
      expect(
        {
          title: await boxes(page, "main h1"),
          lead: await boxes(page, "main h1 + p"),
          photo: await boxes(page, "main [data-placeholder=photo]"),
        },
        `at ${width} px`,
      ).toEqual(before);
      await page.unrouteAll({ behavior: "ignoreErrors" });
    }
  });

  test("pulses in light and dark, stays still with reduced motion, and passes axe", async ({ page }) => {
    await holdBack(page, "/where-we-run");
    const problems: string[] = [];
    for (const colorScheme of ["light", "dark"] as const) {
      for (const reducedMotion of ["no-preference", "reduce"] as const) {
        await page.emulateMedia({ colorScheme, reducedMotion });
        await open(page, "/contact");
        await follow(page, "/where-we-run");
        await expect(skeleton(page)).toBeVisible();
        const style = await page
          .locator(".skeleton")
          .first()
          .evaluate((el) => {
            const cs = getComputedStyle(el);
            return [cs.animationName, cs.animationDuration, cs.animationDirection, cs.animationIterationCount].join(
              " ",
            );
          });
        if (reducedMotion === "reduce") {
          expect(style).toMatch(/^none /);
          const { violations } = await new AxeBuilder({ page }).include("main").analyze();
          problems.push(...violations.map((v) => `${colorScheme} [${v.id}] ${v.help}: ${v.nodes[0].target.join(" ")}`));
        } else {
          expect(style).toBe("skeleton-pulse 1s alternate infinite");
        }
      }
    }
    expect(problems).toEqual([]);
  });

  test("another choice while waiting goes there, and the skeleton goes", async ({ page }) => {
    await holdBack(page, "/where-we-run");
    await page.goto("/contact", { waitUntil: "networkidle" });
    await follow(page, "/where-we-run");
    await expect(skeleton(page)).toBeVisible();
    await page.getByRole("contentinfo").getByRole("link", { name: "Safety" }).click();
    await expect(page).toHaveURL(/\/safety$/);
    await expect(skeleton(page)).toHaveCount(0);
    await expect(page.getByRole("heading", { level: 1 })).toBeVisible();
  });
});

test("a page that is ready shows no skeleton", async ({ page }) => {
  await page.clock.install();
  await page.goto("/contact", { waitUntil: "networkidle" });
  const link = page.getByRole("contentinfo").getByRole("link", { name: "Where we operate" });
  await link.scrollIntoViewIfNeeded();
  await page.waitForTimeout(1_000); // fetched ahead, as on any visit
  await watch(page);
  // The page must open before any of the 200 ms have passed, then nothing may follow.
  await page.clock.pauseAt(Date.now() + 60_000);
  await link.evaluate((el: HTMLElement) => el.click());
  await expect(page).toHaveURL(/\/where-we-run$/);
  await page.clock.runFor(2_000);
  expect(await seen(page)).toEqual(["page"]);
});

test.describe("a slow API", () => {
  test.describe.configure({ mode: "serial" });

  test.beforeAll(async ({ request }) => {
    const port = Number(new URL(process.env.NEXT_PUBLIC_API_URL ?? "http://localhost:8000").port || 8000);
    const started = await new Promise<boolean>((resolve) => {
      api.once("error", () => resolve(false));
      api.listen(port, () => resolve(true));
    });
    test.skip(!started, `port ${port} is taken, so the stand-in API cannot run`);
    expect((api.address() as AddressInfo).port).toBe(port);
    const reached = await request.get(`/where-we-run/${fresh("check")}`, { failOnStatusCode: false });
    test.skip(reached.status() !== 200, "the site was built for another API address");
  });
  test.afterAll(() => void api.close());

  for (const [kind, path, end, parts] of [
    ["city", "/where-we-run/", "accra", { title: "main h1", lead: "main h1 + p", card: "main #routes li > a" }],
    [
      "route",
      "/routes/",
      "madina-circle",
      { title: "main h1", stop: "main ol.relative > li", fare: "main section[aria-labelledby=fare-title]" },
    ],
  ] as const) {
    test(`the ${kind} page: its skeleton first, then the page in the same places`, async ({ page }) => {
      for (const width of [1280, 768, 375, 360, 320]) {
        await page.setViewportSize({ width, height: 800 });
        await page.goto("/contact", { waitUntil: "networkidle" });
        await watch(page);
        const url = path + fresh(end);
        await follow(page, url);
        await expect(skeleton(page)).toBeVisible();
        expect(await sideways(page), `sideways scroll at ${width} px`).toBe(0);
        const before: Record<string, number[][]> = {};
        for (const part of Object.keys(parts)) {
          before[part] = await boxes(page, `[data-skeleton] [data-part=${part}]`);
        }
        await expect(page).toHaveURL(url);
        await expect(skeleton(page)).toHaveCount(0);
        expect(await seen(page)).toEqual(["page", "skeleton, says Loading", "page"]);
        const after: Record<string, number[][]> = {};
        for (const [part, selector] of Object.entries(parts)) after[part] = await boxes(page, selector);
        expect(after, `${kind} at ${width} px`).toEqual(before);
      }
    });
  }

  test("an unknown city or route is still a real 404, opened directly or from a link", async ({ page, request }) => {
    for (const path of ["/where-we-run/", "/routes/"]) {
      const res = await request.get(path + fresh("nowhere"), { failOnStatusCode: false });
      expect(res.status(), path).toBe(404);

      await page.goto("/contact", { waitUntil: "networkidle" });
      const url = path + fresh("nowhere");
      await follow(page, url);
      await expect(skeleton(page)).toBeVisible();
      await expect(page).toHaveURL(url);
      await expect(page.getByRole("heading", { level: 1 })).toHaveText("This page could not be found");
      await expect(skeleton(page)).toHaveCount(0);
    }
  });

  test("an API that fails after the wait still gives the error page", async ({ page }) => {
    for (const path of ["/where-we-run/", "/routes/"]) {
      await page.goto("/contact", { waitUntil: "networkidle" });
      const url = path + fresh("down");
      await follow(page, url);
      await expect(skeleton(page)).toBeVisible();
      await expect(page.getByRole("heading", { level: 1 })).toHaveText("This page did not load");
      await expect(page.getByRole("button", { name: "Try again" })).toBeVisible();
      await expect(skeleton(page)).toHaveCount(0);
    }
  });

  test("opened directly, the city and route pages are whole without JavaScript", async ({ browser }) => {
    const page = await browser.newPage({ javaScriptEnabled: false });
    await page.goto(`/where-we-run/${fresh("accra")}`);
    await expect(page.getByRole("heading", { level: 1 })).toHaveText(/^TroSky in Stub/);
    await expect(page.locator("#routes li")).toHaveCount(3);
    await expect(skeleton(page)).toHaveCount(0);
    await page.goto(`/routes/${fresh("madina-circle")}`);
    await expect(page.getByRole("heading", { level: 1 })).toHaveText(/Madina Circle$/);
    await expect(page.getByRole("heading", { name: "What you pay" })).toBeVisible();
    await expect(skeleton(page)).toHaveCount(0);
    await page.close();
  });
});
