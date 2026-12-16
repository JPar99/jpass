#!/usr/bin/env bash
# Starts a built jpass image with business features configured and fails if any
# of them is locked again, the branding is missing, or a secret reaches the logs.
# Usage: jpass/smoke-test.sh IMAGE
set -euo pipefail

image=${1:?usage: $0 IMAGE}
id=jpass-smoke-$$
secret=s3cr3t-smoke-$$
port=${SMOKE_PORT:-18080}

cleanup() {
  docker rm -f "$id-app" "$id-redis" >/dev/null 2>&1 || true
  docker network rm "$id" >/dev/null 2>&1 || true
}
trap cleanup EXIT

fail() {
  echo "smoke test FAILED: $*" >&2
  echo "--- server log ---" >&2
  docker logs "$id-app" >&2 2>&1 || true
  exit 1
}

docker network create "$id" >/dev/null
docker run -d -q --name "$id-redis" --network "$id" redis:7-alpine >/dev/null

# Without a license, upstream refuses to start with --webhook-url or
# --audit-log and caps uploads at 1 MB.
docker run -d --name "$id-app" --network "$id" -p "127.0.0.1:$port:1337" "$image" \
  --database=redis --redis="redis://$id-redis:6379/0" \
  --webhook-url="https://user:$secret@example.invalid/hook" \
  --audit-log --max-file-size=10MB >/dev/null

config=
for _ in $(seq 60); do
  if config=$(curl -fsS "http://127.0.0.1:$port/config" 2>/dev/null); then break; fi
  if [ "$(docker inspect -f '{{.State.Running}}' "$id-app")" != true ]; then
    fail "the server exited at startup"
  fi
  sleep 1
done
[ -n "$config" ] || fail "no answer on /config"

expect() {
  local key=$1 want=$2 got
  got=$(jq -c --arg k "$key" '.[$k]' <<<"$config")
  [ "$got" = "$want" ] || fail "/config $key is $got, expected $want"
  echo "ok: $key = $got"
}
# APP_NAME and LOGO_URL are only sent with a valid license.
expect APP_NAME '"jpass"'
expect LOGO_URL '"/jpass.svg"'
expect MAX_FILE_SIZE '"10MB"'
expect READ_RECEIPTS true
expect SECRET_REQUESTS true

# What a link preview shows: it must not name jpass or Yopass.
curl -fsS "http://127.0.0.1:$port/" | grep -q '<title>Share Secrets Securely</title>' || fail "page title is not the neutral one"
echo "ok: page title"
curl -fsS -o /dev/null "http://127.0.0.1:$port/jpass.svg" || fail "/jpass.svg is missing"
echo "ok: logo served"

if docker logs "$id-app" 2>&1 | grep -q "$secret"; then
  fail "the webhook password appears in the server log"
fi
echo "ok: no secret in the log"
echo "smoke test passed"
