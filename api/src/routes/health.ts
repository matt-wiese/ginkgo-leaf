import type { FastifyPluginAsync } from 'fastify'

type HealthOptions = { version: string }

// Liveness check for the load balancer (later) and for deploy smoke tests. It says the
// process is up and which release it's running, and it never touches the database.
export const healthRoutes: FastifyPluginAsync<HealthOptions> = async (app, { version }) => {
  app.get(
    '/health',
    {
      schema: {
        // Fastify writes the reply from this schema: faster than JSON.stringify, and any
        // property not listed here is dropped, so nothing leaks out by accident.
        response: {
          200: {
            type: 'object',
            properties: {
              status: { type: 'string' },
              version: { type: 'string' },
            },
            required: ['status', 'version'],
          },
        },
      },
    },
    async () => ({ status: 'ok', version }),
  )
}
