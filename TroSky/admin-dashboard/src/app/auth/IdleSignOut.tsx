import { useEffect, useRef, useState } from 'react'

import {
  AlertDialog,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
} from '@/components/ui/alert-dialog'
import { Button } from '@/components/ui/button'
import { useActiveSos } from '@/features/safety/api'

import { useAuth, useSession } from './auth-context'
import { IDLE_WARNING_MS, idleTimeLeft, markActive } from './idle'

const ACTIVITY = ['pointerdown', 'pointermove', 'keydown', 'wheel', 'touchstart'] as const
/** Moving the mouse fires all the time: the time is written this often at most. */
const WRITE_EVERY_MS = 5_000

function clock(seconds: number): string {
  return `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, '0')}`
}

/**
 * Signs out a dashboard nobody is using, after asking. An SOS nobody has
 * picked up holds it off: its alarm must go on sounding.
 */
export function IdleSignOut() {
  const { can } = useSession()
  const { logout } = useAuth()
  const { data: sos } = useActiveSos(can('sos:review'))
  const sosWaiting = (sos?.items.length ?? 0) > 0
  const [secondsLeft, setSecondsLeft] = useState<number | null>(null)
  const warning = useRef(false)

  useEffect(() => {
    // Signed in just now, or a tab reloaded within the limit.
    markActive()
    let written = Date.now()
    const touched = () => {
      // Once asked, only an answer (or another tab in use) counts.
      if (warning.current || Date.now() - written < WRITE_EVERY_MS) return
      // The first touch after a long sleep must not undo the sign-out.
      const left = idleTimeLeft()
      if (left !== null && left <= 0) return
      written = Date.now()
      markActive(written)
    }
    for (const event of ACTIVITY) window.addEventListener(event, touched, { passive: true })
    return () => {
      for (const event of ACTIVITY) window.removeEventListener(event, touched)
    }
  }, [])

  useEffect(() => {
    let ending = false
    const check = () => {
      if (ending) return
      let left = idleTimeLeft()
      if (sosWaiting && left !== null && left > 0) {
        markActive()
        left = idleTimeLeft()
      }
      if (left !== null && left <= 0) {
        ending = true
        void logout('idle')
        return
      }
      warning.current = left !== null && left <= IDLE_WARNING_MS
      setSecondsLeft(warning.current ? Math.ceil(left! / 1000) : null)
    }
    check()
    const timer = setInterval(check, 1000)
    // Browsers slow the timers of a hidden tab, and stop them in sleep.
    document.addEventListener('visibilitychange', check)
    return () => {
      clearInterval(timer)
      document.removeEventListener('visibilitychange', check)
    }
  }, [logout, sosWaiting])

  const stay = () => {
    warning.current = false
    markActive()
    setSecondsLeft(null)
  }

  return (
    <AlertDialog open={secondsLeft !== null} onOpenChange={(open) => !open && stay()}>
      <AlertDialogContent>
        <AlertDialogHeader>
          <AlertDialogTitle>Are you still there?</AlertDialogTitle>
          <AlertDialogDescription>
            Nobody has used the dashboard for a while. To keep people’s details safe, you’ll be
            signed out in less than 2 minutes.
          </AlertDialogDescription>
        </AlertDialogHeader>
        {/* Not read out: a screen reader would announce every second. */}
        <p className="figure text-2xl font-semibold" aria-hidden>
          {clock(secondsLeft ?? 0)}
        </p>
        <AlertDialogFooter>
          <Button variant="outline" onClick={() => void logout()}>
            Sign out now
          </Button>
          <Button onClick={stay}>Stay signed in</Button>
        </AlertDialogFooter>
      </AlertDialogContent>
    </AlertDialog>
  )
}
