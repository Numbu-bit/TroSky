"use client";

import { ArrowUp } from "lucide-react";
import { useEffect, useState } from "react";
import { cn } from "@/lib/cn";

const R = 22;
const CIRCUMFERENCE = 2 * Math.PI * R;

/** Appears after 600 px of scroll, shows reading progress as a ring, scrolls
 *  smoothly to the top (instantly with reduced motion) and moves focus to the
 *  skip link so keyboard users are back at the start too. */
export function BackToTop() {
  const [visible, setVisible] = useState(false);
  const [progress, setProgress] = useState(0);

  useEffect(() => {
    let frame = 0;
    const onScroll = () => {
      cancelAnimationFrame(frame);
      frame = requestAnimationFrame(() => {
        const max = document.documentElement.scrollHeight - window.innerHeight;
        setVisible(window.scrollY > 600);
        setProgress(max > 0 ? Math.min(1, window.scrollY / max) : 0);
      });
    };
    // No measurement on mount: reading scroll and layout values during
    // hydration forces a full layout. Every scroll fires this listener,
    // including the browser restoring the scroll position.
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => {
      window.removeEventListener("scroll", onScroll);
      cancelAnimationFrame(frame);
    };
  }, []);

  function toTop() {
    const reduce = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    window.scrollTo({ top: 0, behavior: reduce ? "auto" : "smooth" });
    document.querySelector<HTMLElement>("a[href='#main']")?.focus({ preventScroll: true });
  }

  return (
    <button
      type="button"
      onClick={toTop}
      aria-label="Back to top"
      tabIndex={visible ? 0 : -1}
      aria-hidden={!visible}
      className={cn(
        "group fixed bottom-6 right-6 z-40 grid size-12 place-items-center rounded-full bg-route text-white shadow-[0_10px_30px_rgb(0_135_90/0.35)]",
        "transition-[opacity,transform,background-color] duration-250 ease-out-soft hover:bg-route-dark",
        visible ? "translate-y-0 opacity-100" : "pointer-events-none translate-y-3 opacity-0",
      )}
    >
      <svg viewBox="0 0 48 48" className="absolute inset-0 -rotate-90" aria-hidden>
        <circle cx="24" cy="24" r={R} fill="none" stroke="rgb(255 255 255 / 0.25)" strokeWidth="2" />
        <circle
          cx="24"
          cy="24"
          r={R}
          fill="none"
          stroke="#F4B333"
          strokeWidth="2"
          strokeLinecap="round"
          strokeDasharray={CIRCUMFERENCE}
          strokeDashoffset={CIRCUMFERENCE * (1 - progress)}
        />
      </svg>
      <ArrowUp className="relative size-5 transition-transform duration-150 group-hover:-translate-y-0.5" aria-hidden />
    </button>
  );
}
