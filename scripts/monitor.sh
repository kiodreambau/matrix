#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "[$ts] Dreambau Matrix monitor start"

echo
echo "Core health"
./scripts/healthcheck.sh

echo
echo "Room health"
./scripts/check-rooms.sh

echo
echo "Public readiness"
if ./scripts/check-public-readiness.sh; then
  echo "Public readiness: complete"
else
  echo "Public readiness: incomplete"
  echo "Known pending gates: element.dreambau.com DNS and dreambau.com Matrix discovery."
fi

echo
echo "[$(date -u +%Y-%m-%dT%H:%M:%SZ)] Dreambau Matrix monitor done"
