import { act, render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'
import { ThemeToggle } from './ThemeToggle'

type Listener = (event: MediaQueryListEvent) => void

// jsdom has no matchMedia, so each test installs a fake "system setting" it can flip.
function mockSystemTheme(initial: 'light' | 'dark') {
  let dark = initial === 'dark'
  const listeners = new Set<Listener>()
  const query = {
    get matches() {
      return dark
    },
    addEventListener: (_type: string, listener: Listener) => listeners.add(listener),
    removeEventListener: (_type: string, listener: Listener) => listeners.delete(listener),
  }
  vi.stubGlobal('matchMedia', vi.fn(() => query))

  return {
    change(next: 'light' | 'dark') {
      dark = next === 'dark'
      listeners.forEach((listener) => listener({ matches: dark } as MediaQueryListEvent))
    },
  }
}

const toggle = () => screen.getByRole('button', { name: 'Dark theme' })

describe('ThemeToggle', () => {
  it('follows the system setting when nothing has been chosen', () => {
    mockSystemTheme('dark')
    render(<ThemeToggle />)

    expect(toggle()).toHaveAttribute('aria-pressed', 'true')
  })

  it('lets a saved choice beat the system setting', () => {
    mockSystemTheme('dark')
    document.documentElement.dataset.theme = 'light' // What theme-init.js does on page load.
    render(<ThemeToggle />)

    expect(toggle()).toHaveAttribute('aria-pressed', 'false')
  })

  it('switches the theme and remembers the choice', async () => {
    mockSystemTheme('light')
    render(<ThemeToggle />)

    await userEvent.click(toggle())

    expect(toggle()).toHaveAttribute('aria-pressed', 'true')
    expect(document.documentElement.dataset.theme).toBe('dark')
    expect(localStorage.getItem('theme')).toBe('dark')
  })

  it('keeps up with system changes until the visitor chooses', () => {
    const system = mockSystemTheme('light')
    render(<ThemeToggle />)

    act(() => system.change('dark'))

    expect(toggle()).toHaveAttribute('aria-pressed', 'true')
  })

  it('stops following the system once the visitor has chosen', async () => {
    const system = mockSystemTheme('dark')
    render(<ThemeToggle />)

    await userEvent.click(toggle()) // The visitor picks light.
    act(() => system.change('light'))
    act(() => system.change('dark'))

    expect(toggle()).toHaveAttribute('aria-pressed', 'false')
  })

  it('still switches when storage is blocked', async () => {
    mockSystemTheme('light')
    vi.spyOn(Storage.prototype, 'setItem').mockImplementation(() => {
      throw new DOMException('Storage is blocked', 'SecurityError')
    })
    render(<ThemeToggle />)

    await userEvent.click(toggle())

    expect(toggle()).toHaveAttribute('aria-pressed', 'true')
    expect(document.documentElement.dataset.theme).toBe('dark')
  })
})
