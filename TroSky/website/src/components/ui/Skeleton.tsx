import type { ReactNode } from "react";
import { cn } from "@/lib/cn";

/**
 * A grey block in place of something that is still loading. Give it a size
 * with `className`, or sample text as `children`: it then takes up exactly the
 * room that text would, wrapping the same way at every width, and shows one
 * bar per line instead of the words.
 *
 * Put it inside something with aria-hidden: the blocks, sample text included,
 * are for the eye only. <PageLoading /> tells screen readers "Loading".
 */
export function Skeleton({ className, children }: { className?: string; children?: ReactNode }) {
  return (
    <span className={cn("skeleton block bg-(--border)", children ? "skeleton-lines w-fit" : "rounded-lg", className)}>
      {children}
    </span>
  );
}
