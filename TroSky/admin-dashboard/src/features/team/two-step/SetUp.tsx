import { Copy, ShieldCheck } from 'lucide-react'
import { useId, useState, type FormEvent } from 'react'

import { errorMessage } from '@/api/errors'
import { Spinner } from '@/components/feedback/states'
import { Button } from '@/components/ui/button'
import { Checkbox } from '@/components/ui/checkbox'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'

import { useConfirmSetup, useRefreshTwoStep, useStartSetup } from './api'
import { copyText } from './copy'
import { QrCode } from './QrCode'
import { RecoveryCodes } from './RecoveryCodes'

/** "ABCD EFGH IJKL …": easier to type into an app by hand. */
const grouped = (secret: string) => secret.match(/.{1,4}/g)?.join(' ') ?? secret

/**
 * Setting up two-step sign-in: scan the QR code (or type the key), enter
 * the first code, then save the recovery codes.
 */
export function SetUp({ onDone }: { onDone: () => void }) {
  const id = useId()
  const start = useStartSetup()
  const confirm = useConfirmSetup()
  const refresh = useRefreshTwoStep()
  const [code, setCode] = useState('')
  const [failure, setFailure] = useState<string | null>(null)
  const [saved, setSaved] = useState(false)

  async function turnOn(event: FormEvent) {
    event.preventDefault()
    if (!/^\d{6}$/.test(code.replace(/\s/g, ''))) {
      setFailure('Enter the 6 digits the app shows.')
      return
    }
    setFailure(null)
    try {
      await confirm.mutateAsync(code.replace(/\s/g, ''))
    } catch (error) {
      setCode('')
      setFailure(errorMessage(error))
    }
  }

  if (confirm.data) {
    return (
      <div className="space-y-4">
        <h2 className="text-lg font-semibold">Two-step sign-in is on. Save your recovery codes</h2>
        <RecoveryCodes codes={confirm.data.recovery_codes} />
        <div className="flex items-center gap-2">
          <Checkbox
            id={`${id}-saved`}
            checked={saved}
            onCheckedChange={(value) => setSaved(value === true)}
          />
          <Label htmlFor={`${id}-saved`} className="font-normal">
            I’ve saved them somewhere safe
          </Label>
        </div>
        <Button
          disabled={!saved}
          onClick={() => {
            void refresh()
            onDone()
          }}
        >
          Done
        </Button>
      </div>
    )
  }

  if (!start.data) {
    return (
      <div className="space-y-4">
        <p className="text-sm text-muted-foreground">
          You need an authenticator app on your phone, such as Google Authenticator or Microsoft
          Authenticator. It takes about a minute.
        </p>
        {start.error ? (
          <p role="alert" className="rounded-md bg-danger-soft p-3 text-sm text-danger-text">
            {errorMessage(start.error)}
          </p>
        ) : null}
        <Button onClick={() => start.mutate()} disabled={start.isPending}>
          {start.isPending ? <Spinner label="Starting" /> : <ShieldCheck aria-hidden />}
          Set it up
        </Button>
      </div>
    )
  }

  const { secret, otpauth_uri: link } = start.data
  return (
    <div className="grid gap-6 sm:grid-cols-[auto_minmax(0,1fr)]">
      <QrCode text={link} label="QR code to add TroSky to your authenticator app" />
      <div className="min-w-0 space-y-4">
        <ol className="list-decimal space-y-1 pl-5 text-sm">
          <li>Open the authenticator app on your phone and add an account.</li>
          <li>Scan this QR code with it.</li>
          <li>Enter the 6 digits it shows for TroSky.</li>
        </ol>
        <details className="text-sm">
          <summary className="cursor-pointer text-muted-foreground">Can’t scan it?</summary>
          <div className="mt-2 space-y-2">
            <p>Choose to enter a setup key in the app, and type this one (time-based):</p>
            <div className="flex flex-wrap items-center gap-2">
              <code className="rounded bg-muted px-2 py-1 font-mono break-all">
                {grouped(secret)}
              </code>
              <Button
                type="button"
                variant="outline"
                size="sm"
                onClick={() => void copyText(secret, 'Setup key copied.')}
              >
                <Copy aria-hidden /> Copy
              </Button>
            </div>
          </div>
        </details>
        <form className="space-y-3" onSubmit={turnOn} noValidate>
          {failure ? (
            <p role="alert" className="rounded-md bg-danger-soft p-3 text-sm text-danger-text">
              {failure}
            </p>
          ) : null}
          <div className="max-w-48 space-y-1.5">
            <Label htmlFor={`${id}-code`}>Code from the app</Label>
            <Input
              id={`${id}-code`}
              value={code}
              onChange={(event) => setCode(event.target.value)}
              autoComplete="one-time-code"
              inputMode="numeric"
              maxLength={7}
            />
          </div>
          <Button type="submit" disabled={confirm.isPending}>
            {confirm.isPending ? <Spinner label="Checking the code" /> : null}
            Turn it on
          </Button>
        </form>
      </div>
    </div>
  )
}
