import { formatMoney } from './format'

/** Cedis from which moving money asks for the amount again, typed. */
export const LARGE_AMOUNT = 1000

/** What ConfirmDialog asks to be typed for ``amount``; nothing for a small one. */
export function largeAmountCheck(
  amount: string | number,
): { label: string; expected: number } | undefined {
  const value = Number(amount)
  if (!(value >= LARGE_AMOUNT)) return undefined
  return {
    label: `This is a large amount. Type ${formatMoney(value)} to go on`,
    expected: value,
  }
}
