import { Checkbox } from '@/components/ui/checkbox'
import { Label } from '@/components/ui/label'

/** The checks to tick before approving. */
export function Checklist({
  items,
  checked,
  onChange,
}: {
  items: { id: string; label: string }[]
  checked: Set<string>
  onChange: (next: Set<string>) => void
}) {
  return (
    <fieldset className="space-y-2">
      <legend className="mb-1 text-sm font-semibold">
        Checks ({checked.size} of {items.length})
      </legend>
      {items.map((item) => (
        <div key={item.id} className="flex items-start gap-2">
          <Checkbox
            id={`check-${item.id}`}
            checked={checked.has(item.id)}
            onCheckedChange={(value) => {
              const next = new Set(checked)
              if (value === true) next.add(item.id)
              else next.delete(item.id)
              onChange(next)
            }}
          />
          <Label htmlFor={`check-${item.id}`} className="text-sm leading-snug font-normal">
            {item.label}
          </Label>
        </div>
      ))}
    </fieldset>
  )
}
