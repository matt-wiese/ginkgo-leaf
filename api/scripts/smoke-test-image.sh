#!/usr/bin/env bash
# Runs an API image and checks it the way ECS will treat it: it must become healthy,
# report the expected version, run as a non-root user, and exit 0 when sent SIGTERM.
# It runs as locked down as the ECS task will be: read-only root filesystem, no Linux
# capabilities, no way to gain privileges.
# Used by CI and by the API image workflow; works locally too.
#
# Usage: api/scripts/smoke-test-image.sh IMAGE EXPECTED_VERSION
set -euo pipefail

image=$1
expected_version=$2
name=api-smoke-test

cleanup() { docker rm -f "$name" >/dev/null 2>&1 || true; }
trap cleanup EXIT

docker run -d --name "$name" \
  --read-only --cap-drop ALL --security-opt no-new-privileges \
  -p 127.0.0.1:3000:3000 "$image" >/dev/null

status=starting
for _ in $(seq 1 30); do
  status=$(docker inspect -f '{{.State.Health.Status}}' "$name")
  [ "$status" = healthy ] && break
  sleep 1
done
if [ "$status" != healthy ]; then
  docker logs "$name"
  echo "::error::the container never became healthy"
  exit 1
fi

body=$(curl -fsS http://127.0.0.1:3000/api/health)
expected="{\"status\":\"ok\",\"version\":\"$expected_version\"}"
if [ "$body" != "$expected" ]; then
  echo "::error::unexpected health response: $body"
  exit 1
fi

if [ "$(docker exec "$name" id -u)" = 0 ]; then
  echo "::error::the container runs as root"
  exit 1
fi

if [ -n "$(docker exec "$name" find / -xdev -perm /6000 -type f 2>/dev/null)" ]; then
  echo "::error::the image still contains setuid or setgid binaries"
  exit 1
fi

# docker stop sends SIGTERM, as ECS does, and kills the container after 10 seconds.
docker stop "$name" >/dev/null
code=$(docker inspect -f '{{.State.ExitCode}}' "$name")
if [ "$code" != 0 ]; then
  docker logs "$name"
  echo "::error::the container didn't shut down cleanly (exit $code)"
  exit 1
fi

echo "Smoke test passed: $image"
