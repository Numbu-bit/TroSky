// Regenerates src/lib/api/schema.d.ts from the running API's OpenAPI spec.
// Works on Windows, macOS and Linux (no shell syntax). Usage: npm run api:types
// The API must be running; NEXT_PUBLIC_API_URL picks it (default localhost:8000).
import { execFileSync } from "node:child_process";
import { writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const api = process.env.NEXT_PUBLIC_API_URL ?? "http://localhost:8000";
const specFile = path.join(root, "src/lib/api/openapi.json");
const typesFile = path.join(root, "src/lib/api/schema.d.ts");

const res = await fetch(`${api}/openapi.json`);
if (!res.ok) {
  console.error(`Could not fetch ${api}/openapi.json: HTTP ${res.status}. Is the API running?`);
  process.exit(1);
}
writeFileSync(specFile, JSON.stringify(await res.json(), null, 2) + "\n");

const require = createRequire(import.meta.url);
const pkg = require.resolve("openapi-typescript/package.json");
const cli = path.join(path.dirname(pkg), "bin/cli.js");
execFileSync(process.execPath, [cli, specFile, "-o", typesFile], { stdio: "inherit" });
