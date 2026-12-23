import { ShieldCheck } from 'lucide-react'
import { useEffect, useRef, useState, type FormEvent } from 'react'

import { errorMessage, isApiError } from '@/api/errors'
import { Spinner } from '@/components/feedback/states'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'

import { useAuth } from './auth-context'

const START_AGAIN = 'Enter your password again to get a new sign-in.'

/**
 * The second step of signing in, for an account with two-step sign-in on: a
 * code from the authenticator app, or one of the recovery codes. The sign-in
 * lasts 5 minutes and 5 tries; after that the password is asked for again.
 */
export function CodeStep({
  mfaToken,
  onRestart,
}: {
  mfaToken: string
  /** Back to the password, with why (null: the admin chose to). */
  onRestart: (why: string | null) => void
}) {
  const { finishSignIn } = useAuth()
  const [recovery, setRecovery] = useState(false)
  const [code, setCode] = useState('')
  const [failure, setFailure] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  const input = useRef<HTMLInputElement>(null)

  useEffect(() => {
    input.current?.focus()
  }, [recovery])

  async function onSubmit(event: FormEvent) {
    event.preventDefault()
    const typed = code.trim()
    if (!typed) {
      setFailure(recovery ? 'Enter one of your recovery codes.' : 'Enter the 6-digit code.')
      return
    }
    setBusy(true)
    setFailure(null)
    try {
      await finishSignIn(mfaToken, typed)
    } catch (error) {
      setBusy(false)
      setCode('')
      if (isApiError(error) && error.code === 'MFA_CHALLENGE_EXPIRED') {
        onRestart(`That sign-in has expired. ${START_AGAIN}`)
        return
      }
      const left = isApiError(error) ? error.details.attempts_left : undefined
      if (typeof left === 'number' && left <= 0) {
        onRestart(`That code isn’t right, and it was the last try. ${START_AGAIN}`)
        return
      }
      setFailure(
        typeof left === 'number'
          ? `That code isn’t right. ${left} ${left === 1 ? 'try' : 'tries'} left.`
          : errorMessage(error, 'Sign-in failed.'),
      )
      input.current?.focus()
    }
  }

  return (
    <form className="space-y-4" onSubmit={onSubmit} noValidate>
      {failure ? (
        <p role="alert" className="rounded-md bg-danger-soft p-3 text-sm text-danger-text">
          {failure}
        </p>
      ) : null}
      <div className="space-y-1.5">
        <Label htmlFor="sign-in-code">
          {recovery ? 'Recovery code' : 'Code from your authenticator app'}
        </Label>
        <Input
          ref={input}
          id="sign-in-code"
          value={code}
          onChange={(event) => setCode(event.target.value)}
          autoComplete="one-time-code"
          inputMode={recovery ? 'text' : 'numeric'}
          autoCapitalize={recovery ? 'characters' : 'off'}
          spellCheck={false}
          maxLength={20}
          aria-describedby="sign-in-code-hint"
        />
        <p id="sign-in-code-hint" className="text-xs text-muted-foreground">
          {recovery
            ? 'One of the codes you saved when you set it up. Each works once.'
            : 'The 6 digits your authenticator app shows for TroSky.'}
        </p>
      </div>
      <Button type="submit" className="w-full" disabled={busy}>
        {busy ? <Spinner label="Checking the code" /> : <ShieldCheck aria-hidden />}
        Continue
      </Button>
      <div className="flex flex-wrap justify-between gap-2">
        <Button
          type="button"
          variant="link"
          className="h-auto p-0"
          onClick={() => {
            setRecovery((shown) => !shown)
            setCode('')
            setFailure(null)
          }}
        >
          {recovery ? 'Use the authenticator app' : 'Use a recovery code'}
        </Button>
        <Button type="button" variant="link" className="h-auto p-0" onClick={() => onRestart(null)}>
          Start again
        </Button>
      </div>
    </form>
  )
}
