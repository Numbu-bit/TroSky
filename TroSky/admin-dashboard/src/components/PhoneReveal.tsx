import { useState } from 'react'

import { formatPhone, maskPhone } from '@/lib/format'

/** A phone number, masked until the admin asks for all of it; then it can be called. */
export function PhoneReveal({ phone }: { phone: string }) {
  const [shown, setShown] = useState(false)
  return shown ? (
    <a className="figure link-inline" href={`tel:${phone}`}>
      {formatPhone(phone)}
    </a>
  ) : (
    <button
      type="button"
      className="figure link-inline"
      onClick={() => setShown(true)}
      aria-label="Show the full number"
    >
      {maskPhone(phone)}
    </button>
  )
}
