import { KeyRound, ShieldCheck, ShieldOff } from 'lucide-react'
import { useState } from 'react'
import { toast } from 'sonner'

import { CodePrompt } from '@/app/auth/CodePrompt'
import { PageSkeleton, QueryState } from '@/components/feedback/states'
import { PageHeader } from '@/components/layout/PageHeader'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { formatDate, formatDateTime } from '@/lib/format'

import {
  useNewRecoveryCodes,
  useSwitchOff,
  useTwoStepStatus,
  type TwoStepStatus,
} from './two-step/api'
import { RecoveryCodes } from './two-step/RecoveryCodes'
import { SetUp } from './two-step/SetUp'

function TurnedOn({ status }: { status: TwoStepStatus }) {
  const renew = useNewRecoveryCodes()
  const switchOff = useSwitchOff()
  const [asking, setAsking] = useState<'codes' | 'off' | null>(null)
  const [codes, setCodes] = useState<string[] | null>(null)
  const mustKeep = status.required && status.enforced
  const few = status.recovery_codes_left <= 3

  return (
    <Card>
      <CardHeader>
        <CardTitle className="flex items-center gap-2 text-base">
          <ShieldCheck className="size-5 text-success-text" aria-hidden />
          On{status.enabled_at ? ` since ${formatDate(status.enabled_at)}` : ''}
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-4 text-sm">
        <p>
          You sign in with your password and a code from your authenticator app. Money and team
          changes ask for a code again after 15 minutes
          {status.verified_until
            ? `; this device won’t ask until ${formatDateTime(status.verified_until)}.`
            : '.'}
        </p>
        <p className={few ? 'text-warning-text' : undefined}>
          {status.recovery_codes_left} of 10 recovery codes left.
          {few ? ' Make new ones before you run out.' : ''}
        </p>
        {codes ? <RecoveryCodes codes={codes} /> : null}
        <div className="flex flex-wrap gap-2">
          <Button variant="outline" onClick={() => setAsking('codes')}>
            <KeyRound aria-hidden /> New recovery codes
          </Button>
          <Button variant="outline" disabled={mustKeep} onClick={() => setAsking('off')}>
            <ShieldOff aria-hidden /> Switch it off
          </Button>
        </div>
        {mustKeep ? (
          <p className="text-muted-foreground">Your role must use two-step sign-in.</p>
        ) : null}
      </CardContent>
      <CodePrompt
        open={asking === 'codes'}
        onOpenChange={(open) => setAsking(open ? 'codes' : null)}
        title="Make new recovery codes?"
        description="Your old recovery codes stop working."
        confirmLabel="Make new codes"
        onCode={async (code) => {
          const made = await renew.mutateAsync(code)
          setCodes(made.recovery_codes)
          toast.success('New recovery codes made. Save them now: they are shown once.')
        }}
      />
      <CodePrompt
        open={asking === 'off'}
        onOpenChange={(open) => setAsking(open ? 'off' : null)}
        title="Switch off two-step sign-in?"
        description="Your password alone will sign you in, and your recovery codes stop working."
        confirmLabel="Switch it off"
        destructive
        onCode={async (code) => {
          await switchOff.mutateAsync(code)
          setCodes(null)
          toast.success('Two-step sign-in is off.')
        }}
      />
    </Card>
  )
}

export default function TwoStepPage() {
  const status = useTwoStepStatus()
  return (
    <div className="mx-auto max-w-2xl">
      <PageHeader
        title="Two-step sign-in"
        description="A code from an app on your phone as well as your password, so a stolen password alone can’t open the dashboard."
      />
      <QueryState query={status} skeleton={<PageSkeleton />}>
        {(data) =>
          data.enabled ? (
            <TurnedOn status={data} />
          ) : (
            <Card>
              <CardContent className="space-y-4">
                {data.required ? (
                  <p className="rounded-md bg-info-soft p-3 text-sm text-info-text">
                    {data.enforced
                      ? 'Your role must use two-step sign-in. Set it up to carry on.'
                      : 'Your role will soon need two-step sign-in. Set it up now.'}
                  </p>
                ) : null}
                <SetUp onDone={() => toast.success('Two-step sign-in is on.')} />
              </CardContent>
            </Card>
          )
        }
      </QueryState>
    </div>
  )
}
