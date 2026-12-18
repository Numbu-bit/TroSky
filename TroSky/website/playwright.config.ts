import { defineConfig, devices } from "@playwright/test";

/**
 * End-to-end checks for the quality gates: link crawl, accessibility (axe,
 * light and dark), 360 px layout, no-JavaScript reading and the menus.
 *
 * Runs against a production build: `npm run build`, then `npm run e2e`
 * (starts `next start` on port 3100 unless E2E_BASE_URL points elsewhere).
 * The API must be running, with published data, for the city and route pages.
 */
const baseURL = process.env.E2E_BASE_URL ?? "http://localhost:3100";

export default defineConfig({
  testDir: "e2e",
  globalSetup: "./e2e/global-setup.ts",
  timeout: 5 * 60_000,
  expect: { timeout: 10_000 },
  fullyParallel: true,
  reporter: [["list"]],
  use: {
    baseURL,
    // The system Chrome, so no browser download is needed. Set
    // E2E_BROWSER_CHANNEL=chromium to use Playwright's own build instead.
    channel: process.env.E2E_BROWSER_CHANNEL ?? "chrome",
  },
  projects: [{ name: "chrome", use: { ...devices["Desktop Chrome"] } }],
  webServer: process.env.E2E_BASE_URL
    ? undefined
    : { command: "npm run start -- -p 3100", url: baseURL, reuseExistingServer: true, timeout: 120_000 },
});
