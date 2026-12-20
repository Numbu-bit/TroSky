import { expect, test, type Locator, type Page } from "@playwright/test";

/**
 * The page opening, the home page video and the app screens on /how-it-works
 * (README, "Motion and interaction"). Skeletons are in skeletons.spec.ts.
 */

/** A CSS animation as set on the element, with the properties its first frame changes. */
const animationOf = (el: Locator) =>
  el.evaluate((node: HTMLElement) => {
    const cs = getComputedStyle(node);
    // Start it again: once over, the browser no longer lists it.
    node.style.animation = "none";
    void node.offsetWidth;
    node.style.animation = "";
    const [first] = (node.getAnimations()[0]?.effect as KeyframeEffect | undefined)?.getKeyframes() ?? [];
    return {
      name: cs.animationName,
      delay: cs.animationDelay,
      duration: cs.animationDuration,
      easing: cs.animationTimingFunction,
      from: first ? { translate: first.translate, opacity: first.opacity } : null,
    };
  });

test.describe("page opening", () => {
  test("the heading, sentence, buttons and picture rise 16 px, 80 ms apart; the heading never fades", async ({
    page,
  }) => {
    await page.goto("/");
    const hero = page.locator("main section").first();
    const parts = [
      hero.locator("h1"),
      hero.locator("h1 + p"),
      hero.locator("div:has(> a[href='#get-the-app'])"),
      hero.locator("div:has(> figure)"),
    ];
    for (const [i, part] of parts.entries()) {
      expect(await animationOf(part), `part ${i + 1}`).toEqual({
        name: i === 0 ? "rise" : "rise-fade",
        delay: i === 0 ? "0s" : `${(i * 80) / 1000}s`,
        duration: "0.5s",
        easing: "cubic-bezier(0.22, 1, 0.36, 1)", // --ease-out-soft
        from: { translate: "0px 16px", opacity: i === 0 ? undefined : "0" },
      });
    }
  });

  test("nothing moves with reduced motion", async ({ browser }) => {
    const page = await browser.newPage({ reducedMotion: "reduce" });
    for (const url of ["/", "/how-it-works"]) {
      await page.goto(url);
      const moving = await page.evaluate(
        () =>
          [...document.querySelectorAll(".rise, .rise-fade, .street-video")].filter(
            (el) => getComputedStyle(el).animationName !== "none",
          ).length,
      );
      expect(moving, url).toBe(0);
      expect(await page.locator(".rise, .rise-fade").count(), url).toBeGreaterThan(0);
    }
    await page.close();
  });
});

test.describe("home page video", () => {
  /** Scrolls so that `part` of the box is in view at the bottom (or, if `leaving`, has gone at the top). */
  async function scrollTo(page: Page, part: number, leaving = false) {
    await page.locator(".street-video").evaluate(
      (el: HTMLElement, { part, leaving }) => {
        const top = el.parentElement!.getBoundingClientRect().top + window.scrollY;
        const y = leaving ? top + el.offsetHeight * part : top - window.innerHeight + el.offsetHeight * part;
        window.scrollTo({ top: y, behavior: "instant" });
      },
      { part, leaving },
    );
    // Scroll-driven animations take their place on the next frame.
    await page.evaluate(() => new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r))));
    return page.locator(".street-video").evaluate((el) => {
      const cs = getComputedStyle(el);
      return { scale: cs.scale === "none" ? 1 : parseFloat(cs.scale), radius: parseFloat(cs.borderTopLeftRadius) };
    });
  }

  test("grows from 90% as it scrolls in, shrinks to 95% as it scrolls away, and Pause works on the way", async ({
    page,
  }) => {
    await page.setViewportSize({ width: 1280, height: 800 });
    await page.goto("/", { waitUntil: "networkidle" });

    const entering = await scrollTo(page, 0.02);
    expect(entering.scale).toBeGreaterThanOrEqual(0.9);
    expect(entering.scale).toBeLessThan(0.91);
    expect(entering.radius).toBeGreaterThan(30);

    const half = await scrollTo(page, 0.5);
    expect(half.scale).toBeCloseTo(0.95, 1);
    const pause = page.getByRole("button", { name: "Pause the video" });
    await expect.poll(() => page.locator("video").evaluate((v: HTMLVideoElement) => v.paused)).toBe(false);
    await pause.click();
    await expect(page.getByRole("button", { name: "Play the video" })).toBeVisible();
    expect(await page.locator("video").evaluate((v: HTMLVideoElement) => v.paused)).toBe(true);

    expect(await scrollTo(page, 1.1)).toEqual({ scale: 1, radius: 0 });

    const leaving = await scrollTo(page, 0.98, true);
    expect(leaving.scale).toBeGreaterThanOrEqual(0.95);
    expect(leaving.scale).toBeLessThan(0.96);
    expect(leaving.radius).toBeGreaterThan(15);
    expect(leaving.radius).toBeLessThanOrEqual(16);
  });

  test("stays full size under 768 px wide", async ({ page }) => {
    await page.setViewportSize({ width: 767, height: 800 });
    await page.goto("/");
    expect(await scrollTo(page, 0.1)).toEqual({ scale: 1, radius: 0 });
  });
});

test.describe("step cards on the home page", () => {
  const cards = (page: Page) => page.getByRole("group", { name: "How to book a seat" });
  /** The titles of the cards that are wholly inside the row. */
  const inView = (page: Page) =>
    cards(page)
      .locator("ol")
      .evaluate((row) => {
        const box = row.getBoundingClientRect();
        return [...row.children]
          .filter((c) => {
            const r = c.getBoundingClientRect();
            return r.left >= box.left - 2 && r.right <= box.right + 2;
          })
          .map((c) => c.querySelector("h3")!.textContent!.replace(/^Step \d: /, ""));
      });

  for (const [width, first, second, count] of [
    [1280, ["Sign up", "Search", "Choose your seat"], ["Pay", "Board", "Travel"], "Steps 4 to 6 of 6"],
    [768, ["Sign up", "Search"], ["Choose your seat", "Pay"], "Steps 3 to 4 of 6"],
    [390, ["Sign up"], ["Search"], "Step 2 of 6"],
  ] as const) {
    test(`at ${width} px, Next and Previous show the next and the previous cards and say which`, async ({ page }) => {
      await page.setViewportSize({ width, height: 800 });
      await page.goto("/");
      const next = cards(page).getByRole("button", { name: "Next steps" });
      const previous = cards(page).getByRole("button", { name: "Previous steps" });
      await next.scrollIntoViewIfNeeded();
      expect(await inView(page)).toEqual(first);
      await expect(previous).toHaveAttribute("aria-disabled", "true");
      await next.click();
      await expect.poll(() => inView(page)).toEqual(second);
      await expect(cards(page).locator("[aria-live]")).toHaveText(count);
      await expect(previous).toHaveAttribute("aria-disabled", "false");
      await previous.click();
      await expect.poll(() => inView(page)).toEqual(first);
    });
  }

  test("at the last card Next stops, and keeps the focus", async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 800 });
    await page.goto("/");
    const next = cards(page).getByRole("button", { name: "Next steps" });
    await next.focus();
    await page.keyboard.press("Enter");
    await expect(next).toHaveAttribute("aria-disabled", "true");
    await expect(next).toBeFocused();
    await page.keyboard.press("Enter");
    // Next stops before the row has finished sliding, so wait for the end of the slide.
    await expect.poll(() => inView(page)).toEqual(["Pay", "Board", "Travel"]);
  });

  test("each card opens its own step; tabbing to a card brings it into view", async ({ page }) => {
    await page.setViewportSize({ width: 390, height: 800 });
    await page.goto("/");
    const links = cards(page).getByRole("link");
    await links.first().focus();
    for (let i = 0; i < 3; i++) await page.keyboard.press("Tab");
    await expect(links.nth(3)).toBeFocused();
    await expect.poll(() => inView(page)).toEqual(["Pay"]);
    await page.keyboard.press("Enter");
    await expect(page).toHaveURL(/\/how-it-works#pay$/);
  });

  test("without JavaScript every card shows and the buttons are hidden", async ({ browser }) => {
    const page = await browser.newPage({ javaScriptEnabled: false, viewport: { width: 1280, height: 800 } });
    await page.goto("/");
    expect(await inView(page)).toHaveLength(6);
    await expect(cards(page).getByRole("button", { name: "Next steps" })).toBeHidden();
    await page.close();
  });
});

test.describe("app screens on How it works", () => {
  const tour = (page: Page) => page.getByRole("group", { name: "Screens of the TroSky app" });
  const spoken = (page: Page) => tour(page).locator("[aria-live=polite]");
  const shown = (page: Page) => tour(page).locator("img[data-current=true]");

  test("the buttons and dots change the screen, going round at the ends, and each change is announced", async ({
    page,
  }) => {
    await page.goto("/how-it-works");
    const next = tour(page).getByRole("button", { name: "Next screen" });
    await expect(spoken(page)).toHaveText("Screen 1 of 3: Search");
    await expect(shown(page)).toHaveAttribute("alt", /home screen/);

    await next.click();
    await expect(spoken(page)).toHaveText("Screen 2 of 3: Choose a trip");
    await expect(shown(page)).toHaveAttribute("alt", /search results/);
    await next.click();
    await expect(spoken(page)).toHaveText("Screen 3 of 3: Choose your seat");
    await next.click();
    await expect(spoken(page)).toHaveText("Screen 1 of 3: Search");
    await tour(page).getByRole("button", { name: "Previous screen" }).click();
    await expect(spoken(page)).toHaveText("Screen 3 of 3: Choose your seat");

    const dot = tour(page).getByRole("button", { name: "Show screen 2: Choose a trip" });
    await dot.click();
    await expect(spoken(page)).toHaveText("Screen 2 of 3: Choose a trip");
    await expect(dot).toHaveAttribute("aria-current", "true");
    // The active dot is a pill; only the screen on show is read out.
    const widths = () =>
      tour(page)
        .locator("button[aria-current] > span")
        .evaluateAll((els) => els.map((el) => Math.round(el.getBoundingClientRect().width)));
    await expect.poll(widths).toEqual([10, 28, 10]);
    await expect(tour(page).getByRole("img")).toHaveCount(1);
    await expect(tour(page)).toContainText("The fares in these pictures are examples.");
  });

  test("the new screen fades in over the old one and settles from 102%", async ({ page }) => {
    await page.goto("/how-it-works");
    const screens = () =>
      tour(page)
        .locator("img")
        .evaluateAll((els) =>
          els.map((el) => {
            const cs = getComputedStyle(el);
            return [cs.opacity, cs.scale, cs.transitionDuration, cs.transitionDelay].join(" | ");
          }),
        );
    const on = "1 | 1 | 0.5s, 0.5s | 0s, 0s";
    const off = "0 | 1.02 | 0s, 0s | 0.5s, 0.5s";
    expect(await screens()).toEqual([on, off, off]);

    // Frozen 100 ms after the click: the old screen is still whole, underneath, so the phone never darkens.
    const [old, fresh] = await tour(page).evaluate(async (el) => {
      el.querySelector<HTMLElement>("[aria-label='Next screen']")!.click();
      await new Promise(requestAnimationFrame);
      const imgs = [...el.querySelectorAll("img")].slice(0, 2);
      for (const a of imgs.flatMap((img) => img.getAnimations())) {
        a.pause();
        a.currentTime = 100;
      }
      const now = imgs.map((img) => {
        const cs = getComputedStyle(img);
        return { opacity: +cs.opacity, scale: +cs.scale, z: cs.zIndex };
      });
      imgs.flatMap((img) => img.getAnimations()).forEach((a) => a.play());
      return now;
    });
    expect(old).toEqual({ opacity: 1, scale: 1, z: "auto" });
    expect(fresh.z).toBe("1");
    expect(fresh.opacity).toBeGreaterThan(0.1);
    expect(fresh.opacity).toBeLessThan(0.95);
    expect(fresh.scale).toBeGreaterThan(1);
    expect(fresh.scale).toBeLessThan(1.02);
    await expect.poll(screens).toEqual([off, on, off]);
  });

  test("works with the keyboard, the focus following the active dot", async ({ page }) => {
    await page.goto("/how-it-works");
    await tour(page).getByRole("button", { name: "Show screen 1: Search" }).focus();
    await page.keyboard.press("ArrowRight");
    await expect(spoken(page)).toHaveText("Screen 2 of 3: Choose a trip");
    await expect(tour(page).getByRole("button", { name: "Show screen 2: Choose a trip" })).toBeFocused();
    await page.keyboard.press("ArrowLeft");
    await page.keyboard.press("ArrowLeft");
    await expect(spoken(page)).toHaveText("Screen 3 of 3: Choose your seat");
    await page.keyboard.press("Tab");
    await expect(tour(page).getByRole("button", { name: "Next screen" })).toBeFocused();
    await page.keyboard.press("Enter");
    await expect(spoken(page)).toHaveText("Screen 1 of 3: Search");
  });

  test("never moves by itself", async ({ page }) => {
    await page.clock.install();
    await page.goto("/how-it-works");
    await tour(page).scrollIntoViewIfNeeded();
    await page.clock.runFor(60_000);
    await expect(spoken(page)).toHaveText("Screen 1 of 3: Search");
  });

  test("stands beside the steps, and below them on phones", async ({ page }) => {
    const places = () =>
      page.locator("#steps").evaluate((el) => {
        const steps = el.querySelector("ol")!.getBoundingClientRect();
        const phone = el.querySelector("[aria-roledescription=carousel]")!.getBoundingClientRect();
        return { beside: phone.left >= steps.right && phone.top < steps.bottom, below: phone.top >= steps.bottom };
      });
    await page.setViewportSize({ width: 1280, height: 800 });
    await page.goto("/how-it-works");
    expect(await places()).toEqual({ beside: true, below: false });
    await page.setViewportSize({ width: 375, height: 780 });
    expect(await places()).toEqual({ beside: false, below: true });
  });

  test("without JavaScript the first screen shows and the controls are hidden", async ({ browser }) => {
    const page = await browser.newPage({ javaScriptEnabled: false });
    await page.goto("/how-it-works");
    await expect(spoken(page)).toHaveText("Screen 1 of 3: Search");
    await expect(shown(page)).toBeVisible();
    await expect(tour(page).getByRole("button")).toHaveCount(0);
    await expect(tour(page)).toContainText("The fares in these pictures are examples.");
    await page.close();
  });

  test("with reduced motion the screen changes at once", async ({ browser }) => {
    const page = await browser.newPage({ reducedMotion: "reduce" });
    await page.goto("/how-it-works");
    await tour(page).getByRole("button", { name: "Next screen" }).click();
    await expect(spoken(page)).toHaveText("Screen 2 of 3: Choose a trip");
    const state = await tour(page)
      .locator("img")
      .evaluateAll((els) => els.map((el) => [getComputedStyle(el).opacity, getComputedStyle(el).scale].join(" ")));
    expect(state).toEqual(["0 none", "1 none", "0 none"]);
    await page.close();
  });
});
