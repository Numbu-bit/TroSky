import { expect, test } from "@playwright/test";
import { appDestination } from "../src/lib/appLink";
import { site } from "../src/lib/site";

/**
 * Files and links that something outside the site depends on: the app, the app
 * stores and security researchers. And the account-deletion form.
 */

test("app-config.json keeps the shape the app's forced update reads", async ({ request }) => {
  const res = await request.get("/app-config.json", { maxRedirects: 0 });
  expect(res.status()).toBe(200);
  expect(res.headers()["content-type"]).toMatch(/^application\/json/);
  const config = (await res.json()) as Record<string, { min_build: unknown; store_url: unknown }>;
  for (const platform of ["android", "ios"]) {
    expect(Number.isInteger(config[platform].min_build), platform).toBe(true);
    expect(config[platform].min_build as number, platform).toBeGreaterThanOrEqual(0);
    expect(config[platform].store_url, platform).toMatch(/^$|^https:\/\//);
  }
});

test("security.txt is plain text with a contact and an expiry date in the coming year", async ({ request }) => {
  const res = await request.get("/.well-known/security.txt", { maxRedirects: 0 });
  expect(res.status()).toBe(200);
  expect(res.headers()["content-type"]).toMatch(/^text\/plain/);
  const text = await res.text();
  expect(text).toMatch(/^Contact: (mailto:|https?:)/m);
  const expires = [...text.matchAll(/^Expires: (.+)$/gm)].map((m) => Date.parse(m[1]));
  expect(expires).toHaveLength(1);
  expect(expires[0]).toBeGreaterThan(Date.now());
  expect(expires[0]).toBeLessThan(Date.now() + 365 * 24 * 60 * 60 * 1000);
  const policy = text.match(/^Policy: (.+)$/m)?.[1] ?? "";
  expect((await request.get(new URL(policy).pathname)).status()).toBe(200);
});

test.describe("/app", () => {
  const android = "Mozilla/5.0 (Linux; Android 14; SM-A057F) AppleWebKit/537.36 Chrome/130.0 Mobile Safari/537.36";
  const iphone = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 Mobile/15E148";
  const windows = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/130.0 Safari/537.36";

  test("leads each phone to its own store, and everyone else to the download section", () => {
    const stores = { appStoreUrl: "https://apps.example/ios", playStoreUrl: "https://apps.example/android" };
    expect(appDestination(android, stores, "/#x")).toBe(stores.playStoreUrl);
    expect(appDestination(iphone, stores, "/#x")).toBe(stores.appStoreUrl);
    expect(appDestination(windows, stores, "/#x")).toBe("/#x");
    expect(appDestination("", stores, "/#x")).toBe("/#x");
    // In one store only: the other phone sees the section, not the wrong store.
    expect(appDestination(iphone, { ...stores, appStoreUrl: null }, "/#x")).toBe("/#x");
  });

  test("answers with a redirect that is never cached", async ({ request }) => {
    for (const [agent, store] of [
      [android, site.playStoreUrl],
      [iphone, site.appStoreUrl],
      [windows, null],
    ] as const) {
      const res = await request.get("/app", { maxRedirects: 0, headers: { "user-agent": agent } });
      expect(res.status()).toBe(307);
      expect(res.headers().location).toBe(store ?? "/#get-the-app");
      expect(res.headers()["cache-control"]).toContain("no-store");
    }
  });
});

test("the list of routes is on Where we operate", async ({ request }) => {
  const res = await request.get("/routes", { maxRedirects: 0 });
  expect(res.status()).toBe(307);
  expect(res.headers().location).toBe("/where-we-run");
});

test("the account-deletion form checks its fields, then sends a request that names itself", async ({ page }) => {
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
  await page.goto("/delete-account");
  const form = page.getByRole("form", { name: "Ask us to delete your account" });
  await form.getByLabel("Full name").fill("Ama Mensah");
  await form.getByRole("button", { name: "Send" }).click();
  await expect(form.getByText("Please enter the phone number of the account.")).toBeVisible();
  await expect(form.getByText("Please select the type of account.")).toBeVisible();
  await expect(form.getByText("Please tick the box so that the TroSky team can act on your request.")).toBeVisible();
  expect(sent).toHaveLength(0);

  await form.getByLabel("Phone number of the account").fill("024 123 4567");
  await form.getByRole("radio", { name: "Driver" }).check();
  await form.getByRole("checkbox", { name: /erase my profile details/ }).check();
  await form.getByRole("checkbox", { name: /This is my account/ }).check();
  await form.getByRole("button", { name: "Send" }).click();
  await expect(page.getByRole("status")).toContainText("Nothing is deleted before that.");
  await expect(page.getByRole("status")).toContainText("ENQ-TEST01");
  expect(sent).toEqual([
    expect.objectContaining({
      kind: "general",
      phone_number: "024 123 4567",
      message:
        "ACCOUNT DELETION REQUEST\nNot verified. Confirm it only on the phone number or email address stored with the account, not on the ones given here.\nAccount type: Driver\nAlso erase profile details: yes",
      consent: true,
      source_page: "/delete-account",
    }),
  ]);
});
