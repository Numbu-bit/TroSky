/**
 * Draws the link-preview image, public/brand/link-preview-2.png (1200 x 630),
 * from template.html with the system Chrome. Run it after changing the
 * template, the logo or the tagline: `npm run og:image`. Apps that show
 * previews keep a copy of the image for a long time, so give a changed image
 * a new file name (and change it in src/lib/meta.ts).
 */
import { chromium } from "@playwright/test";
import { fileURLToPath } from "node:url";

const template = new URL("./template.html", import.meta.url);
const out = fileURLToPath(new URL("../../public/brand/link-preview-2.png", import.meta.url));

const browser = await chromium.launch({ channel: process.env.E2E_BROWSER_CHANNEL ?? "chrome" });
const page = await browser.newPage({ viewport: { width: 1200, height: 630 }, deviceScaleFactor: 1 });
await page.goto(template.href);
await page.evaluate(() => document.fonts.ready);
await page.screenshot({ path: out, clip: { x: 0, y: 0, width: 1200, height: 630 } });
await browser.close();
console.log(`Wrote ${out}`);
