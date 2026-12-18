# 0013. API on Fastify, TypeScript compiled for production

- **Status:** Accepted
- **Date:** 2026-12-15

## Context

The API (`api/`) will run on Node in containers on ECS (ADR 0003). It needs an HTTP framework, a way to run TypeScript, and conventions for configuration, logging and shutdown that suit containers.

## Decision

- **Fastify 5**, the current supported major. Express 5 is the most widespread choice but has no built-in validation. Hono is built on web-standard APIs but has a smaller ecosystem on Node. Fastify validates and serializes with JSON Schema out of the box, logs structured JSON (pino), keeps plugins encapsulated, and can be tested in-process with `inject()`.
- **TypeScript:** in development, Node runs `src/*.ts` directly with its built-in type stripping (stable in Node 26). Production runs JavaScript that `tsc` compiles into `dist/`. Source code is limited to TypeScript syntax that can be erased (`erasableSyntaxOnly`). Imports use `.ts` extensions, which the compiler rewrites to `.js`.
- `buildApp()` creates the app without listening. `server.ts` is the only file that reads environment variables (`PORT`, `HOST`, `GIT_SHA`, `LOG_LEVEL`), and it closes the server gracefully on `SIGTERM`.
- Logs are JSON lines on standard output.
- `/api/health` reports liveness and the running version, and never depends on the database.
- Every route declares a response schema.

## Consequences

- Tests call routes in-process with `inject()`: fast, and no ports to manage.
- No enums, namespaces, parameter properties or decorators in `src/`. The compiler setting enforces this.
- The server listens on `127.0.0.1` by default, so the container has to set `HOST=0.0.0.0`.
- Secrets will reach the API through its environment, never its code.
- Fastify 6 is in alpha. Version 5 gets security fixes for six months after 6 ships, so plan the upgrade then.
