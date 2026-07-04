#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

matrix_dir="$(pwd)"
cron_file="/etc/cron.d/dreambau-matrix-monitor"
cron_line="*/15 * * * * root cd $matrix_dir && ./scripts/monitor.sh >> /var/log/dreambau-matrix-monitor.log 2>&1"

if [ "$(id -u)" -ne 0 ]; then
  echo "Run as root on the Dreambau server." >&2
  exit 1
fi

printf '%s\n' "$cron_line" > "$cron_file"
chmod 644 "$cron_file"

echo "Installed Matrix monitor cron: $cron_file"
