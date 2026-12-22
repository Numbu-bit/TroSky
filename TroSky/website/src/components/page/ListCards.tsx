import { CheckList, type Mark } from "@/components/page/FeatureGrid";

export type ListCard = { id: string; title: string; items: readonly string[]; mark?: Mark };

/** Two short lists side by side, each in its own card. */
export function ListCards({ cards, level = 3 }: { cards: [ListCard, ListCard]; level?: 2 | 3 }) {
  const Heading = level === 2 ? "h2" : "h3";
  return (
    <div className="grid gap-6 md:grid-cols-2">
      {cards.map((c) => (
        <section
          key={c.id}
          aria-labelledby={c.id}
          className="rounded-[28px] border border-(--border) bg-(--surface-raised) p-7 sm:p-8"
        >
          <Heading id={c.id} className="type-h3 text-(--heading)">
            {c.title}
          </Heading>
          <CheckList items={c.items} mark={c.mark} className="mt-6" />
        </section>
      ))}
    </div>
  );
}
