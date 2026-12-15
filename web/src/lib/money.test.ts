import { describe, expect, it } from 'vitest'
import { formatPrice } from './money'

describe('formatPrice', () => {
  it('formats whole cents as US dollars', () => {
    expect(formatPrice(12000)).toBe('$120.00')
  })

  it('keeps the cents', () => {
    expect(formatPrice(1999)).toBe('$19.99')
  })

  it('adds a thousands separator', () => {
    expect(formatPrice(123456)).toBe('$1,234.56')
  })

  it('handles zero', () => {
    expect(formatPrice(0)).toBe('$0.00')
  })
})
