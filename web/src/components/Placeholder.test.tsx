import { render, screen } from '@testing-library/react'
import { describe, expect, it } from 'vitest'
import { Placeholder } from './Placeholder'

describe('Placeholder', () => {
  it('is announced as a placeholder image and carries the marker', () => {
    render(<Placeholder label="Hero photo" />)

    const image = screen.getByRole('img', { name: 'Placeholder: Hero photo' })
    expect(image).toHaveAttribute('data-placeholder')
  })
})
