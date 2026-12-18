"use client";

import { useEffect, useRef, type ReactNode } from "react";
import { cn } from "@/lib/cn";
import { usePointerFine } from "./usePointerFine";

type Props = {
  children: ReactNode;
  className?: string;
  /** "button": pull up to 12 px, felt from 40 px away. "card": 6 px pull plus up to 4° tilt. */
  variant?: "button" | "card";
};

// Spring constants (stiffness, damping, mass): a quick pull and a soft settle.
const STIFFNESS = 150;
const DAMPING = 15;
const MASS = 0.4;
const STEP = 1 / 120; // seconds per integration step, for a stable spring at any frame rate
const TILT = 4; // degrees, cards only

/* One pointer listener for every magnetic element. Nearness is worked out from
   each element's box plus its catch distance, so no invisible box is laid over
   the page: a catch zone never covers a neighbouring link or button. */
type Target = { box: HTMLElement; margin: number; near: boolean; pull: (dx: number, dy: number) => void };
const targets = new Set<Target>();
let pointer: { x: number; y: number } | null = null;
let queued = 0;

function track() {
  queued = 0;
  const p = pointer;
  for (const t of targets) {
    // The outer box is never transformed, so the pull does not shift its own target.
    const r = t.box.getBoundingClientRect();
    const m = t.margin;
    const near = p !== null && p.x >= r.left - m && p.x <= r.right + m && p.y >= r.top - m && p.y <= r.bottom + m;
    if (near) t.pull(p.x - (r.left + r.width / 2), p.y - (r.top + r.height / 2));
    else if (t.near) t.pull(0, 0);
    t.near = near;
  }
}
const queue = () => {
  if (!queued) queued = requestAnimationFrame(track);
};
function onPointerMove(e: PointerEvent) {
  pointer = e.pointerType === "mouse" ? { x: e.clientX, y: e.clientY } : null;
  queue();
}
function onPointerOut(e: PointerEvent) {
  if (e.relatedTarget) return; // still inside the page
  pointer = null;
  queue();
}
function register(t: Target) {
  if (targets.size === 0) {
    document.addEventListener("pointermove", onPointerMove, { passive: true });
    document.addEventListener("pointerout", onPointerOut, { passive: true });
    window.addEventListener("scroll", queue, { passive: true }); // the page moves under a still pointer
  }
  targets.add(t);
  return () => {
    targets.delete(t);
    if (targets.size === 0) {
      document.removeEventListener("pointermove", onPointerMove);
      document.removeEventListener("pointerout", onPointerOut);
      window.removeEventListener("scroll", queue);
    }
  };
}

type Spring = { tx: number; ty: number; x: number; y: number; vx: number; vy: number; raf: number; last: number };

/**
 * Magnetic pull towards the pointer. Only with a mouse (fine pointer) and no
 * reduced-motion preference; keyboard focus never moves the element.
 *
 * A small spring runs in requestAnimationFrame and writes the transform
 * directly, so the effect costs no React renders and no animation library.
 */
export function Magnetic({ children, className, variant = "button" }: Props) {
  const box = useRef<HTMLDivElement>(null);
  const ref = useRef<HTMLDivElement>(null);
  const enabled = usePointerFine();
  const isCard = variant === "card";
  const max = isCard ? 6 : 12;

  useEffect(() => {
    const outer = box.current;
    const el = ref.current;
    if (!enabled || !outer || !el) return;
    const s: Spring = { tx: 0, ty: 0, x: 0, y: 0, vx: 0, vy: 0, raf: 0, last: 0 };
    const clamp = (v: number) => Math.max(-max, Math.min(max, v));
    const tilt = (v: number) => (isCard ? (clamp(v) / max) * TILT : 0);

    const frame = (now: number) => {
      const dt = Math.min(0.064, Math.max(0, (now - s.last) / 1000));
      s.last = now;
      for (let t = 0; t < dt; t += STEP) {
        const h = Math.min(STEP, dt - t);
        s.vx += ((-STIFFNESS * (s.x - s.tx) - DAMPING * s.vx) / MASS) * h;
        s.vy += ((-STIFFNESS * (s.y - s.ty) - DAMPING * s.vy) / MASS) * h;
        s.x += s.vx * h;
        s.y += s.vy * h;
      }
      const settled =
        Math.abs(s.x - s.tx) < 0.02 && Math.abs(s.y - s.ty) < 0.02 && Math.abs(s.vx) < 0.02 && Math.abs(s.vy) < 0.02;
      if (settled) Object.assign(s, { x: s.tx, y: s.ty, vx: 0, vy: 0 });
      el.style.transform =
        s.x === 0 && s.y === 0
          ? ""
          : `perspective(800px) translate3d(${s.x}px, ${s.y}px, 0) rotateX(${-tilt(s.y)}deg) rotateY(${tilt(s.x)}deg)`;
      s.raf = settled ? 0 : requestAnimationFrame(frame);
    };

    const unregister = register({
      box: outer,
      margin: isCard ? 0 : 40,
      near: false,
      pull(dx, dy) {
        s.tx = clamp(dx * 0.3);
        s.ty = clamp(dy * 0.3);
        if (!s.raf) {
          s.last = performance.now();
          s.raf = requestAnimationFrame(frame);
        }
      },
    });
    return () => {
      unregister();
      cancelAnimationFrame(s.raf);
      el.style.transform = "";
    };
  }, [enabled, isCard, max]);

  return (
    <div ref={box} className={cn(isCard ? "block h-full" : "inline-block", className)}>
      <div ref={ref} className={isCard ? "h-full" : "inline-block"}>
        {children}
      </div>
    </div>
  );
}
