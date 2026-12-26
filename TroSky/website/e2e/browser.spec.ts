import AxeBuilder from "@axe-core/playwright";
import { expect, test, type Page } from "@playwright/test";
import { canonicalPages, readCrawl, templateSample } from "./crawl";

const WCAG = ["wcag2a", "wcag2aa", "wcag21a", "wcag21aa", "wcag22aa"];

async function axeViolations(page: Page, url: string): Promise<string[]> {
  await page.goto(url, { waitUntil: "networkidle" });
  const { violations } = await new AxeBuilder({ page }).withTags(WCAG).analyze();
  return violations.flatMap((v) =>
    v.nodes.slice(0, 3).map((n) => `${url} [${v.id}] ${v.help}: ${n.target.join(" ")} ${n.failureSummary ?? ""}`),
  );
}

for (const scheme of ["light", "dark"] as const) {
  test(`WCAG 2.2 AA (axe), ${scheme} mode`, async ({ page }) => {
    // Every page template, sampled (see templateSample): axe takes seconds a page.
    const pages = templateSample(canonicalPages(readCrawl()));
    test.setTimeout(60_000 + pages.length * 10_000);
    // Reduced motion stops the few remaining transitions, so axe sees the final colours.
    await page.emulateMedia({ colorScheme: scheme, reducedMotion: "reduce" });
    const problems: string[] = [];
    for (const p of pages) problems.push(...(await axeViolations(page, p.url)));
    expect(problems).toEqual([]);
  });
}

for (const width of [320, 360, 375, 768]) {
  test(`at ${width} px nothing scrolls sideways, buttons keep their text on one line, and pages share one left edge`, async ({
    browser,
  }) => {
    test.setTimeout(60_000 + canonicalPages(readCrawl()).length * 4_000);
    const ctx = await browser.newContext({ viewport: { width, height: 780 }, reducedMotion: "reduce" });
    const page = await ctx.newPage();
    const problems: string[] = [];
    for (const p of canonicalPages(readCrawl())) {
      await page.goto(p.url, { waitUntil: "networkidle" });
      const found = await page.evaluate(() => {
        const out: string[] = [];
        const vw = document.documentElement.clientWidth;
        const overflow = document.documentElement.scrollWidth - vw;
        if (overflow > 0) out.push(`${overflow}px too wide`);
        const shown = (el: Element) =>
          el.getBoundingClientRect().width > 2 && getComputedStyle(el).visibility !== "hidden";
        // Buttons (and button-styled links) never wrap; their text must fit inside them and on the screen.
        for (const el of document.querySelectorAll<HTMLElement>("main a, main button, header a, header button")) {
          if (!shown(el) || getComputedStyle(el).whiteSpace !== "nowrap") continue;
          const r = el.getBoundingClientRect();
          if (el.scrollWidth > el.clientWidth + 1 || r.right > vw + 0.5)
            out.push(`"${el.innerText.trim()}" does not fit`);
        }
        // The header logo, breadcrumbs and page heading start on the same left edge.
        const edges = [
          document.querySelector("header a[href='/']"),
          document.querySelector("main nav[aria-label=Breadcrumb]"),
          document.querySelector("main h1"),
        ]
          .filter((el): el is Element => !!el && shown(el))
          .map((el) => Math.round(el.getBoundingClientRect().left));
        if (new Set(edges).size > 1) out.push(`left edges differ: ${edges.join(", ")}px`);
        return out;
      });
      problems.push(...found.map((f) => `${p.url}: ${f}`));
    }
    await ctx.close();
    expect(problems).toEqual([]);
  });
}

test("every link, button and form control shows the focus ring when reached with Tab", async ({ page }) => {
  const pages = ["/", "/drive/sign-up", "/fleet-owners/sign-up", "/contact", "/help", "/where-we-run"];
  test.setTimeout(60_000 + pages.length * 20_000);
  const problems: string[] = [];
  for (const url of pages) {
    await page.goto(url, { waitUntil: "networkidle" });
    for (let i = 0; i < 120; i++) {
      await page.keyboard.press("Tab");
      const f = await page.evaluate(() => {
        const el = document.activeElement;
        if (!el || el === document.body) return null;
        // A radio card or vehicle-type pill shows the ring on its label.
        const ringOn = (e: Element) => {
          const cs = getComputedStyle(e);
          return cs.outlineStyle !== "none" && parseFloat(cs.outlineWidth) >= 2;
        };
        const label = el.closest("label");
        return {
          name: `${el.tagName.toLowerCase()} ${el.getAttribute("name") ?? ""} "${(el.textContent ?? "").trim().slice(0, 30)}"`,
          ring: ringOn(el) || (!!label && ringOn(label)),
        };
      });
      if (!f) break;
      if (!f.ring) problems.push(`${url}: ${f.name} has no focus ring`);
    }
  }
  expect([...new Set(problems)]).toEqual([]);
});

test("a page the API cannot serve shows the error page: plain words and Try again", async ({ page, request }) => {
  // With the API running, an unknown route is a plain 404; this checks the case with no API (as in CI).
  const res = await request.get("/routes/e2e-error-check", { failOnStatusCode: false });
  test.skip(res.status() === 404, "the API is running, so the page is a 404 rather than an error");
  await page.goto("/routes/e2e-error-check");
  await expect(page.getByRole("heading", { level: 1 })).toHaveText("This page did not load");
  await expect(page.getByRole("heading", { level: 1 })).toBeFocused();
  await page.keyboard.press("Tab");
  await expect(page.getByRole("button", { name: "Try again" })).toBeFocused();
  await expect(page.getByRole("link", { name: "Go to the home page" })).toBeVisible();
  await expect(page.locator("main")).not.toContainText(/error|digest|fetch|ECONNREFUSED|\b5\d\d\b/i);
});

test("every page is readable without JavaScript", async ({ browser }) => {
  test.setTimeout(60_000 + canonicalPages(readCrawl()).length * 4_000);
  const ctx = await browser.newContext({ javaScriptEnabled: false });
  const page = await ctx.newPage();
  const problems: string[] = [];
  for (const p of canonicalPages(readCrawl())) {
    await page.goto(p.url);
    if (!(await page.locator("h1").isVisible())) problems.push(`${p.url}: h1 hidden`);
    const hidden = await page.evaluate(
      () =>
        [...document.querySelectorAll<HTMLElement>(".faq-answer")].filter(
          (el) => getComputedStyle(el).opacity === "0" || el.offsetParent === null,
        ).length,
    );
    if (hidden) problems.push(`${p.url}: ${hidden} content blocks hidden`);
    if (!(await page.locator('header a[href="#site-map"]').isVisible())) problems.push(`${p.url}: no menu link`);
    if (await page.locator(".js-only").first().isVisible()) problems.push(`${p.url}: a JS-only control is shown`);
  }
  await ctx.close();
  expect(problems).toEqual([]);
});

test("nothing covers a link or button: each is hit at its centre and near every edge", async ({ page }) => {
  // Invisible boxes (such as a hover catch zone) laid over a neighbour make
  // part of that neighbour unclickable. Checked at desktop width with motion on.
  const pages = canonicalPages(readCrawl());
  test.setTimeout(60_000 + pages.length * 4_000);
  await page.setViewportSize({ width: 1280, height: 800 });
  const covered: string[] = [];
  for (const p of pages) {
    await page.goto(p.url, { waitUntil: "networkidle" });
    const found = await page.evaluate(() => {
      const out: string[] = [];
      const describe = (el: Element) =>
        `<${el.tagName.toLowerCase()}${el.className && typeof el.className === "string" ? ` class="${el.className.slice(0, 60)}"` : ""}>`;
      for (const el of document.querySelectorAll<HTMLElement>(
        "header a, header button, main a, main button, footer a",
      )) {
        if (el.closest("[aria-hidden='true'], [inert]")) continue;
        const style = getComputedStyle(el);
        if (style.visibility === "hidden" || style.pointerEvents === "none") continue;
        el.scrollIntoView({ block: "center", inline: "nearest" });
        const r = el.getClientRects()[0]; // first line box of a wrapped inline link
        if (!r || r.width < 8 || r.height < 8) continue; // not shown, or visually hidden
        const midX = r.left + r.width / 2;
        const midY = r.top + r.height / 2;
        const points: [string, number, number][] = [
          ["centre", midX, midY],
          ["left edge", r.left + 3, midY],
          ["right edge", r.right - 3, midY],
          ["top edge", midX, r.top + 3],
          ["bottom edge", midX, r.bottom - 3],
        ];
        for (const [where, x, y] of points) {
          const hit = document.elementFromPoint(x, y);
          if (hit && !el.contains(hit)) {
            const name = (el.getAttribute("aria-label") ?? el.textContent ?? "").trim().slice(0, 40);
            out.push(`"${name}" ${where} is covered by ${describe(hit)}`);
            break;
          }
        }
      }
      return out;
    });
    covered.push(...found.map((f) => `${p.url}: ${f}`));
  }
  expect(covered).toEqual([]);
});

test("the sign-up pages show their heading and the start of the form on a short laptop screen", async ({ page }) => {
  await page.setViewportSize({ width: 1366, height: 650 });
  for (const url of ["/drive/sign-up", "/fleet-owners/sign-up"]) {
    await page.goto(url);
    await expect(page.getByRole("heading", { level: 1 })).toBeInViewport({ ratio: 1 });
    await expect(page.getByLabel("Phone number")).toBeInViewport({ ratio: 1 });
  }
});

test("at the end of a page, the back-to-top button covers no footer link", async ({ page }) => {
  for (const width of [320, 390, 768, 1024, 1280, 1366, 1440]) {
    await page.setViewportSize({ width, height: 800 });
    await page.goto("/about", { waitUntil: "networkidle" });
    const button = page.getByRole("button", { name: "Back to top" });
    // The button listens for scrolling once the page is interactive; scroll again until it shows.
    await expect(async () => {
      await page.evaluate(() => window.scrollTo({ top: document.documentElement.scrollHeight, behavior: "instant" }));
      await expect(button).toBeVisible({ timeout: 1_000 });
    }).toPass();
    const top = (await button.boundingBox())!;
    for (const link of await page.locator("footer a").all()) {
      const box = (await link.boundingBox())!;
      const apart =
        box.x + box.width <= top.x ||
        box.x >= top.x + top.width ||
        box.y + box.height <= top.y ||
        box.y >= top.y + top.height;
      expect(apart, `${width} px: "${await link.textContent()}" is under the button`).toBe(true);
    }
  }
});

test.describe("header", () => {
  test("desktop menu opens on click, switches tabs and closes with Escape", async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 800 });
    await page.goto("/");
    const trigger = page.getByRole("button", { name: "Menu", exact: true });
    await trigger.click();
    await expect(trigger).toHaveAttribute("aria-expanded", "true");
    for (const tab of ["Passengers", "Drivers", "Fleet owners", "Help"]) {
      await expect(page.getByRole("button", { name: tab, exact: true })).toBeVisible();
    }
    await expect(page.getByRole("link", { name: /How it works/ }).first()).toBeVisible();
    await page.getByRole("button", { name: "Drivers", exact: true }).click();
    await expect(page.getByRole("link", { name: /How you are paid/ }).first()).toBeVisible();
    await page.getByRole("button", { name: "Fleet owners", exact: true }).click();
    await expect(page.getByRole("link", { name: /Sign up as a fleet owner/ }).first()).toBeVisible();
    await page.keyboard.press("Escape");
    await expect(trigger).toHaveAttribute("aria-expanded", "false");
    await trigger.click();
    await page.getByRole("button", { name: "Help", exact: true }).click();
    await page
      .getByRole("link", { name: /Help centre/ })
      .first()
      .click();
    await expect(page).toHaveURL(/\/help$/);
    await expect(trigger).toHaveAttribute("aria-expanded", "false");
  });

  test("mobile menu opens a sheet and its links navigate", async ({ page }) => {
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto("/");
    await page.getByRole("button", { name: "Menu", exact: true }).click();
    const sheet = page.getByRole("dialog");
    await expect(sheet).toBeVisible();
    await sheet.getByRole("button", { name: "Drivers" }).click();
    await sheet.getByRole("link", { name: /How you are paid/ }).click();
    await expect(page).toHaveURL(/\/drive#getting-paid$/);
    await expect(sheet).toBeHidden();
  });

  test("desktop menu: arrow keys move between tabs; a click outside or tabbing out closes it", async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 800 });
    await page.goto("/");
    const trigger = page.getByRole("button", { name: "Menu", exact: true });

    await trigger.click();
    const passengers = page.getByRole("button", { name: "Passengers", exact: true });
    await expect(passengers).toHaveAttribute("aria-expanded", "true");
    await passengers.focus();
    await page.keyboard.press("ArrowDown");
    await expect(page.getByRole("button", { name: "Drivers", exact: true })).toBeFocused();
    await page.keyboard.press("End");
    await expect(page.getByRole("button", { name: "Help", exact: true })).toBeFocused();
    await page.keyboard.press("ArrowDown");
    await expect(passengers).toBeFocused();

    await page.mouse.click(5, 790); // empty page margin, below the open panel
    await expect(trigger).toHaveAttribute("aria-expanded", "false");

    await trigger.click();
    const links = page.getByRole("navigation", { name: "Main" }).getByRole("link");
    await links.last().focus();
    await page.keyboard.press("Tab");
    await expect(trigger).toHaveAttribute("aria-expanded", "false");
  });

  test("mobile sheet: Escape closes it and returns focus; the page behind does not scroll; the backdrop closes it", async ({
    page,
  }) => {
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto("/");
    const trigger = page.getByRole("button", { name: "Menu", exact: true });
    const sheet = page.getByRole("dialog", { name: "Menu" });
    const pageScrolls = () => page.evaluate(() => getComputedStyle(document.documentElement).overflow !== "hidden");

    await trigger.click();
    await expect(sheet).toBeVisible();
    await expect(sheet.getByRole("button", { name: "Close menu" })).toBeFocused();
    expect(await pageScrolls()).toBe(false);
    await page.keyboard.press("Escape");
    await expect(sheet).toBeHidden();
    await expect(trigger).toBeFocused();
    await expect(trigger).toHaveAttribute("aria-expanded", "false");
    expect(await pageScrolls()).toBe(true);

    await trigger.click();
    await expect(sheet).toBeVisible();
    await page.mouse.click(2, 400); // the strip of backdrop left of the sheet
    await expect(sheet).toBeHidden();
  });

  test("the open menus pass WCAG 2.2 AA (axe), light and dark", async ({ page }) => {
    const problems: string[] = [];
    for (const scheme of ["light", "dark"] as const) {
      await page.emulateMedia({ colorScheme: scheme, reducedMotion: "reduce" });

      await page.setViewportSize({ width: 1280, height: 800 });
      await page.goto("/");
      await page.getByRole("button", { name: "Menu", exact: true }).click();
      await page.getByRole("button", { name: "Fleet owners", exact: true }).click();
      const desktop = await new AxeBuilder({ page }).withTags(WCAG).include("header").analyze();
      problems.push(...desktop.violations.map((v) => `desktop ${scheme} [${v.id}] ${v.help}`));

      await page.setViewportSize({ width: 390, height: 844 });
      await page.goto("/");
      await page.getByRole("button", { name: "Menu", exact: true }).click();
      await page.getByRole("dialog").getByRole("button", { name: "Drivers" }).click();
      const sheet = await new AxeBuilder({ page }).withTags(WCAG).include("dialog").analyze();
      problems.push(...sheet.violations.map((v) => `sheet ${scheme} [${v.id}] ${v.help}`));
    }
    expect(problems).toEqual([]);
  });

  test("wide screens link to the main pages; narrower ones have them in the menu only", async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 800 });
    await page.goto("/");
    const links = page.getByRole("navigation", { name: "Pages" }).getByRole("link");
    await expect(links).toHaveText(["How it works", "Drive", "Fleet owners", "Safety", "About"]);
    await links.filter({ hasText: "Safety" }).click();
    await expect(page).toHaveURL(/\/safety$/);
    await expect(links.filter({ hasText: "Safety" })).toHaveAttribute("aria-current", "page");
    await page.setViewportSize({ width: 1279, height: 800 });
    await expect(links).toHaveCount(0);
    await expect(page.getByRole("button", { name: "Menu", exact: true })).toBeVisible();
  });

  test("Get the app goes to the download section", async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 800 });
    await page.goto("/drive");
    await page.getByRole("banner").getByRole("link", { name: "Get the app" }).click();
    await expect(page).toHaveURL(/\/#get-the-app$/);
    await expect(page.locator("#get-the-app")).toBeInViewport();
  });
});

test.describe("help centre", () => {
  test("search finds answers and the FAQ opens", async ({ page }) => {
    await page.goto("/help");
    await page.getByRole("searchbox", { name: "Search help" }).fill("cancel");
    await page.keyboard.press("Enter");
    await expect(page).toHaveURL(/\/help\?q=cancel/);
    await expect(page.getByRole("heading", { level: 2, name: /answers? for “cancel”/ })).toBeVisible();

    await page.goto("/help");
    const question = page.getByRole("button", { name: "How do I pay? Can I pay in cash?" });
    await question.click();
    await expect(question).toHaveAttribute("aria-expanded", "true");
    await expect(page.getByText(/no cash payment on board/i).first()).toBeVisible();
  });
});

/** Forms: the API is stubbed so the checks add no rows to the database. */
test.describe("forms", () => {
  async function stubEnquiries(page: import("@playwright/test").Page) {
    const sent: Record<string, unknown>[] = [];
    await page.route("**/v1/enquiries", async (route) => {
      sent.push(route.request().postDataJSON() as Record<string, unknown>);
      await route.fulfill({
        status: 202,
        contentType: "application/json",
        headers: { "access-control-allow-origin": "*" },
        body: JSON.stringify({ received: true, reference: "ENQ-TEST01" }),
      });
    });
    return sent;
  }

  test("partner form checks its fields, then sends a partner enquiry", async ({ page }) => {
    const sent = await stubEnquiries(page);
    await page.goto("/fleet-owners");
    await page.getByRole("link", { name: "Sign up as a fleet owner" }).first().click();
    await expect(page).toHaveURL(/\/fleet-owners\/sign-up$/);
    const form = page.getByRole("form", { name: "Tell us about your vehicles" });
    await form.getByRole("button", { name: "Send" }).click();
    await expect(form.getByText("Please select at least one vehicle type.")).toBeVisible();
    expect(sent).toHaveLength(0);

    await form.getByLabel("Full name").fill("Ama Mensah");
    await form.getByLabel("Phone number").fill("024 123 4567");
    await form.getByLabel("Email address").fill("ama@example.com");
    await form.getByLabel("Number of vehicles").fill("3");
    await form.getByLabel("Area").fill("Kasoa");
    await form.getByLabel("Minibus").check();
    await form.getByLabel("Bus", { exact: true }).check();
    await form.getByRole("checkbox", { name: /partnering with TroSky/ }).check();
    await form.getByRole("button", { name: "Send" }).click();

    await expect(page.getByRole("status")).toContainText("The TroSky team will contact you");
    await expect(page.getByRole("status")).toContainText("ENQ-TEST01");
    expect(sent).toEqual([
      expect.objectContaining({
        kind: "partner",
        vehicle_count: 3,
        vehicle_types: ["bus", "minibus"],
        area: "Kasoa",
        consent: true,
        source_page: "/fleet-owners/sign-up",
      }),
    ]);
  });

  test("driver sign-up asks for a phone number, where they drive and whether they have a vehicle", async ({ page }) => {
    const sent = await stubEnquiries(page);
    await page.goto("/drive");
    await page.getByRole("link", { name: "Sign up to drive" }).first().click();
    await expect(page).toHaveURL(/\/drive\/sign-up$/);
    const form = page.getByRole("form", { name: "Your details" });
    await form.getByLabel("Full name").fill("Yaw Boateng");
    await form.getByLabel("Email address (optional)").fill("yaw@example.com");
    await form.getByRole("button", { name: "Send" }).click();
    await expect(form.getByText("Please enter your phone number so that the TroSky team can call you.")).toBeVisible();
    await expect(form.getByText("Please enter the town or area where you drive.")).toBeVisible();
    await expect(form.getByText("Please select whether you have a vehicle.")).toBeVisible();
    // Send is at the bottom of a tall form: the first field to correct comes to the visitor.
    await expect(form.getByLabel("Phone number")).toBeFocused();
    await expect(form.getByLabel("Phone number")).toBeInViewport({ ratio: 1 });
    expect(sent).toHaveLength(0);

    await form.getByLabel("Phone number").fill("024 123 4567");
    await form.getByLabel("Where you drive").fill("Madina");
    await form.getByRole("radio", { name: "No, I do not have a vehicle yet" }).check();
    await form.getByLabel("Minibus").check();
    await form.getByRole("checkbox", { name: /driving with TroSky/ }).check();
    await form.getByRole("button", { name: "Send" }).click();

    await expect(page.getByRole("status")).toContainText("call you when you can sign up");
    // The message is shorter than the form it replaces, so it must bring itself into view.
    await expect(page.getByRole("status")).toBeInViewport({ ratio: 1 });
    await expect(page.getByRole("status")).toBeFocused();
    await expect(page.getByRole("status")).toContainText("ENQ-TEST01");
    expect(sent).toEqual([
      expect.objectContaining({
        kind: "driver",
        phone_number: "024 123 4567",
        email: "yaw@example.com",
        area: "Madina",
        vehicle_access: "needs_vehicle",
        vehicle_types: ["minibus"],
        message: null,
        consent: true,
        source_page: "/drive/sign-up",
      }),
    ]);
  });

  test("the earnings calculator shows the driver's share of their own figures, and no figure before that", async ({
    page,
  }) => {
    await page.goto("/drive#calculator");
    const section = page.getByRole("region", { name: "Work out your earnings" });
    await expect(section).toContainText("Complete the four boxes to see your share.");
    await expect(section).not.toContainText(/GH₵\d/);
    await section.getByLabel("Average fare for one seat").fill("8.55");
    await section.getByLabel("Seats booked on each trip").fill("13");
    await section.getByLabel("Trips in a day").fill("6");
    await section.getByLabel("Days in a week").fill("9");
    await page.keyboard.press("Tab");
    await expect(section.getByText("Please enter 7 or less.")).toBeVisible();
    await section.getByLabel("Days in a week").fill("5");
    // 8.55 x 13 = 111.15, of which 75% is 83.36; six trips a day, five days.
    for (const amount of ["GH₵83.36", "GH₵500.16", "GH₵2,500.80"]) await expect(section).toContainText(amount);
    await section.getByLabel("Average fare for one seat").fill("eight");
    await page.keyboard.press("Tab");
    await expect(section.getByText("Please enter an amount in cedis, using numbers only.")).toBeVisible();
    await expect(section).not.toContainText("GH₵83.36");
  });

  test("the home page opens each sign-up form on its own page", async ({ page }) => {
    for (const [link, url, form] of [
      ["Sign up to drive", /\/drive\/sign-up$/, "Your details"],
      ["Sign up as a fleet owner", /\/fleet-owners\/sign-up$/, "Tell us about your vehicles"],
    ] as const) {
      await page.goto("/");
      await page.locator("#earn").getByRole("link", { name: link }).click();
      await expect(page).toHaveURL(url);
      await expect(page.getByRole("form", { name: form })).toBeVisible();
    }
  });

  test("the old partners address goes to the fleet owners page", async ({ page }) => {
    const res = await page.request.get("/partners", { maxRedirects: 0 });
    expect(res.status()).toBe(308);
    expect(res.headers().location).toBe("/fleet-owners");
  });

  test("city request form sends the city and a phone number or email", async ({ page }) => {
    const sent = await stubEnquiries(page);
    await page.goto("/where-we-run");
    const form = page.getByRole("form", { name: "Would you like TroSky in your city?" });
    await form.getByLabel("Full name").fill("Efua Owusu");
    await form.getByLabel("City or town").fill("Cape Coast");
    await form.getByLabel("Phone number or email address").fill("efua@example.com");
    await form.getByRole("button", { name: "Send" }).click();
    await expect(form.getByText("Please tick the box so that the TroSky team can contact you.")).toBeVisible();
    expect(sent).toHaveLength(0);
    await form.getByRole("checkbox").check();
    await form.getByRole("button", { name: "Send" }).click();
    await expect(page.getByRole("status")).toContainText("ENQ-TEST01");
    expect(sent).toEqual([
      expect.objectContaining({
        kind: "city_request",
        city: "Cape Coast",
        email: "efua@example.com",
        phone_number: null,
      }),
    ]);
  });

  test("a slow send says it is still sending, then shows the reference", async ({ page }) => {
    await page.route("**/v1/enquiries", async (route) => {
      await new Promise((r) => setTimeout(r, 7_500));
      await route.fulfill({
        status: 202,
        contentType: "application/json",
        headers: { "access-control-allow-origin": "*" },
        body: JSON.stringify({ received: true, reference: "ENQ-SLOW01" }),
      });
    });
    await page.goto("/contact");
    const form = page.getByRole("form", { name: "Send the TroSky team a question" });
    await form.getByLabel("Full name").fill("Kofi Boateng");
    await form.getByLabel("Email address").fill("kofi@example.com");
    await form.getByLabel("Your question").fill("Does TroSky run on Sundays?");
    await form.getByRole("checkbox").check();
    await form.getByRole("button", { name: "Send" }).click();
    await expect(form.getByRole("button", { name: "Sending…" })).toBeDisabled();
    await expect(form.getByRole("status")).toHaveText(/still being sent/, { timeout: 10_000 });
    await expect(page.getByRole("status")).toContainText("ENQ-SLOW01", { timeout: 10_000 });
  });

  test("contact form sends a general question", async ({ page }) => {
    const sent = await stubEnquiries(page);
    await page.goto("/contact");
    const form = page.getByRole("form", { name: "Send the TroSky team a question" });
    await form.getByLabel("Full name").fill("Kofi Boateng");
    await form.getByLabel("Email address").fill("kofi@example.com");
    await form.getByLabel("Your question").fill("Does TroSky run on Sundays?");
    await form.getByRole("checkbox").check();
    await form.getByRole("button", { name: "Send" }).click();
    await expect(page.getByRole("status")).toContainText("ENQ-TEST01");
    expect(sent).toEqual([expect.objectContaining({ kind: "general", email: "kofi@example.com", consent: true })]);
  });
});
