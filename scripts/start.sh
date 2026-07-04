#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
./scripts/render-config.sh
docker compose -f compose.yml up -d

