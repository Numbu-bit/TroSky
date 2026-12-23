import { Copy, Download } from 'lucide-react'

import { Button } from '@/components/ui/button'

import { copyText } from './copy'

function download(codes: string[]): void {
  const text = [
    'TroSky admin: two-step sign-in recovery codes',
    `Saved ${new Date().toLocaleString()}`,
    'Each code works once, in place of a code from your authenticator app.',
    '',
    ...codes,
    '',
  ].join('\n')
  const link = document.createElement('a')
  link.href = URL.createObjectURL(new Blob([text], { type: 'text/plain' }))
  link.download = 'trosky-recovery-codes.txt'
  document.body.append(link)
  link.click()
  link.remove()
  setTimeout(() => URL.revokeObjectURL(link.href), 1000)
}

/** Recovery codes, shown once: to copy, download or write down. */
export function RecoveryCodes({ codes }: { codes: string[] }) {
  return (
    <div className="space-y-3">
      <p className="text-sm text-muted-foreground">
        If you lose your phone, each of these signs you in once in place of a code. Keep them
        somewhere safe, away from your phone. This is the only time they are shown.
      </p>
      <ul
        aria-label="Recovery codes"
        className="grid grid-cols-2 gap-x-6 gap-y-1 rounded-md border bg-muted/40 p-3 font-mono text-sm tabular-nums"
      >
        {codes.map((code) => (
          <li key={code}>{code}</li>
        ))}
      </ul>
      <div className="flex flex-wrap gap-2">
        <Button
          type="button"
          variant="outline"
          size="sm"
          onClick={() => void copyText(codes.join('\n'), 'Recovery codes copied.')}
        >
          <Copy aria-hidden /> Copy
        </Button>
        <Button type="button" variant="outline" size="sm" onClick={() => download(codes)}>
          <Download aria-hidden /> Download
        </Button>
      </div>
    </div>
  )
}
