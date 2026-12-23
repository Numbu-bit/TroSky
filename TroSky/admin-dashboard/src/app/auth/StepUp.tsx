import { useEffect, useRef, useState } from 'react'

import { api, onStepUpNeeded, unwrap } from '@/api/client'

import { CodePrompt } from './CodePrompt'

/**
 * Money and team changes need a code from the last 15 minutes when
 * two-step sign-in is on. When one is refused for that, this asks for a code
 * and the client sends the change again (see onStepUpNeeded).
 */
export function StepUp() {
  const [open, setOpen] = useState(false)
  const settle = useRef<((entered: boolean) => void) | null>(null)

  useEffect(() => {
    onStepUpNeeded(
      () =>
        new Promise<boolean>((resolve) => {
          settle.current = resolve
          setOpen(true)
        }),
    )
    return () => {
      onStepUpNeeded(() => Promise.resolve(false))
      settle.current?.(false)
    }
  }, [])

  return (
    <CodePrompt
      open={open}
      onOpenChange={(next) => {
        setOpen(next)
        // Closed without a code: the change is answered with its refusal.
        if (!next) {
          settle.current?.(false)
          settle.current = null
        }
      }}
      title="Enter a code to carry on"
      description="Money and team changes ask for a code from your authenticator app every 15 minutes."
      confirmLabel="Carry on"
      onCode={async (code) => {
        await unwrap(api.POST('/api/v1/auth/mfa/step-up', { body: { code } }))
        settle.current?.(true)
        settle.current = null
      }}
    />
  )
}
