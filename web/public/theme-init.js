// Applies the visitor's saved theme before the first paint, so there's no flash of
// the other one. It's a plain file in public/ (not inline) to satisfy the site's
// Content-Security-Policy. React's ThemeToggle takes over once the app loads.
try {
  const saved = localStorage.getItem('theme')
  if (saved === 'light' || saved === 'dark') {
    document.documentElement.dataset.theme = saved
  }
} catch {
  // Storage blocked (private mode, strict settings): follow the system setting.
}
