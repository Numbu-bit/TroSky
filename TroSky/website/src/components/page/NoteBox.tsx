import type { LucideIcon } from "lucide-react";
import type { ReactNode } from "react";

/** One important point on its own: an icon, a heading and a few sentences in a bordered box. */
export function NoteBox({
  id,
  icon: Icon,
  title,
  children,
}: {
  id: string;
  icon: LucideIcon;
  title: string;
  children: ReactNode;
}) {
  return (
    <section
      id={id}
      aria-labelledby={`${id}-title`}
      className="flex flex-col gap-6 rounded-[28px] border border-(--border) bg-(--surface-raised) p-7 sm:flex-row sm:p-10"
    >
      <Icon className="size-10 shrink-0 text-route dark:text-emerald" strokeWidth={1.5} aria-hidden />
      <div className="min-w-0">
        <h2 id={`${id}-title`} className="type-h3 text-(--heading)">
          {title}
        </h2>
        <div className="mt-3 max-w-[65ch] space-y-3 text-[17px] leading-8 text-(--text)">{children}</div>
      </div>
    </section>
  );
}
