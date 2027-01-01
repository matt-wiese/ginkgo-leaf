#!/usr/bin/env bash
# Checks a deployed API through its public URL: it must report the expected version and,
# where the site has a login, refuse requests without it.
#
# Usage: BASIC_AUTH=user:password api/scripts/check-deployment.sh SITE_URL EXPECTED_VERSION
# Leave BASIC_AUTH unset for a site without a login.
set -euo pipefail

url=$1/api/health
expected="{\"status\":\"ok\",\"version\":\"$2\"}"

auth=()
if [ -n "${BASIC_AUTH:-}" ]; then
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 35 "$url")
  [ "$code" = 401 ] || { echo "::error::expected 401 without credentials, got $code"; exit 1; }
  auth=(--user "$BASIC_AUTH")
fi

# The load balancer can take a moment to stop using the old task, so allow a few tries.
body=
for _ in $(seq 1 6); do
  body=$(curl -fsS --max-time 35 "${auth[@]}" "$url") || body="(no valid response)"
  if [ "$body" = "$expected" ]; then
    echo "$url reports $2"
    exit 0
  fi
  sleep "${CHECK_INTERVAL:-5}"
done
echo "::error::expected $expected from $url, got: $body"
exit 1
