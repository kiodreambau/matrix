#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

usage() {
  echo "Usage: $0 <localpart> [display-name]" >&2
}

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
  usage
  exit 2
fi

localpart="$1"
display_name="${2:-}"

if ! [[ "$localpart" =~ ^[a-z0-9._=-]+$ ]]; then
  echo "Invalid Matrix localpart: $localpart" >&2
  echo "Use lowercase letters, digits, '.', '_', '=', or '-'." >&2
  exit 2
fi

if [ ! -f .env ]; then
  echo ".env is missing. Run ./scripts/bootstrap-server.sh first." >&2
  exit 1
fi

user_dir="data/users"
user_env="$user_dir/$localpart.env"
mkdir -p "$user_dir"
chmod 700 "$user_dir"

if [ ! -f "$user_env" ]; then
  MATRIX_LOCALPART="$localpart" python3 - <<'PY' > "$user_env"
import os
import secrets
import shlex

localpart = os.environ["MATRIX_LOCALPART"]
password = secrets.token_urlsafe(24)

print(f"MATRIX_LOCALPART={shlex.quote(localpart)}")
print(f"MATRIX_PASSWORD={shlex.quote(password)}")
PY
  chmod 600 "$user_env"
fi

set -a
source ./.env
source "$user_env"
set +a

docker compose -f compose.yml exec -T synapse register_new_matrix_user \
  -c /data/local-overrides.yaml \
  http://localhost:8008 \
  -u "$MATRIX_LOCALPART" \
  --password="$MATRIX_PASSWORD" \
  --no-admin \
  --exists-ok >/dev/null

public_base="${MATRIX_PUBLIC_BASEURL%/}"

for attempt in $(seq 1 30); do
  if curl -fsS "$public_base/health" >/dev/null 2>&1; then
    break
  fi
  if [ "$attempt" -eq 30 ]; then
    echo "Matrix public endpoint did not become healthy in time." >&2
    exit 1
  fi
  sleep 2
done

MATRIX_DISPLAY_NAME="$display_name" MATRIX_USER_ENV="$user_env" python3 - <<'PY'
import json
import os
import shlex
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

base_url = os.environ["MATRIX_PUBLIC_BASEURL"].rstrip("/")
localpart = os.environ["MATRIX_LOCALPART"]
password = os.environ["MATRIX_PASSWORD"]
display_name = os.environ.get("MATRIX_DISPLAY_NAME", "")
user_env = Path(os.environ["MATRIX_USER_ENV"])
max_retry_seconds = int(os.environ.get("MATRIX_REGISTER_MAX_RETRY_SECONDS", "60"))


def request(method, path, body=None, token=None):
    data = None if body is None else json.dumps(body).encode()
    for attempt in range(1, 6):
        req = urllib.request.Request(f"{base_url}{path}", data=data, method=method)
        req.add_header("Accept", "application/json")
        if body is not None:
            req.add_header("Content-Type", "application/json")
        if token:
            req.add_header("Authorization", f"Bearer {token}")
        try:
            with urllib.request.urlopen(req, timeout=20) as res:
                raw = res.read().decode()
                return json.loads(raw) if raw else {}
        except urllib.error.HTTPError as exc:
            detail = exc.read().decode(errors="replace")
            if exc.code == 429 and attempt < 5:
                try:
                    retry_ms = json.loads(detail).get("retry_after_ms", 5000)
                except json.JSONDecodeError:
                    retry_ms = 5000
                wait = min(max(retry_ms / 1000, 1), max_retry_seconds)
                print(f"rate limited, retrying in {wait:.0f}s", file=sys.stderr)
                time.sleep(wait)
                continue
            raise SystemExit(f"{method} {path} failed: HTTP {exc.code}: {detail}") from exc


login_body = {
    "type": "m.login.password",
    "identifier": {"type": "m.id.user", "user": localpart},
    "password": password,
    "initial_device_display_name": "Dreambau provisioning",
}
login = request("POST", "/_matrix/client/v3/login", login_body)
token = login["access_token"]
user_id = login["user_id"]

if display_name:
    encoded_user = urllib.parse.quote(user_id, safe="")
    request(
        "PUT",
        f"/_matrix/client/v3/profile/{encoded_user}/displayname",
        {"displayname": display_name},
        token,
    )

kept = []
for line in user_env.read_text().splitlines():
    if not line.startswith(("MATRIX_ACCESS_TOKEN=", "MATRIX_USER_ID=", "MATRIX_DISPLAY_NAME=")):
        kept.append(line)

kept.append(f"MATRIX_USER_ID={shlex.quote(user_id)}")
if display_name:
    kept.append(f"MATRIX_DISPLAY_NAME={shlex.quote(display_name)}")
kept.append(f"MATRIX_ACCESS_TOKEN={shlex.quote(token)}")
user_env.write_text("\n".join(kept) + "\n")
user_env.chmod(0o600)

print(f"ok: {user_id} ready")
print(f"credentials: {user_env}")
PY
