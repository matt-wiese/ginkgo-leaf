// Sample catalog, for layout only. Real products will come from the API.
export type Product = {
  id: string
  name: string
  priceCents: number
}

export const products: Product[] = [
  { id: 'sample-small', name: 'Sample urn, small', priceCents: 12000 },
  { id: 'sample-medium', name: 'Sample urn, medium', priceCents: 16000 },
  { id: 'sample-large', name: 'Sample urn, large', priceCents: 21000 },
]
