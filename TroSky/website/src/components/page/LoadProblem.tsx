import { CloudOff } from "lucide-react";
import type { ReactNode } from "react";
import { cn } from "@/lib/cn";

/**
 * Shown in place of information the TroSky API could not give just now (it
 * is down, or too slow to answer). Plain words only: never an error code,
 * a status or anything else technical.
 */
export function LoadProblem({
  title,
  children,
  className,
}: {
  title: string;
  children: ReactNode;
  className?: string;
}) {
  return (
    <div className={cn("flex items-start gap-4 rounded-3xl border border-(--border) bg-(--surface) p-6", className)}>
      <CloudOff className="mt-0.5 size-6 shrink-0 text-(--muted)" aria-hidden />
      <div className="min-w-0">
        <p className="text-lg font-semibold text-(--heading)">{title}</p>
        <p className="mt-1 text-[16px] leading-7 text-(--text)">{children}</p>
      </div>
    </div>
  );
}
