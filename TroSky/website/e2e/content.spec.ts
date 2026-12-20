import { expect, test } from "@playwright/test";
import copyRules from "../scripts/copy-rules.json";
import { allowedFigures, facts, inWords } from "../src/lib/facts";
import { readCrawl, readableText } from "./crawl";

/**
 * What the site says: no banned claim on any page, no figure that is not in
 * src/lib/facts.ts, and FAQ structured data that matches the visible answers.
 */

const rules = copyRules.rules.map((r) => ({ ...r, re: new RegExp(r.pattern, `${r.flags}g`) }));
const pages = () => readCrawl().filter((p) => p.status === 200);

test.describe("copy", () => {
  test("no page makes a claim the site must never make", () => {
    const problems = pages().flatMap((p) =>
      rules.flatMap((r) => [...p.text.matchAll(r.re)].map((m) => `${p.url}: [${r.id}] "${m[0].trim()}"`)),
    );
    expect(problems).toEqual([]);
  });

  test("the copy rules catch what they are for and pass the site's own wording", () => {
    const caught = (text: string) =>
      rules.filter((r) => new RegExp(r.pattern, r.flags).test(readableText(text))).map((r) => r.id);
    // Each banned claim is caught...
    expect(caught("<p>Cheaper than Uber.</p>")).toContain("competitor");
    expect(caught("<p>Unlike bolt, we...</p>")).toContain("competitor");
    expect(caught("<p>A car comes to your door.</p>")).toContain("door");
    expect(caught("<p>Door-to-door rides.</p>")).toContain("door");
    expect(caught("<p>Enter the SMS code we send you.</p>")).toContain("sms-code");
    expect(caught("<p>SOS texts your contacts.</p>")).toContain("texts-contacts");
    expect(caught("<p>SOS alerts your emergency contacts.</p>")).toContain("texts-contacts");
    expect(caught("<p>Refunds arrive within 3 working days.</p>")).toContain("refund-time");
    expect(caught("<p>Within 24 hours you get your refund.</p>")).toContain("refund-time");
    expect(caught("<p>Your refund is paid in two weeks.</p>")).toContain("refund-time");
    expect(caught("<p>Accra to Kasoa has a fixed fare.</p>")).toContain("fixed-fare");
    expect(caught("<p>Log in to the owner portal.</p>")).toContain("owner-web-portal");
    // ...and the site's own sentences are not.
    for (const ok of [
      "<p>Ride-hailing apps send a car for you alone.</p>",
      "<p>Press the SOS button during a trip to alert the TroSky safety team immediately.</p>",
      "<p>You can cancel in the app, and you qualify for a refund immediately.</p>",
      "<p>Your seat is held for up to 10 minutes while you pay.</p><p>The TroSky team approves each refund.</p>",
      "<p>TroSky emails you a 6-digit code to confirm your account.</p>",
      "<p>Emergency contacts. Save the details of the people to contact in an emergency.</p>",
    ]) {
      expect(caught(ok), ok).toEqual([]);
    }
  });
});

/** README.md, "Writing style": no contractions, and one term for one thing. */
const style = [
  { why: "write contractions in full", re: /\b\w+(?:n[’']t|[’'](?:ll|re|ve|d|m))\b/gi },
  { why: "write contractions in full", re: /\b(?:it|that|there|here|what|who|where|how|let|he|she)[’']s\b/gi },
  { why: 'write "MTN Mobile Money" or "mobile money"', re: /\bMoMo\b/gi },
  { why: 'write "fleet owner"', re: /\bvehicle owners?\b/gi },
  { why: 'write "driver’s licence"', re: /\blicense\b|(?<!driver’s )\blicences?\b/gi },
  { why: 'write "for example"', re: /\be\.g\./gi },
];

test.describe("writing style", () => {
  test("every page is written in professional English, with the same terms", () => {
    const problems = pages().flatMap((p) =>
      style.flatMap((s) => [...p.text.matchAll(s.re)].map((m) => `${p.url}: "${m[0]}" (${s.why})`)),
    );
    expect(problems).toEqual([]);
  });

  test("the check catches what it is for", () => {
    const caught = (text: string) => style.some((s) => new RegExp(s.re.source, "i").test(text));
    for (const bad of [
      "They don’t.",
      "You'll see.",
      "It’s here.",
      "Let's go.",
      "MoMo",
      "a vehicle owner",
      "e.g. Madina",
    ]) {
      expect(caught(bad), bad).toBe(true);
    }
    for (const ok of ["Ghana’s shared transport app", "each vehicle’s documents", "a valid driver’s licence"]) {
      expect(caught(ok), ok).toBe(false);
    }
  });
});

test.describe("the About page", () => {
  const about = () => pages().find((p) => p.url === "/about");

  test("has its sections, the source of its one statistic and the links to the rest of the site", () => {
    const page = about();
    expect(page?.h1).toBe("About TroSky");
    expect(page?.title).toBe("About us | TroSky");
    expect(page?.ids).toEqual(expect.arrayContaining(["why-trosky", "values", "plan", "work-with-us", "get-the-app"]));
    expect(page?.links).toEqual(
      expect.arrayContaining([
        "/how-it-works",
        "/drive",
        "/fleet-owners",
        "/drive/sign-up",
        "/fleet-owners/sign-up",
        "/contact",
      ]),
    );
    expect(page?.text).toMatch(
      /more than half of motorised trips to work[\s\S]*Source: World Bank, Connecting the Dots, 2021\./,
    );
    expect(page?.text).toContain("These plans may change as TroSky develops.");
  });

  test("is linked from the footer of every page and from the home page's own text", () => {
    const missing = pages().filter((p) => !p.links.includes("/about"));
    expect(missing.map((p) => p.url)).toEqual([]);
    expect(pages().find((p) => p.url === "/")?.anchors).toContainEqual(["/about", "why-trosky"]);
  });
});

/** Figures that are stated with a unit: "10 minutes", "about two minutes", "30 days", "6-digit". */
const NUMBER = String.raw`\d+(?:[.,]\d+)?|zero|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|fifteen|twenty|thirty`;
const UNIT = String.raw`minutes?|mins?|hours?|hrs?|days?|weeks?|months?|seats?|digits?|passengers?|percent|per cent`;
const counted = new RegExp(String.raw`\b(${NUMBER})\s*(?:-\s*)?(${UNIT})\b`, "gi");

const singular = (unit: string) => unit.toLowerCase().replace(/s$/, "");
const allowedCounts = new Set([
  `${facts.seatHoldMinutes} minute`,
  `${inWords(facts.driverAcceptTypicalMinutes)} minute`,
  `${facts.insuranceGraceDays} day`,
  `${facts.maxSeatsPerBooking} seat`,
  `${facts.signupCode.digits} digit`,
  // The product itself: "book one seat".
  "one seat",
]);

test.describe("figures", () => {
  test("every amount of money is a figure from facts.ts, written as GH₵", () => {
    const problems = pages().flatMap((p) => [
      ...[...p.text.matchAll(/GH₵\s?\d+(?:,\d{3})*(?:\.\d+)?/g)]
        .map((m) => m[0].replace(/\s/g, ""))
        .filter((amount) => !allowedFigures.money.includes(amount))
        .map((amount) => `${p.url}: ${amount} is not in facts.ts`),
      ...[...p.text.matchAll(/\bGHS\s?\d|GH¢|\bGHC\s?\d|\d\s?cedis?\b|(?<!GH)₵\s?\d/g)].map(
        (m) => `${p.url}: "${m[0]}" should be written as GH₵`,
      ),
    ]);
    expect(problems).toEqual([]);
  });

  test("every percentage is a figure from facts.ts", () => {
    const problems = pages().flatMap((p) =>
      [...p.text.matchAll(/\d+(?:\.\d+)?\s?%/g)]
        .map((m) => m[0].replace(/\s/g, ""))
        .filter((pct) => !allowedFigures.percent.includes(pct))
        .map((pct) => `${p.url}: ${pct} is not in facts.ts`),
    );
    expect(problems).toEqual([]);
  });

  test("every count of minutes, days, seats and digits is a figure from facts.ts", () => {
    const problems = pages().flatMap((p) =>
      [...p.text.matchAll(counted)]
        .map((m) => `${m[1].toLowerCase()} ${singular(m[2])}`)
        .filter((figure) => !allowedCounts.has(figure))
        .map((figure) => `${p.url}: "${figure}" is not in facts.ts`),
    );
    expect(problems).toEqual([]);
  });

  test("the key figures appear where the content doc puts them", () => {
    const text = (url: string) => pages().find((p) => p.url === url)?.text ?? "";
    expect(text("/fares")).toContain(allowedFigures.money[0]);
    expect(text("/drive")).toContain(allowedFigures.percent[0]);
    expect(text("/drive")).toContain(allowedFigures.money[1]);
    expect(text("/how-it-works")).toMatch(/email/i);
  });
});

test.describe("FAQ structured data", () => {
  const squash = (s: string) => s.replace(/\s+/g, " ").trim();

  test("every FAQPage lists exactly the questions and answers the page shows", () => {
    const problems = pages().flatMap((p) => {
      const ld = p.jsonLd.find((d) => d?.["@type"] === "FAQPage") as
        { mainEntity: { name: string; acceptedAnswer: { text: string } }[] } | undefined;
      if (!ld) return p.faqs.length ? [`${p.url}: shows ${p.faqs.length} questions but has no FAQPage`] : [];
      const data = ld.mainEntity.map((e) => ({ q: squash(e.name), a: squash(e.acceptedAnswer.text) }));
      const shown = p.faqs.map((f) => ({ q: squash(f.q), a: squash(f.a) }));
      return JSON.stringify(data) === JSON.stringify(shown) ? [] : [`${p.url}: FAQPage does not match the visible FAQ`];
    });
    expect(problems).toEqual([]);
  });

  test("the FAQ page has every question from the content doc", () => {
    const faq = pages().find((p) => p.url === "/faq");
    // 14 for passengers, 4 for drivers and owners, 1 for help.
    expect(faq?.faqs).toHaveLength(19);
  });
});
