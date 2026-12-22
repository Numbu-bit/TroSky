"use client";

import { RotateCw } from "lucide-react";
import { useEffect, useRef } from "react";
import { Button, ButtonLink } from "@/components/ui/Button";

/**
 * Any page that fails to load: usually the TroSky API is down or too slow to
 * answer. The header and footer stay, so visitors can go elsewhere. Says what
 * happened in plain words and never shows the error itself; the details go to
 * the server log (Next.js gives the browser only a reference, `digest`).
 */
export default function ErrorPage({ error, retry }: { error: unknown; retry: () => void }) {
  const heading = useRef<HTMLHeadingElement>(null);

  useEffect(() => {
    console.error(error);
    // Screen reader and keyboard users start at the message, not the top of the page.
    heading.current?.focus();
  }, [error]);

  return (
    <div className="mx-auto max-w-300 px-5 pb-32 pt-[calc(var(--nav-h)+80px)] sm:px-8">
      <p className="text-sm font-semibold text-route dark:text-emerald">Something went wrong</p>
      <h1 ref={heading} tabIndex={-1} className="mt-3 type-h1 text-(--heading) focus-visible:outline-none">
        This page did not load
      </h1>
      <p className="mt-5 max-w-[50ch] text-lg leading-8 text-(--muted)">
        The problem is on our side, not yours. Please try again in a moment. If the page still does not load, please
        return in a few minutes.
      </p>
      <div className="mt-9 flex flex-wrap gap-3">
        <Button size="lg" onClick={() => retry()}>
          <RotateCw className="size-5" aria-hidden />
          Try again
        </Button>
        <ButtonLink href="/" size="lg" variant="secondary">
          Go to the home page
        </ButtonLink>
      </div>
    </div>
  );
}
