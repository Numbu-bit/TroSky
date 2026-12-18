"use client";

import { Moon, Sun } from "lucide-react";
import { useTheme } from "next-themes";
import { useEffect, useState } from "react";

export function ThemeToggle() {
  const { resolvedTheme, setTheme } = useTheme();
  const [mounted, setMounted] = useState(false);
  // eslint-disable-next-line react-hooks/set-state-in-effect -- theme is only known after hydration
  useEffect(() => setMounted(true), []);
  const dark = mounted && resolvedTheme === "dark";

  /* Switch theme with transitions off, so every colour changes at once instead
     of some fading. React applies the new class before the next frame (a click
     is a discrete event); that frame restyles with transitions still off, then
     turns them back on. */
  function toggle() {
    const style = document.createElement("style");
    style.textContent = "*,*::before,*::after{transition:none!important}";
    document.head.appendChild(style);
    setTheme(dark ? "light" : "dark");
    requestAnimationFrame(() => {
      void getComputedStyle(document.documentElement).color;
      style.remove();
    });
  }

  return (
    <button
      type="button"
      onClick={toggle}
      className="grid size-10 place-items-center rounded-full text-(--heading) transition-colors duration-150 hover:bg-emerald/10 hover:text-route dark:hover:text-emerald"
      aria-label={dark ? "Switch to light mode" : "Switch to dark mode"}
    >
      {mounted ? dark ? <Sun className="size-4.75" /> : <Moon className="size-4.75" /> : <span className="size-4.75" />}
    </button>
  );
}
