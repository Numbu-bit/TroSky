import Link from "next/link";
import type { ComponentProps, ReactNode } from "react";
import { cn } from "@/lib/cn";

type Variant = "primary" | "secondary" | "ghost" | "inverse";
type Size = "md" | "lg";

const base =
  "group inline-flex items-center justify-center gap-2 rounded-full font-semibold whitespace-nowrap " +
  "transition-[background-color,color,border-color,box-shadow,transform] duration-150 ease-out-soft " +
  "active:scale-[0.97] disabled:pointer-events-none disabled:opacity-60";

const variants: Record<Variant, string> = {
  primary:
    "bg-route text-white shadow-[0_1px_0_rgb(255_255_255/0.15)_inset] hover:bg-route-dark hover:-translate-y-px hover:shadow-[0_8px_20px_rgb(0_135_90/0.28)]",
  secondary:
    "border border-(--border) text-(--heading) hover:border-emerald hover:text-route dark:hover:text-emerald hover:bg-emerald/8",
  ghost: "text-(--heading) hover:bg-emerald/10 hover:text-route dark:hover:text-emerald",
  inverse: "bg-white text-navy hover:bg-mist hover:-translate-y-px",
};

const sizes: Record<Size, string> = {
  md: "h-12 px-5 text-[15px]",
  lg: "h-12 px-6 text-base",
};

type Common = { variant?: Variant; size?: Size; className?: string; children: ReactNode };

/** A button's look for a plain <a> (tel:, mailto:), which <ButtonLink> does not cover. */
export function buttonClass(variant: Variant = "primary", size: Size = "md", className?: string): string {
  return cn(base, variants[variant], sizes[size], className);
}

export function ButtonLink({
  variant = "primary",
  size = "md",
  className,
  children,
  ...rest
}: Common & ComponentProps<typeof Link>) {
  return (
    <Link className={cn(base, variants[variant], sizes[size], className)} {...rest}>
      {children}
    </Link>
  );
}

export function Button({
  variant = "primary",
  size = "md",
  className,
  children,
  ...rest
}: Common & ComponentProps<"button">) {
  return (
    <button className={cn(base, variants[variant], sizes[size], className)} {...rest}>
      {children}
    </button>
  );
}
