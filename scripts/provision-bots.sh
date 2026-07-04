#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

./scripts/register-user.sh hermes "KIO Hermes"
./scripts/register-user.sh openclaw "OpenClaw"

install -d -m 700 data/bots

for bot in hermes openclaw; do
  src="data/users/$bot.env"
  dst="data/bots/$bot.env"
  if [ ! -f "$src" ]; then
    echo "Missing provisioned user file: $src" >&2
    exit 1
  fi
  cp "$src" "$dst"
  chmod 600 "$dst"
done

echo "Bot credentials are ready under data/bots/."
echo "Do not commit or print these files; copy the matching file into each bot runtime."
