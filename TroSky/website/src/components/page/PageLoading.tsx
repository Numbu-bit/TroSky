"use client";

import { usePathname } from "next/navigation";
import { useEffect, useLayoutEffect, useState, type ReactNode } from "react";
import { onNavigationStart } from "@/lib/navigation";
import { CitySkeleton, RouteSkeleton, WhereWeRunSkeleton } from "./PageSkeletons";

/** A page that opens faster than this shows no skeleton, so nothing flashes. */
const WAIT_MS = 200;

/**
 * Runs `callback` once the browser has nothing else to do. A slow phone can
 * take longer than WAIT_MS to draw a page it already has: that page comes
 * first. While the browser is only waiting for the network, it runs at once.
 */
const whenIdle = (callback: () => void) =>
  "requestIdleCallback" in window ? window.requestIdleCallback(callback, { timeout: 500 }) : callback();

/** The pages that need the TroSky API, the only ones that can be slow. */
const skeletons = [
  { path: /^\/where-we-run$/, skeleton: () => <WhereWeRunSkeleton /> },
  { path: /^\/where-we-run\/([^/]+)$/, skeleton: (name: string) => <CitySkeleton name={name} /> },
  { path: /^\/routes\/([^/]+)$/, skeleton: (name: string) => <RouteSkeleton name={name} /> },
];

/** "madina-circle" in an address is about as long as the name on the page: "Madina Circle". */
const nameFrom = (slug = "") => slug.replace(/-/g, " ").replace(/\b[a-z]/g, (c) => c.toUpperCase());

function skeletonFor(path: string): ReactNode {
  for (const { path: pattern, skeleton } of skeletons) {
    const match = path.match(pattern);
    if (match) return skeleton(nameFrom(match[1]));
  }
  return null;
}

/**
 * Wraps every page. When a visitor follows a link to a page that is slow to
 * arrive, that page's skeleton takes the place of the current one until it
 * does, and screen readers hear "Loading" once.
 *
 * Do not add loading.tsx instead: Next.js then builds each page with the
 * skeleton showing and the content hidden until JavaScript runs, so without
 * JavaScript there is only the skeleton. Here the server still sends the whole
 * page with the right status code, and the skeleton exists only while moving
 * between pages.
 */
export function PageLoading({ children }: { children: ReactNode }) {
  const pathname = usePathname();
  const [state, setState] = useState({
    /** The page on screen. */
    pathname,
    /** The slow page being opened, while its skeleton shows. */
    opening: null as string | null,
    /** Back and Forward keep their place; a link starts at the top. */
    fromTop: true,
    /** This page took over from a skeleton, so its parts are already in place and do not rise in. */
    afterSkeleton: false,
  });
  // The new page has arrived: the skeleton goes in the same paint.
  if (state.pathname !== pathname) {
    setState({ pathname, opening: null, fromTop: true, afterSkeleton: state.opening !== null });
  }

  useEffect(() => {
    let timer: ReturnType<typeof setTimeout>;
    let latest = 0;
    const stop = onNavigationStart((url, type) => {
      clearTimeout(timer);
      const move = (latest += 1);
      const to = new URL(url, window.location.href).pathname;
      const show = () => {
        if (move !== latest) return; // the visitor has chosen something else since
        const opening = to !== pathname && skeletonFor(to) ? to : null;
        // Unless the page arrived just now and has already rendered.
        setState((s) =>
          s.pathname === pathname
            ? { ...s, opening, fromTop: type !== "traverse", afterSkeleton: s.afterSkeleton || opening !== null }
            : s,
        );
      };
      timer = setTimeout(() => whenIdle(show), WAIT_MS);
    });
    // Also runs when the page changes: one that arrived in time needs no skeleton.
    return () => {
      stop();
      clearTimeout(timer);
      latest = 0;
    };
  }, [pathname]);

  useLayoutEffect(() => {
    if (state.opening && state.fromTop) window.scrollTo({ top: 0, behavior: "instant" });
  }, [state.opening, state.fromTop]);

  const skeleton = state.opening && skeletonFor(state.opening);

  return (
    <>
      <span aria-live="polite" className="sr-only">
        {skeleton && "Loading"}
      </span>
      {skeleton && (
        <div aria-hidden data-skeleton>
          {skeleton}
        </div>
      )}
      <div hidden={Boolean(skeleton)} className={state.afterSkeleton ? "after-skeleton" : undefined}>
        {children}
      </div>
    </>
  );
}
