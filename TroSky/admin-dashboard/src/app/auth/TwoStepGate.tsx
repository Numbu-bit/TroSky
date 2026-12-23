import { LogOut } from 'lucide-react'
import { useEffect, type ReactNode } from 'react'

import { FullPageSpinner } from '@/components/feedback/states'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { useTwoStepStatus } from '@/features/team/two-step/api'
import { SetUp } from '@/features/team/two-step/SetUp'

import { useAuth } from './auth-context'

/** While the server makes two-step sign-in compulsory (MFA_ENFORCED), an
 * admin without it gets nothing else: the backend refuses them everywhere
 * but here (403 ``MFA_SETUP_REQUIRED``). */
function SetUpFirst() {
  const { logout } = useAuth()
  useEffect(() => {
    document.title = 'Set up two-step sign-in · TroSky Admin'
  }, [])
  return (
    <div className="flex min-h-svh items-center justify-center bg-navy p-4">
      <div className="w-full max-w-2xl space-y-4">
        <div className="flex items-center justify-center gap-2 text-white">
          <img src="/favicon.svg" alt="" className="size-10" />
          <p className="text-xl font-bold">TroSky</p>
        </div>
        <Card>
          <CardHeader>
            <CardTitle>
              <h1 className="text-lg">Set up two-step sign-in</h1>
            </CardTitle>
            <CardDescription>
              Your role must sign in with a code from your phone as well as your password. The
              dashboard opens once it’s set up.
            </CardDescription>
          </CardHeader>
          <CardContent className="space-y-4">
            <SetUp onDone={() => undefined} />
            <Button variant="ghost" size="sm" onClick={() => void logout()}>
              <LogOut aria-hidden /> Sign out
            </Button>
          </CardContent>
        </Card>
      </div>
    </div>
  )
}

/** The dashboard, unless two-step sign-in must be set up first. If the
 * status can't be read, the dashboard opens: the backend still decides. */
export function TwoStepGate({ children }: { children: ReactNode }) {
  const status = useTwoStepStatus()
  if (status.isPending) return <FullPageSpinner label="Checking your session" />
  const data = status.data
  if (data && data.required && data.enforced && !data.enabled) return <SetUpFirst />
  return <>{children}</>
}
