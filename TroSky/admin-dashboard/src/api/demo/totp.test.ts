import { codeAt, newSecret, stepAt } from './totp'

// RFC 6238, appendix B: the SHA-1 secret "12345678901234567890" in base32.
const RFC_SECRET = 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ'

describe('demo authenticator codes', () => {
  it.each([
    [59, '94287082'],
    [1111111109, '07081804'],
    [1111111111, '14050471'],
    [1234567890, '89005924'],
    [2000000000, '69279037'],
    [20000000000, '65353130'],
  ])('match RFC 6238 at %i seconds', async (seconds, expected) => {
    expect(await codeAt(RFC_SECRET, stepAt(seconds * 1000), 8)).toBe(expected)
  })

  it('give six digits by default', async () => {
    expect(await codeAt(RFC_SECRET, stepAt(59_000))).toBe('287082')
  })

  it('make 32-letter base32 secrets that work', async () => {
    const secret = newSecret()
    expect(secret).toMatch(/^[A-Z2-7]{32}$/)
    expect(await codeAt(secret, stepAt())).toMatch(/^\d{6}$/)
  })
})
