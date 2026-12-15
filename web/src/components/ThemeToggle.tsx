import { useEffect, useState } from 'react'
import styles from './ThemeToggle.module.css'

type Theme = 'light' | 'dark'

const STORAGE_KEY = 'theme' // The same key public/theme-init.js reads before the first paint.
const DARK_QUERY = '(prefers-color-scheme: dark)'

function currentTheme(): Theme {
  const chosen = document.documentElement.dataset.theme
  if (chosen === 'light' || chosen === 'dark') return chosen
  return window.matchMedia(DARK_QUERY).matches ? 'dark' : 'light'
}

export function ThemeToggle() {
  const [theme, setTheme] = useState<Theme>(currentTheme)

  // Until the visitor picks a theme, keep the button in step with the system setting.
  useEffect(() => {
    const media = window.matchMedia(DARK_QUERY)
    const onChange = () => setTheme(currentTheme())
    media.addEventListener('change', onChange)
    return () => media.removeEventListener('change', onChange)
  }, [])

  function toggle() {
    const next: Theme = theme === 'dark' ? 'light' : 'dark'
    document.documentElement.dataset.theme = next
    try {
      localStorage.setItem(STORAGE_KEY, next)
    } catch {
      // Storage blocked: the choice still applies until the tab is closed.
    }
    setTheme(next)
  }

  return (
    <button type="button" className={styles.toggle} aria-pressed={theme === 'dark'} onClick={toggle}>
      Dark theme
    </button>
  )
}
