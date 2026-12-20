"use client";

import { RotateCw } from "lucide-react";
import { useEffect } from "react";
import { cn } from "@/lib/cn";
import { inter, interLatinExt, jakarta, jakartaLatinExt } from "./fonts";
import "./globals.css";

/**
 * The last resort, if the site's frame itself (header, footer) fails. It
 * replaces the whole page, so it brings its own <html>, fonts and styles.
 * Ordinary page errors use error.tsx instead.
 */
export default function GlobalError({ error, retry }: { error: unknown; retry: () => void }) {
  useEffect(() => console.error(error), [error]);

  return (
    <html
      lang="en-GH"
      className={cn(inter.variable, interLatinExt.variable, jakarta.variable, jakartaLatinExt.variable)}
    >
      <body>
        <title>Something went wrong | TroSky</title>
        <main className="mx-auto max-w-300 px-5 py-24 sm:px-8">
          <p className="text-sm font-semibold text-route">Something went wrong</p>
          <h1 className="mt-3 type-h1 text-(--heading)">TroSky did not load</h1>
          <p className="mt-5 max-w-[50ch] text-lg leading-8 text-(--muted)">
            The problem is on our side, not yours. Please try again in a moment. If the page still does not load, please
            return in a few minutes.
          </p>
          <div className="mt-9 flex flex-wrap gap-3">
            <button
              type="button"
              onClick={() => retry()}
              className="inline-flex h-12 items-center justify-center gap-2 rounded-full bg-route px-6 text-base font-semibold whitespace-nowrap text-white hover:bg-route-dark"
            >
              <RotateCw className="size-5" aria-hidden />
              Try again
            </button>
            {/* eslint-disable-next-line @next/next/no-html-link-for-pages -- a full page load, in case the client app is what failed */}
            <a
              href="/"
              className="inline-flex h-12 items-center justify-center rounded-full border border-(--border) px-6 text-base font-semibold whitespace-nowrap text-(--heading)"
            >
              Go to the home page
            </a>
          </div>
        </main>
      </body>
    </html>
  );
}
