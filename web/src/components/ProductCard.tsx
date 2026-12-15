import type { Product } from '../data/products'
import { formatPrice } from '../lib/money'
import styles from './ProductCard.module.css'
import { Placeholder } from './Placeholder'

export function ProductCard({ product }: { product: Product }) {
  return (
    <article className={styles.card}>
      <Placeholder label={product.name} shape="square" />
      <h3 className={styles.name}>{product.name}</h3>
      <p className={styles.price}>{formatPrice(product.priceCents)}</p>
    </article>
  )
}
