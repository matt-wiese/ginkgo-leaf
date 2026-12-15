// Money is whole cents everywhere (12000 means $120.00). Floating-point dollars
// can't represent most cent values exactly, so sums drift: 0.1 + 0.2 !== 0.3.
const usd = new Intl.NumberFormat('en-US', { style: 'currency', currency: 'USD' })

export function formatPrice(cents: number): string {
  return usd.format(cents / 100)
}
