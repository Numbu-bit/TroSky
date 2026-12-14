# Website security notes

- **No secrets in the browser.** The only backend setting is
  `NEXT_PUBLIC_API_URL`. Fares are always fetched from the API; the fare checker
  never calculates prices itself.
- **Headers** (`next.config.ts`): Content-Security-Policy limiting scripts to
  this site and network calls to this site and the API, `frame-ancestors 'none'`,
  `nosniff`, `X-Frame-Options: DENY`, a strict referrer policy and, in
  production, HSTS. The `X-Powered-By` header is off.
- **CSP limitation:** Next.js's bootstrap script needs `'unsafe-inline'` for
  scripts. Before launch, switch to a nonce-based CSP generated in `proxy.ts`
  so inline scripts need a per-request nonce.
- **XSS:** React escapes all text. `dangerouslySetInnerHTML` is used only for
  JSON-LD and the one-line `js` class script. JSON-LD must always go through
  `jsonLd()` (`src/lib/jsonLd.ts`), which escapes `<` so text such as a route
  name from the API cannot close the `<script>` tag. Never use plain
  `JSON.stringify` there, and never use `dangerouslySetInnerHTML` for anything else.
- **Forms:** validated in the browser for quick feedback and again by the API,
  which is the authority. A hidden honeypot field and the API's rate limit
  (5 per hour per address) slow down spam.
- **Dependencies:** `npm audit` reported 0 vulnerabilities on 4 December 2026
  (Next.js 16.5.0, React 19.3.1). Run `npm audit` in CI.
