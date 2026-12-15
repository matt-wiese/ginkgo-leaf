import styles from './App.module.css'
import { Placeholder } from './components/Placeholder'
import { ProductCard } from './components/ProductCard'
import { ThemeToggle } from './components/ThemeToggle'
import { products } from './data/products'

export default function App() {
  return (
    <>
      <header className={styles.header}>
        <a className={styles.wordmark} href="/">
          Ginkgo Leaf
        </a>
        <ThemeToggle />
      </header>

      <main className={styles.main}>
        <section className={styles.hero}>
          <div>
            <h1>Handmade wooden pet urns</h1>
            <p className={styles.lede}>
              Placeholder copy. The final words and photography arrive in February.
            </p>
          </div>
          <Placeholder label="Hero photo" shape="landscape" />
        </section>

        <section aria-labelledby="urns-heading">
          <h2 id="urns-heading">Urns</h2>
          <ul className={styles.products}>
            {products.map((product) => (
              <li key={product.id}>
                <ProductCard product={product} />
              </li>
            ))}
          </ul>
        </section>
      </main>

      <footer className={styles.footer}>
        <p>Ginkgo Leaf · Edmonds, Washington</p>
      </footer>
    </>
  )
}
