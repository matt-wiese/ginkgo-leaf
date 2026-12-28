# The API's container image (ADR 0014). Build it from the repository root, because it
# needs the workspace's lock file:
#   docker build -f api/Dockerfile -t ginkgo-leaf-api .
#
# The base image is Docker's official Node image, pulled from AWS's mirror of it on ECR
# Public instead of Docker Hub. Same images, same digests.

# ---- build: compile TypeScript to JavaScript ----
FROM public.ecr.aws/docker/library/node:26-slim@sha256:a74d637856659a6f5bb7e8e815a0c9c0be1901711ae0d0279c1e8a53e8d0c27e AS build
WORKDIR /app
# Manifests first: Docker reuses the npm ci layer until a dependency changes.
COPY package.json package-lock.json .npmrc ./
COPY web/package.json web/
COPY api/package.json api/
RUN npm ci --workspace=@ginkgo-leaf/api
COPY api/ api/
RUN npm run build --workspace=@ginkgo-leaf/api

# ---- deps: production dependencies only ----
FROM public.ecr.aws/docker/library/node:26-slim@sha256:a74d637856659a6f5bb7e8e815a0c9c0be1901711ae0d0279c1e8a53e8d0c27e AS deps
WORKDIR /app
COPY package.json package-lock.json .npmrc ./
COPY web/package.json web/
COPY api/package.json api/
RUN npm ci --workspace=@ginkgo-leaf/api --omit=dev

# ---- runtime: what actually ships ----
FROM public.ecr.aws/docker/library/node:26-slim@sha256:a74d637856659a6f5bb7e8e815a0c9c0be1901711ae0d0279c1e8a53e8d0c27e AS runtime
ARG GIT_SHA=dev
ENV NODE_ENV=production \
    HOST=0.0.0.0 \
    PORT=3000 \
    GIT_SHA=$GIT_SHA
LABEL org.opencontainers.image.source="https://github.com/matt-wiese/ginkgo-leaf" \
      org.opencontainers.image.revision=$GIT_SHA
WORKDIR /app
# Production node_modules plus the manifests. api/package.json says "type": "module",
# which makes Node load dist/*.js as ES modules.
COPY --from=deps /app ./
COPY --from=build /app/api/dist api/dist
# Remove setuid/setgid bits from every binary (su, mount, passwd, ...). The app never
# needs them, and they're the usual route from a compromised process to root.
RUN find / -xdev -perm /6000 -type f -exec chmod a-s {} +
# The base image's unprivileged "node" user (uid 1000). The app's files belong to root,
# so even a compromised process can't change them.
USER node
EXPOSE 3000
# For `docker run` and CI. ECS doesn't use this; it has its own health checks.
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --start-interval=1s \
  CMD ["node", "-e", "fetch(`http://127.0.0.1:${process.env.PORT}/api/health`).then(r => process.exit(r.ok ? 0 : 1), () => process.exit(1))"]
# Exec form, so node is PID 1 and gets ECS's SIGTERM directly. server.ts handles it.
CMD ["node", "api/dist/server.js"]
