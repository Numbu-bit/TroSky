"use client";

import { useRef, type ReactNode } from "react";
import { cn } from "@/lib/cn";
import { usePointerFine } from "./usePointerFine";

/**
 * One pointer listener for a whole grid of `.spotlight` cards: each card gets
 * --x/--y relative to itself, so its glow and edge-light follow the cursor.
 * The edge-light shows in dark mode; light mode gets only a faint navy tint.
 */
export function SpotlightGroup({ children, className }: { children: ReactNode; className?: string }) {
  const ref = useRef<HTMLDivElement>(null);
  const frame = useRef(0);
  const enabled = usePointerFine();

  function onMove(e: React.PointerEvent) {
    if (!enabled || !ref.current) return;
    const { clientX, clientY } = e;
    cancelAnimationFrame(frame.current);
    frame.current = requestAnimationFrame(() => {
      ref.current?.querySelectorAll<HTMLElement>(".spotlight").forEach((card) => {
        const r = card.getBoundingClientRect();
        card.style.setProperty("--x", `${clientX - r.left}px`);
        card.style.setProperty("--y", `${clientY - r.top}px`);
      });
    });
  }

  return (
    <div
      ref={ref}
      className={cn(className)}
      onPointerMove={onMove}
      onPointerEnter={() => enabled && ref.current?.classList.add("spotlight-on")}
      onPointerLeave={() => ref.current?.classList.remove("spotlight-on")}
    >
      {children}
    </div>
  );
}
