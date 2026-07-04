#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
umask 077

mkdir -p data/synapse data/postgres data/element backups

if [ ! -f .env ]; then
  cp .env.example .env
  python3 - <<'PY'
from pathlib import Path
import secrets

path = Path(".env")
text = path.read_text()
replacements = {
    "POSTGRES_PASSWORD=change-me-generated-on-server": f"POSTGRES_PASSWORD={secrets.token_hex(32)}",
    "REGISTRATION_SHARED_SECRET=change-me-generated-on-server": f"REGISTRATION_SHARED_SECRET={secrets.token_hex(32)}",
    "MATRIX_ADMIN_PASSWORD=change-me-generated-on-server": f"MATRIX_ADMIN_PASSWORD={secrets.token_hex(20)}",
}
for old, new in replacements.items():
    text = text.replace(old, new)
path.write_text(text)
PY
  chmod 600 .env
fi

python3 - <<'PY'
from pathlib import Path

path = Path(".env")
lines = path.read_text().splitlines()
fixed = []
for line in lines:
    if line.startswith("ELEMENT_BRAND="):
        key, value = line.split("=", 1)
        value = value.strip()
        if " " in value and not (value.startswith('"') and value.endswith('"')) and not (value.startswith("'") and value.endswith("'")):
            value = '"' + value.replace('"', '\\"') + '"'
        line = f"{key}={value}"
    fixed.append(line)
path.write_text("\n".join(fixed) + "\n")
PY

./scripts/render-config.sh

set -a
source ./.env
set +a

if [ ! -f data/synapse/homeserver.yaml ]; then
  docker run --rm \
    -v "$PWD/data/synapse:/data" \
    -e SYNAPSE_SERVER_NAME="$MATRIX_SERVER_NAME" \
    -e SYNAPSE_REPORT_STATS=no \
    matrixdotorg/synapse:v1.155.0 generate
fi

echo "Bootstrap complete. Review .env, then run ./scripts/start.sh"
