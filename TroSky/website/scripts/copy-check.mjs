// Fails the build when a built page makes a claim the site must never make.
// Runs after `next build` (npm "postbuild"): reads every prerendered page in
// .next/server/app and checks its text against scripts/copy-rules.json.
// Pages rendered per request (the help search) are checked by the end-to-end
// crawl, which uses the same rules.

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const appDir = path.join(here, "..", ".next", "server", "app");
const { rules } = JSON.parse(fs.readFileSync(path.join(here, "copy-rules.json"), "utf8"));

/** Text a reader or search engine sees: body text, alt text, labels, title and meta description. */
export function readableText(html) {
  const attrs = [...html.matchAll(/\s(?:content|alt|aria-label|title|placeholder)="([^"]*)"/g)].map((m) => m[1]);
  const body = html
    .replace(/<script(?![^>]*application\/ld\+json)[^>]*>[\s\S]*?<\/script>/g, "")
    .replace(/<style[^>]*>[\s\S]*?<\/style>/g, "")
    .replace(/<!--[\s\S]*?-->/g, "")
    .replace(/<\/(?:p|li|h[1-6]|dt|dd|div|section|summary|button|a|label|td|th|figcaption|title)>/g, "\n")
    .replace(/<br\s*\/?>/g, "\n")
    .replace(/<[^>]+>/g, "");
  return [body, ...attrs]
    .join("\n")
    .replace(/&quot;/g, '"')
    .replace(/&#x27;|&#39;/g, "'")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&nbsp;/g, " ")
    .replace(/&amp;/g, "&")
    .replace(/[ \t]+/g, " ");
}

function htmlFiles(dir) {
  return fs.readdirSync(dir, { withFileTypes: true }).flatMap((e) => {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) return htmlFiles(p);
    return e.name.endsWith(".html") ? [p] : [];
  });
}

if (!fs.existsSync(appDir)) {
  console.error("copy check: no build found in .next/server/app; run `next build` first.");
  process.exit(1);
}

const files = htmlFiles(appDir);
if (files.length === 0) {
  console.error("copy check: the build has no prerendered pages to check.");
  process.exit(1);
}

const problems = [];
for (const file of files) {
  const text = readableText(fs.readFileSync(file, "utf8"));
  for (const rule of rules) {
    for (const m of text.matchAll(new RegExp(rule.pattern, `${rule.flags}g`))) {
      problems.push(`${path.relative(appDir, file)}: [${rule.id}] "${m[0].trim()}" (${rule.why})`);
    }
  }
}

if (problems.length) {
  console.error(`copy check failed: ${problems.length} problem(s)\n${problems.join("\n")}`);
  process.exit(1);
}
console.log(`copy check: ${files.length} pages, ${rules.length} rules, no problems.`);
