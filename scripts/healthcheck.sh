#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

echo "Container status"
docker compose -f compose.yml ps

echo
echo "Local Synapse health"
curl -fsS http://127.0.0.1:8008/health
echo

echo "Local Matrix versions"
curl -fsS http://127.0.0.1:8008/_matrix/client/versions >/dev/null
echo "ok"

echo
echo "Local Element config"
curl -fsS http://127.0.0.1:8082/config.json
echo

if curl -fsS --max-time 10 https://matrix.dreambau.com/_matrix/client/versions >/dev/null; then
  echo "Public matrix endpoint: ok"
else
  echo "Public matrix endpoint: not ready"
fi

if curl -fsS --max-time 10 https://dreambau.com/.well-known/matrix/client >/dev/null 2>&1; then
  echo "Public client discovery: ok"
else
  echo "Public client discovery: not ready"
fi

if curl -fsS --max-time 10 https://dreambau.com/.well-known/matrix/server >/dev/null 2>&1; then
  echo "Public federation discovery: ok"
else
  echo "Public federation discovery: not ready"
fi
