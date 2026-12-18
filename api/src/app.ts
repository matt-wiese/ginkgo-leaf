import Fastify, { type FastifyServerOptions } from 'fastify'
import { healthRoutes } from './routes/health.ts'

export type AppOptions = {
  /** Release identifier that /api/health reports, such as a commit SHA. */
  version: string
  /** Fastify's logger setting: off in tests, a log level in the server. */
  logger?: FastifyServerOptions['logger']
}

// Builds the app without starting it, so tests can send it requests with inject()
// and never open a port. server.ts is the only file that reads the environment.
export function buildApp({ version, logger = false }: AppOptions) {
  const app = Fastify({ logger })

  app.register(healthRoutes, { prefix: '/api', version })

  return app
}
