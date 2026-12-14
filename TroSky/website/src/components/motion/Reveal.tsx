"use client";

import { useEffect, useRef, type ElementType, type ReactNode } from "react";
import { cn } from "@/lib/cn";

type Props = {
  children: ReactNode;
  as?: ElementType;
  className?: string;
  /** Position in a staggered group; delays 80 ms per step, capped at 6 steps. */
  index?: number;
  id?: string;
};

/**
 * Fades and slides content up from below when 15% of it is on screen, once.
 * Hidden-before-reveal styling lives in CSS behind `.js`, so the content is
 * in the HTML and readable without JavaScript, and reduced motion shows it
 * immediately.
 */
export function Reveal({ children, as: Tag = "div", className, index = 0, id }: Props) {
  const ref = useRef<HTMLElement>(null);

  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    if (!("IntersectionObserver" in window)) {
      el.classList.add("is-visible");
      return;
    }
    const io = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (entry.isIntersecting) {
            entry.target.classList.add("is-visible");
            io.unobserve(entry.target);
          }
        }
      },
      { threshold: 0.15, rootMargin: "0px 0px -10% 0px" },
    );
    io.observe(el);
    return () => io.disconnect();
  }, []);

  return (
    <Tag
      ref={ref}
      id={id}
      className={cn("reveal", className)}
      style={{ "--reveal-delay": `${Math.min(index, 6) * 80}ms` } as React.CSSProperties}
    >
      {children}
    </Tag>
  );
}
