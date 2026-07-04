#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if [ ! -f .env ]; then
  echo ".env is missing. Run ./scripts/bootstrap-server.sh first." >&2
  exit 1
fi

./scripts/provision-bots.sh

set -a
source ./.env
set +a

install -d -m 700 data/rooms

python3 - <<'PY'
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
server_name = os.environ["MATRIX_SERVER_NAME"]
admin_localpart = os.environ["MATRIX_ADMIN_USER"]
admin_password = os.environ["MATRIX_ADMIN_PASSWORD"]
rooms_env = Path("data/rooms/default.env")
admin_env = Path("data/admin.env")
max_retry_seconds = int(os.environ.get("MATRIX_PROVISION_MAX_RETRY_SECONDS", "60"))

desired_rooms = {
    "family": {
        "name": "Dreambau Familie",
        "topic": "Privater Familienraum fuer Dreambau.",
        "invites": [],
    },
    "work": {
        "name": "Dreambau Arbeit",
        "topic": "Privater Arbeitsraum fuer Dreambau.",
        "invites": [],
    },
    "hermes_tasks": {
        "name": "Hermes Aufgaben",
        "topic": "Aufgaben und Rueckfragen fuer KIO Hermes.",
        "invites": [f"@hermes:{server_name}"],
    },
    "openclaw_tasks": {
        "name": "OpenClaw Aufgaben",
        "topic": "Aufgaben und Rueckfragen fuer OpenClaw.",
        "invites": [f"@openclaw:{server_name}"],
    },
}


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


def load_existing():
    rooms = {}
    if not rooms_env.exists():
        return rooms
    for line in rooms_env.read_text().splitlines():
        if "=" not in line or line.startswith("#"):
            continue
        key, value = line.split("=", 1)
        if key.endswith("_ROOM_ID"):
            room_key = key.removesuffix("_ROOM_ID").lower()
            rooms[room_key] = shlex.split(value)[0] if value else ""
    return rooms


def login(localpart, password, device_name):
    body = {
        "type": "m.login.password",
        "identifier": {"type": "m.id.user", "user": localpart},
        "password": password,
        "initial_device_display_name": device_name,
    }
    return request("POST", "/_matrix/client/v3/login", body)["access_token"]


def get_admin_token():
    if admin_env.exists():
        for line in admin_env.read_text().splitlines():
            if line.startswith("MATRIX_ACCESS_TOKEN="):
                value = line.split("=", 1)[1]
                token = shlex.split(value)[0] if value else ""
                if token:
                    return token
    token = login(admin_localpart, admin_password, "Dreambau room provisioning")
    admin_env.write_text(f"MATRIX_ACCESS_TOKEN={shlex.quote(token)}\n")
    admin_env.chmod(0o600)
    return token


def ensure_room(token, key, spec, existing):
    if existing.get(key):
        room_id = existing[key]
        print(f"ok: {spec['name']} already recorded as {room_id}")
    else:
        room = request(
            "POST",
            "/_matrix/client/v3/createRoom",
            {
                "preset": "private_chat",
                "name": spec["name"],
                "topic": spec["topic"],
                "initial_state": [
                    {
                        "type": "m.room.encryption",
                        "state_key": "",
                        "content": {"algorithm": "m.megolm.v1.aes-sha2"},
                    }
                ],
            },
            token,
        )
        room_id = room["room_id"]
        existing[key] = room_id
        print(f"ok: created {spec['name']} as {room_id}")

    encoded_room_id = urllib.parse.quote(room_id, safe="")
    for user_id in spec["invites"]:
        try:
            request("POST", f"/_matrix/client/v3/rooms/{encoded_room_id}/invite", {"user_id": user_id}, token)
            print(f"ok: invited {user_id} to {spec['name']}")
        except RuntimeError as exc:
            text = str(exc)
            if "already in the room" in text or "already invited" in text:
                print(f"ok: {user_id} already has access to {spec['name']}")
            else:
                raise
    return room_id


admin_token = get_admin_token()
existing_rooms = load_existing()

for key, spec in desired_rooms.items():
    ensure_room(admin_token, key, spec, existing_rooms)

for bot_key, room_key in (("hermes", "hermes_tasks"), ("openclaw", "openclaw_tasks")):
    bot_env = Path(f"data/bots/{bot_key}.env")
    if not bot_env.exists():
        continue
    env = {}
    for line in bot_env.read_text().splitlines():
        if "=" in line and not line.startswith("#"):
            key, value = line.split("=", 1)
            env[key] = shlex.split(value)[0] if value else ""
    bot_token = env.get("MATRIX_ACCESS_TOKEN")
    room_id = existing_rooms[room_key]
    if bot_token:
        encoded_room_id = urllib.parse.quote(room_id, safe="")
        try:
            request("POST", f"/_matrix/client/v3/join/{encoded_room_id}", {}, bot_token)
            print(f"ok: {bot_key} joined {desired_rooms[room_key]['name']}")
        except RuntimeError as exc:
            if "already in the room" in str(exc):
                print(f"ok: {bot_key} already joined {desired_rooms[room_key]['name']}")
            else:
                raise

lines = []
for key in desired_rooms:
    env_key = f"{key.upper()}_ROOM_ID"
    lines.append(f"{env_key}={shlex.quote(existing_rooms[key])}")
rooms_env.write_text("\n".join(lines) + "\n")
rooms_env.chmod(0o600)

print(f"rooms: {rooms_env}")
PY
