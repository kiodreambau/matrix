#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

remote="${DREAMBAU_SSH_HOST:-dreambau}"
remote_dir="${DREAMBAU_MATRIX_DIR:-/srv/dreambau/matrix}"

ssh "$remote" "mkdir -p '$remote_dir'"
rsync -az --delete \
  --exclude '.git/' \
  --exclude '.env' \
  --exclude 'data/' \
  --exclude 'backups/' \
  ./ "$remote:$remote_dir/"

ssh "$remote" "cd '$remote_dir' && ./scripts/bootstrap-server.sh && ./scripts/start.sh && docker compose -f compose.yml restart synapse >/dev/null && for i in \$(seq 1 30); do curl -fsS http://127.0.0.1:8008/health >/dev/null 2>&1 && exit 0; sleep 2; done; echo 'Synapse did not become healthy after restart' >&2; exit 1"

echo "Deployed to $remote:$remote_dir"
