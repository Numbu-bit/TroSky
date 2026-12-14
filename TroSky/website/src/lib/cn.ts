import { clsx, type ClassValue } from "clsx";
import { twMerge } from "tailwind-merge";

/** Join class names; later Tailwind classes override earlier conflicting ones
 *  (so `hidden` passed in can override a component's default `inline-flex`). */
export function cn(...inputs: ClassValue[]): string {
  return twMerge(clsx(inputs));
}
