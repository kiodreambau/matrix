#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if [ ! -f .env ]; then
  echo ".env is missing. Run ./scripts/bootstrap-server.sh first." >&2
  exit 1
fi

set -a
source ./.env
set +a

mkdir -p data/synapse data/element

python3 - <<'PY'
import os
from pathlib import Path
from string import Template

root = Path.cwd()

def render(src: str, dst: str) -> None:
    template = Template((root / src).read_text())
    rendered = template.safe_substitute(os.environ)
    target = root / dst
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(rendered)

render("config/synapse/local-overrides.yaml.template", "data/synapse/local-overrides.yaml")
render("config/element/config.json.template", "data/element/config.json")
PY

chmod 640 data/synapse/local-overrides.yaml
chown 991:991 data/synapse/local-overrides.yaml 2>/dev/null || true

chmod 755 data data/element
chmod 644 data/element/config.json
