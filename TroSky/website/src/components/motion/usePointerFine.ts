"use client";

import { useEffect, useState } from "react";

/** True on devices with a precise hovering pointer (mouse, trackpad) and no
 *  reduced-motion preference. Pointer effects are off on touch screens. */
export function usePointerFine(): boolean {
  const [fine, setFine] = useState(false);
  useEffect(() => {
    const q = window.matchMedia("(hover: hover) and (pointer: fine) and (prefers-reduced-motion: no-preference)");
    const update = () => setFine(q.matches);
    update();
    q.addEventListener("change", update);
    return () => q.removeEventListener("change", update);
  }, []);
  return fine;
}
