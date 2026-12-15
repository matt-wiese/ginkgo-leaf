// Runs before every test file (see `test.setupFiles` in vite.config.ts).
import '@testing-library/jest-dom/vitest' // DOM matchers: toBeInTheDocument, toHaveAttribute, ...
import { cleanup } from '@testing-library/react'
import { afterEach, vi } from 'vitest'

// Each test starts from a clean page: nothing rendered, no stubs, no saved theme.
afterEach(() => {
  cleanup()
  vi.unstubAllGlobals()
  vi.restoreAllMocks()
  localStorage.clear()
  delete document.documentElement.dataset.theme
})
