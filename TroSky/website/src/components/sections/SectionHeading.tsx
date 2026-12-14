import { Reveal } from "@/components/motion/Reveal";
import { cn } from "@/lib/cn";

export function SectionHeading({
  id,
  title,
  intro,
  className,
  invert = false,
}: {
  id: string;
  title: string;
  intro?: string;
  className?: string;
  invert?: boolean;
}) {
  return (
    <Reveal className={cn("max-w-2xl", className)}>
      <h2 id={id} className={cn("type-h2", invert ? "text-white" : "text-(--heading)")}>
        {title}
      </h2>
      {intro && <p className={cn("type-lead mt-4", invert ? "text-white/75" : "text-(--muted)")}>{intro}</p>}
    </Reveal>
  );
}
