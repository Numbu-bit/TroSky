import { useId, useState, type FormEvent, type ReactNode } from 'react'

import { errorMessage } from '@/api/errors'
import { Spinner } from '@/components/feedback/states'
import { Button } from '@/components/ui/button'
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from '@/components/ui/dialog'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'

/**
 * Asks for a code from the authenticator app (or a recovery code) before
 * something that needs one. ``onCode`` resolves to close, or throws to stay
 * open and show why.
 */
export function CodePrompt({
  open,
  onOpenChange,
  title,
  description,
  confirmLabel,
  destructive,
  onCode,
}: {
  open: boolean
  onOpenChange: (open: boolean) => void
  title: string
  description: ReactNode
  confirmLabel: string
  destructive?: boolean
  onCode: (code: string) => Promise<void>
}) {
  const id = useId()
  const [code, setCode] = useState('')
  const [failure, setFailure] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)

  function close(next: boolean) {
    if (busy) return
    if (!next) {
      setCode('')
      setFailure(null)
    }
    onOpenChange(next)
  }

  async function submit(event: FormEvent) {
    event.preventDefault()
    if (!code.trim()) {
      setFailure('Enter the 6-digit code from your authenticator app.')
      return
    }
    setBusy(true)
    setFailure(null)
    try {
      await onCode(code.trim())
      setBusy(false)
      setCode('')
      onOpenChange(false)
    } catch (error) {
      setBusy(false)
      setCode('')
      setFailure(errorMessage(error, 'That didn’t work. Try again.'))
    }
  }

  return (
    <Dialog open={open} onOpenChange={close}>
      <DialogContent>
        <form className="space-y-4" onSubmit={submit} noValidate>
          <DialogHeader>
            <DialogTitle>{title}</DialogTitle>
            <DialogDescription>{description}</DialogDescription>
          </DialogHeader>
          {failure ? (
            <p role="alert" className="rounded-md bg-danger-soft p-2 text-sm text-danger-text">
              {failure}
            </p>
          ) : null}
          <div className="space-y-1.5">
            <Label htmlFor={id}>Code from your authenticator app</Label>
            <Input
              id={id}
              value={code}
              onChange={(event) => setCode(event.target.value)}
              autoComplete="one-time-code"
              inputMode="numeric"
              spellCheck={false}
              maxLength={20}
              aria-describedby={`${id}-hint`}
            />
            <p id={`${id}-hint`} className="text-xs text-muted-foreground">
              No phone? A recovery code works here too.
            </p>
          </div>
          <DialogFooter>
            <Button type="button" variant="outline" disabled={busy} onClick={() => close(false)}>
              Cancel
            </Button>
            <Button type="submit" variant={destructive ? 'destructive' : 'default'} disabled={busy}>
              {busy ? <Spinner label="Checking the code" /> : null}
              {confirmLabel}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  )
}
