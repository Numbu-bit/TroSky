import type { NextRequest } from "next/server";
import { appDestination } from "@/lib/appLink";
import { getAppHref, site } from "@/lib/site";

/**
 * /app: one short link for posters, QR codes and messages. Temporary and never
 * cached, because the answer depends on the phone and changes when the app
 * reaches a store. Only site.ts decides where it can lead.
 */
export function GET(request: NextRequest) {
  return new Response(null, {
    status: 307,
    headers: {
      // A path, not a full address: behind a proxy the server does not know its public name.
      Location: appDestination(request.headers.get("user-agent") ?? "", site, getAppHref),
      "Cache-Control": "no-store",
      Vary: "User-Agent",
    },
  });
}
