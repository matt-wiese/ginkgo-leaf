import { afterAll, describe, expect, it } from 'vitest'
import { buildApp } from './app.ts'

describe('the API', () => {
  const app = buildApp({ version: 'test-sha' })
  afterAll(() => app.close())

  it('reports health and the running version', async () => {
    const response = await app.inject({ method: 'GET', url: '/api/health' })

    expect(response.statusCode).toBe(200)
    expect(response.json()).toEqual({ status: 'ok', version: 'test-sha' })
  })

  it('answers unknown routes with a 404', async () => {
    const response = await app.inject({ method: 'GET', url: '/api/nope' })

    expect(response.statusCode).toBe(404)
  })
})
