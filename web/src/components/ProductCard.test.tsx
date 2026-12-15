import { render, screen } from '@testing-library/react'
import { describe, expect, it } from 'vitest'
import { ProductCard } from './ProductCard'

describe('ProductCard', () => {
  it('shows the name and the formatted price', () => {
    render(<ProductCard product={{ id: 'test', name: 'Test urn', priceCents: 4500 }} />)

    expect(screen.getByRole('heading', { name: 'Test urn' })).toBeInTheDocument()
    expect(screen.getByText('$45.00')).toBeInTheDocument()
  })
})
