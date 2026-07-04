#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if [ ! -f .env ]; then
  echo ".env is missing. Run ./scripts/bootstrap-server.sh first." >&2
  exit 1
fi

mkdir -p data

smoke_env="data/smoke-test.env"

python3 - <<'PY' > "$smoke_env"
import secrets

smoke_id = secrets.token_hex(4)
print(f"SMOKE_ID={smoke_id}")
print(f"SMOKE_USER_A=codex_smoke_a_{smoke_id}")
print(f"SMOKE_USER_B=codex_smoke_b_{smoke_id}")
print(f"SMOKE_PASSWORD_A={secrets.token_urlsafe(24)}")
print(f"SMOKE_PASSWORD_B={secrets.token_urlsafe(24)}")
PY
chmod 600 "$smoke_env"

set -a
source ./.env
source "$smoke_env"
set +a

register_user() {
  local user="$1"
  local password="$2"

  if docker compose -f compose.yml exec -T synapse register_new_matrix_user \
    -c /data/local-overrides.yaml \
    http://localhost:8008 \
    -u "$user" \
    --password="$password" \
    --no-admin \
    --exists-ok >/dev/null; then
    echo "ok: smoke user ready @$user:$MATRIX_SERVER_NAME"
  else
    echo "Failed to register @$user:$MATRIX_SERVER_NAME" >&2
    return 1
  fi
}

register_user "$SMOKE_USER_A" "$SMOKE_PASSWORD_A"
register_user "$SMOKE_USER_B" "$SMOKE_PASSWORD_B"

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

python3 - <<'PY'
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

base_url = os.environ["MATRIX_PUBLIC_BASEURL"].rstrip("/")
server_name = os.environ["MATRIX_SERVER_NAME"]
user_a = os.environ["SMOKE_USER_A"]
user_b = os.environ["SMOKE_USER_B"]
password_a = os.environ["SMOKE_PASSWORD_A"]
password_b = os.environ["SMOKE_PASSWORD_B"]
max_retry_seconds = int(os.environ.get("MATRIX_SMOKE_MAX_RETRY_SECONDS", "60"))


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
            raise RuntimeError(f"{method} {path} failed: HTTP {exc.code}: {detail}") from exc


def login(localpart, password):
    body = {
        "type": "m.login.password",
        "identifier": {"type": "m.id.user", "user": localpart},
        "password": password,
        "initial_device_display_name": "Codex smoke test",
    }
    result = request("POST", "/_matrix/client/v3/login", body)
    return result["access_token"]


token_a = login(user_a, password_a)
token_b = login(user_b, password_b)
print(f"ok: public login works for @{user_a}:{server_name}")
print(f"ok: public login works for @{user_b}:{server_name}")

room_name = f"Codex E2EE Smoke {int(time.time())}"
create_body = {
    "name": room_name,
    "preset": "private_chat",
    "invite": [f"@{user_b}:{server_name}"],
}
room = request("POST", "/_matrix/client/v3/createRoom", create_body, token_a)
room_id = room["room_id"]
encoded_room_id = urllib.parse.quote(room_id, safe="")

request("POST", f"/_matrix/client/v3/join/{encoded_room_id}", {}, token_b)
print("ok: private test room created and second user joined")

state_path = f"/_matrix/client/v3/rooms/{encoded_room_id}/state"
state_events = request("GET", state_path, token=token_a)
encryption = next(
    (event.get("content", {}) for event in state_events if event.get("type") == "m.room.encryption"),
    {},
)
algorithm = encryption.get("algorithm")
if algorithm != "m.megolm.v1.aes-sha2":
    raise SystemExit(f"missing room encryption state, got: {encryption!r}")

print("ok: private rooms default to Matrix E2EE state")
PY
