# Website security notes

- **No secrets in the browser.** The only backend setting is
  `NEXT_PUBLIC_API_URL`. Fares are always fetched from the API; the fare checker
  never calculates prices itself.
- **Headers** (`next.config.ts`): Content-Security-Policy limiting scripts to
  this site and network calls to this site and the API, `frame-ancestors 'none'`,
  `nosniff`, `X-Frame-Options: DENY`, a strict referrer policy and, in
  production, HSTS. The `X-Powered-By` header is off.
- **CSP limitation:** Next.js's bootstrap script needs `'unsafe-inline'` for
  scripts. A nonce-based CSP generated in `proxy.ts` would remove it.
- **XSS:** React escapes all text. `dangerouslySetInnerHTML` is used only for
  JSON-LD and the one-line `js` class script. JSON-LD must always go through
  `jsonLd()` (`src/lib/jsonLd.ts`), which escapes `<` so text such as a route
  name from the API cannot close the `<script>` tag. Never use plain
  `JSON.stringify` there, and never use `dangerouslySetInnerHTML` for anything else.
- **Forms:** validated in the browser for quick feedback and again by the API,
  which is the authority. A hidden honeypot field and the API's rate limit
  (5 per hour per address) slow down spam.
- **Nonce, decided 22 December 2026 (decision 75): not now.** A nonce per
  request means no page can be prerendered or cached, on a site whose pages are
  almost all static. The site has no accounts, cookies or visitor content, so an
  injected script would have little to take. Do it if the site ever signs people in.
- **Isolation:** `Cross-Origin-Opener-Policy: same-origin`, and
  `upgrade-insecure-requests` when the site's address is https.
- **Reporting a problem:** `/.well-known/security.txt` (RFC 9116) names the
  support address and `/security`, the page with what to send. It is written at
  build time and expires 180 days later, so rebuild the site at least that often.
- **Account deletion by form** (`/delete-account`): anyone can type anyone's
  number, so the form only sends an enquiry. The team must confirm it with the
  account's holder, on the number or address stored with the account, first.
- **Dependencies:** `npm audit` reported 0 vulnerabilities on 4 December 2026
  (Next.js 16.5.0, React 19.3.1). CI runs it on
  every website pull request and fails on a high or critical one in what ships
  (`npm audit --omit=dev --audit-level=high`).
