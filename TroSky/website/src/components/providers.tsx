"use client";

import { ThemeProvider } from "next-themes";
import type { ReactNode } from "react";

/* No `disableTransitionOnChange`: next-themes would also run it on every page
   load, adding and removing a global style and so restyling the whole page
   twice during hydration. ThemeToggle turns transitions off itself, only when
   the visitor switches theme. */
export function Providers({ children }: { children: ReactNode }) {
  return (
    <ThemeProvider attribute="class" defaultTheme="system" enableSystem>
      {children}
    </ThemeProvider>
  );
}
