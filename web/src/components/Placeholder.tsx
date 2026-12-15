import styles from './Placeholder.module.css'

type PlaceholderProps = {
  /** What will go here, like "Hero photo". Shown in the box and read out by screen readers. */
  label: string
  shape?: 'square' | 'landscape' | 'wide'
}

// Stands in for artwork that hasn't been made yet. Each one carries data-placeholder,
// so the production promotion (step 04, session 4) can refuse a build that still has any.
export function Placeholder({ label, shape = 'landscape' }: PlaceholderProps) {
  return (
    <div
      className={`${styles.placeholder} ${styles[shape]}`}
      role="img"
      aria-label={`Placeholder: ${label}`}
      data-placeholder=""
    >
      {label}
    </div>
  )
}
