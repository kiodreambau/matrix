#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if [ ! -f .env ]; then
  echo ".env is missing. Run ./scripts/bootstrap-server.sh first." >&2
  exit 1
fi

if [ ! -f data/rooms/default.env ]; then
  echo "data/rooms/default.env is missing. Run ./scripts/provision-rooms.sh first." >&2
  exit 1
fi

set -a
source ./.env
source ./data/rooms/default.env
set +a

python3 - <<'PY'
import json
import os
import shlex
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

base_url = os.environ["MATRIX_PUBLIC_BASEURL"].rstrip("/")
admin_localpart = os.environ["MATRIX_ADMIN_USER"]
admin_password = os.environ["MATRIX_ADMIN_PASSWORD"]
admin_env = Path("data/admin.env")
rooms = {
    "family": os.environ["FAMILY_ROOM_ID"],
    "work": os.environ["WORK_ROOM_ID"],
    "hermes_tasks": os.environ["HERMES_TASKS_ROOM_ID"],
    "openclaw_tasks": os.environ["OPENCLAW_TASKS_ROOM_ID"],
}
required_members = {
    "hermes_tasks": "@hermes:" + os.environ["MATRIX_SERVER_NAME"],
    "openclaw_tasks": "@openclaw:" + os.environ["MATRIX_SERVER_NAME"],
}


def request(method, path, body=None, token=None):
    data = None if body is None else json.dumps(body).encode()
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
        raise SystemExit(f"{method} {path} failed: HTTP {exc.code}: {detail}") from exc


token = ""
if admin_env.exists():
    for line in admin_env.read_text().splitlines():
        if line.startswith("MATRIX_ACCESS_TOKEN="):
            value = line.split("=", 1)[1]
            token = shlex.split(value)[0] if value else ""
            break

if not token:
    token = request(
        "POST",
        "/_matrix/client/v3/login",
        {
            "type": "m.login.password",
            "identifier": {"type": "m.id.user", "user": admin_localpart},
            "password": admin_password,
            "initial_device_display_name": "Dreambau room check",
        },
    )["access_token"]
    admin_env.write_text(f"MATRIX_ACCESS_TOKEN={shlex.quote(token)}\n")
    admin_env.chmod(0o600)

for key, room_id in rooms.items():
    encoded_room_id = urllib.parse.quote(room_id, safe="")
    state = request("GET", f"/_matrix/client/v3/rooms/{encoded_room_id}/state", token=token)
    event_types = {event.get("type") for event in state}
    if "m.room.encryption" not in event_types:
        raise SystemExit(f"FAIL {key}: missing m.room.encryption")
    required_member = required_members.get(key)
    if required_member:
        joined = False
        for event in state:
            if event.get("type") != "m.room.member":
                continue
            if event.get("state_key") != required_member:
                continue
            if event.get("content", {}).get("membership") == "join":
                joined = True
                break
        if not joined:
            raise SystemExit(f"FAIL {key}: {required_member} is not joined")
    member_status = ""
    if required_members.get(key):
        member_status = f" and {required_members[key]} joined"
    print(f"PASS {key}: {room_id} has encryption state{member_status}")
PY
