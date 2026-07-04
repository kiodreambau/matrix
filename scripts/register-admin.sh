#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

set -a
source ./.env
set +a

docker compose -f compose.yml exec -T synapse register_new_matrix_user \
  -c /data/local-overrides.yaml \
  http://localhost:8008 \
  -u "$MATRIX_ADMIN_USER" \
  --password="$MATRIX_ADMIN_PASSWORD" \
  --admin \
  --exists-ok

echo "Admin user: @$MATRIX_ADMIN_USER:$MATRIX_SERVER_NAME"
