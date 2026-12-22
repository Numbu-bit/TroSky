import Image from "next/image";
import { cn } from "@/lib/cn";

/**
 * The official TroSky logo: the app's artwork (trosky_ui
 * assets/logo/trosky_logo_bright.png, named the official logo in the
 * frontend's docs/design-decisions.md), cut out of its white background and
 * without its tagline. The dark version turns the navy "Sky" white so it
 * reads on the dark theme's navy. Both are 358 x 149 px, about three pixels
 * per CSS pixel at the sizes used here. Replace them with the designer's
 * vector files when those exist (docs/content-needed.md).
 */
const width = 358;
const height = 149;

export function Logo({
  className,
  compact = false,
  onDark = false,
}: {
  className?: string;
  compact?: boolean;
  /** On a background that is dark in both themes (the footer). */
  onDark?: boolean;
}) {
  const size = compact ? "h-10 w-auto" : "h-12 w-auto";
  return (
    <span className={cn("inline-flex", className)}>
      {!onDark && (
        <Image
          src="/brand/trosky-logo-light.webp"
          alt="TroSky"
          width={width}
          height={height}
          unoptimized
          preload
          className={cn(size, "dark:hidden")}
        />
      )}
      <Image
        src="/brand/trosky-logo-dark.webp"
        alt="TroSky"
        width={width}
        height={height}
        unoptimized
        preload={!onDark}
        className={cn(size, !onDark && "hidden dark:block")}
      />
    </span>
  );
}
