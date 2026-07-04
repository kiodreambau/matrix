#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

matrix_dir="$(pwd)"
cron_file="/etc/cron.d/dreambau-matrix-backup"
cron_line="17 3 * * * root cd $matrix_dir && ./scripts/backup.sh >> /var/log/dreambau-matrix-backup.log 2>&1"

if [ "$(id -u)" -ne 0 ]; then
  echo "Run as root on the Dreambau server." >&2
  exit 1
fi

printf '%s\n' "$cron_line" > "$cron_file"
chmod 644 "$cron_file"

echo "Installed daily backup cron: $cron_file"
