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

ssh "$remote" "cd '$remote_dir' && ./scripts/bootstrap-server.sh && ./scripts/start.sh"

echo "Deployed to $remote:$remote_dir"

