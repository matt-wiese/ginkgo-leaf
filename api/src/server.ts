import { buildApp } from './app.ts'

// Configuration comes from the environment, with safe defaults for local use.
const port = Number(process.env.PORT ?? 3000)
const host = process.env.HOST ?? '127.0.0.1' // Only this machine. The container sets 0.0.0.0.
const version = process.env.GIT_SHA ?? 'dev'
const level = process.env.LOG_LEVEL ?? 'info'

const app = buildApp({ version, logger: { level } })

// ECS stops a task with SIGTERM and kills it 30 seconds later. Stop taking new
// connections, let requests in flight finish, then exit cleanly.
for (const signal of ['SIGTERM', 'SIGINT'] as const) {
  process.once(signal, () => {
    app.log.info({ signal }, 'shutting down')
    app.close().then(
      () => process.exit(0),
      (err: unknown) => {
        app.log.error({ err }, 'shutdown failed')
        process.exit(1)
      },
    )
  })
}

try {
  await app.listen({ port, host })
} catch (err) {
  app.log.error({ err }, 'could not start')
  process.exit(1)
}
