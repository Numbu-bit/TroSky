import type { ReactNode } from "react";
import { cn } from "@/lib/cn";

/** The side buttons, top to bottom: action and volume on the left, power on the right. */
const buttons = [
  "left-0 top-[33cqw] h-[7cqw] rounded-l-[0.5cqw]",
  "left-0 top-[47cqw] h-[13cqw] rounded-l-[0.5cqw]",
  "left-0 top-[63cqw] h-[13cqw] rounded-l-[0.5cqw]",
  "right-0 top-[52cqw] h-[21cqw] rounded-r-[0.5cqw]",
];

/**
 * An iPhone around a screen of the TroSky app: metal edge, black bezel, side
 * buttons and the Dynamic Island. Give it a width; everything else is measured
 * from that width (cqw), so it keeps its proportions at any size. The screens
 * in src/assets/app are 720 x 1560, an iPhone's 19.5:9, with the iOS status bar
 * in the picture itself.
 */
export function IPhone({ children, className }: { children: ReactNode; className?: string }) {
  return (
    <div className={cn("@container", className)}>
      <div className="relative px-[0.8cqw]">
        {buttons.map((b) => (
          <span key={b} aria-hidden className={cn("absolute w-[1.6cqw] bg-[#55585f] dark:bg-[#6d7078]", b)} />
        ))}
        <div className="relative rounded-[15.8cqw] bg-[#7d8087] p-[0.9cqw] shadow-(--shadow-card) dark:bg-[#8f9299]">
          <div className="rounded-[14.9cqw] bg-black p-[2.2cqw]">
            <div className="relative isolate overflow-hidden rounded-[12.7cqw]">
              {children}
              <span
                aria-hidden
                className="absolute top-[2.7cqw] left-1/2 z-10 h-[8.4cqw] w-[28.5cqw] -translate-x-1/2 rounded-full bg-black"
              />
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
