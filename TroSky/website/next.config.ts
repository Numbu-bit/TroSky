import type { NextConfig } from "next";
import { PHASE_PRODUCTION_BUILD } from "next/constants";

/**
 * NEXT_PUBLIC_SITE_URL is the public address in canonical links, link
 * previews, structured data and the sitemap. It is fixed into the build, so a
 * production build without it would point all of those at localhost: stop the
 * build instead.
 */
function requireSiteUrl() {
  const value = process.env.NEXT_PUBLIC_SITE_URL;
  let url: URL | null = null;
  try {
    url = value ? new URL(value) : null;
  } catch {
    /* reported below */
  }
  if (!url || !/^https?:$/.test(url.protocol)) {
    throw new Error(
      `NEXT_PUBLIC_SITE_URL must be the site's public address, e.g. https://troskiconnectgh.onrender.com (got ${
        value ? JSON.stringify(value) : "nothing"
      }). Set it in .env.local or the host's environment before building.`,
    );
  }
}

const apiOrigin = (() => {
  try {
    return new URL(process.env.NEXT_PUBLIC_API_URL ?? "http://localhost:8000").origin;
  } catch {
    return "http://localhost:8000";
  }
})();

const isProd = process.env.NODE_ENV === "production";

// Search engines index the site only when SITE_INDEXING is "on" (the public
// launch). Otherwise every response asks them not to: a noindex header rather
// than a robots.txt block, which would stop crawlers from ever seeing it.
const indexing = process.env.SITE_INDEXING === "on";

// Security headers for every page (pre-launch checklist items 4 and 5).
// The CSP blocks framing, plugins, foreign form targets and any network call
// except to this site and the TroSky API. Scripts are limited to this origin;
// Next.js needs 'unsafe-inline' for its bootstrap script: a nonce would stop
// every page from being prerendered (see docs/security.md).
const csp = [
  "default-src 'self'",
  `script-src 'self' 'unsafe-inline'${isProd ? "" : " 'unsafe-eval'"}`,
  "style-src 'self' 'unsafe-inline'",
  "img-src 'self' data: blob:",
  "font-src 'self'",
  `connect-src 'self' ${apiOrigin}${isProd ? "" : " ws:"}`,
  "frame-ancestors 'none'",
  "base-uri 'self'",
  "form-action 'self'",
  "object-src 'none'",
  // Only where the site itself is served over https (not `npm start` on a laptop).
  ...(process.env.NEXT_PUBLIC_SITE_URL?.startsWith("https://") ? ["upgrade-insecure-requests"] : []),
].join("; ");

const securityHeaders = [
  { key: "Content-Security-Policy", value: csp },
  { key: "X-Content-Type-Options", value: "nosniff" },
  { key: "X-Frame-Options", value: "DENY" },
  { key: "Cross-Origin-Opener-Policy", value: "same-origin" },
  { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
  { key: "Permissions-Policy", value: "camera=(), microphone=(), geolocation=(self)" },
  ...(isProd ? [{ key: "Strict-Transport-Security", value: "max-age=63072000; includeSubDomains; preload" }] : []),
  ...(indexing ? [] : [{ key: "X-Robots-Tag", value: "noindex, nofollow" }]),
];

const nextConfig: NextConfig = {
  poweredByHeader: false,
  reactStrictMode: true,
  // /partners became /fleet-owners (2026-12-13); old links and bookmarks still work.
  async redirects() {
    return [
      { source: "/partners", destination: "/fleet-owners", permanent: true },
      // Route pages live under /routes/…; the list of them is by city.
      { source: "/routes", destination: "/where-we-run", permanent: false },
    ];
  },
  async headers() {
    return [{ source: "/:path*", headers: securityHeaders }];
  },
};

export default function config(phase: string): NextConfig {
  if (phase === PHASE_PRODUCTION_BUILD) requireSiteUrl();
  return nextConfig;
}
