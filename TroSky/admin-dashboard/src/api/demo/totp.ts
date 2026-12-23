/**
 * Authenticator codes (RFC 6238: HMAC-SHA1, 6 digits, 30 seconds), for the
 * demo API only, so a real authenticator app works against demo mode too.
 * The real checks are the backend's (app/core/totp.py).
 */

const ALPHABET = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567'
export const PERIOD_SECONDS = 30

/** A new secret: 20 random bytes in base32, without padding. */
export function newSecret(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(20))
  let bits = ''
  for (const byte of bytes) bits += byte.toString(2).padStart(8, '0')
  let secret = ''
  for (let at = 0; at + 5 <= bits.length; at += 5)
    secret += ALPHABET[parseInt(bits.slice(at, at + 5), 2)]
  return secret
}

function decode(secret: string): Uint8Array<ArrayBuffer> {
  let bits = ''
  for (const letter of secret.replace(/[\s=]/g, '').toUpperCase()) {
    const value = ALPHABET.indexOf(letter)
    if (value < 0) throw new Error('Not a base32 secret.')
    bits += value.toString(2).padStart(5, '0')
  }
  const bytes = new Uint8Array(new ArrayBuffer(Math.floor(bits.length / 8)))
  for (let index = 0; index < bytes.length; index += 1) {
    bytes[index] = parseInt(bits.slice(index * 8, index * 8 + 8), 2)
  }
  return bytes
}

/** The 30-second step ``at`` (milliseconds) falls in. */
export function stepAt(at = Date.now()): number {
  return Math.floor(at / 1000 / PERIOD_SECONDS)
}

/** The code for ``step``, with ``digits`` digits. */
export async function codeAt(secret: string, step: number, digits = 6): Promise<string> {
  const key = await crypto.subtle.importKey(
    'raw',
    decode(secret),
    { name: 'HMAC', hash: 'SHA-1' },
    false,
    ['sign'],
  )
  const counter = new DataView(new ArrayBuffer(8))
  counter.setUint32(0, Math.floor(step / 2 ** 32))
  counter.setUint32(4, step >>> 0)
  const mac = new Uint8Array(await crypto.subtle.sign('HMAC', key, counter.buffer))
  const offset = (mac[mac.length - 1] ?? 0) & 0x0f
  const value =
    (((mac[offset] ?? 0) & 0x7f) << 24) |
    ((mac[offset + 1] ?? 0) << 16) |
    ((mac[offset + 2] ?? 0) << 8) |
    (mac[offset + 3] ?? 0)
  return String(value % 10 ** digits).padStart(digits, '0')
}
