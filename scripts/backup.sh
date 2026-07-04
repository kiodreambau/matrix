#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

ts="$(date -u +%Y%m%dT%H%M%SZ)"
backup_dir="backups/$ts"
mkdir -p "$backup_dir"

docker compose -f compose.yml exec -T postgres pg_dump -U synapse synapse > "$backup_dir/synapse.sql"
tar -czf "$backup_dir/synapse-data.tar.gz" data/synapse
cp .env "$backup_dir/env"

chmod -R go-rwx "$backup_dir"
echo "$backup_dir"

