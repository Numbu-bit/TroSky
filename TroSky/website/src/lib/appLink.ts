/**
 * Where the short link /app leads: the visitor's own app store when TroSky is
 * in it, otherwise the "Get the app" section. iPads that ask for desktop pages
 * say they are Macs, so they get the section, which shows both stores.
 */
export function appDestination(
  userAgent: string,
  stores: { appStoreUrl: string | null; playStoreUrl: string | null },
  fallback: string,
): string {
  if (/iPhone|iPad|iPod/i.test(userAgent)) return stores.appStoreUrl ?? fallback;
  if (/Android/i.test(userAgent)) return stores.playStoreUrl ?? fallback;
  return fallback;
}
