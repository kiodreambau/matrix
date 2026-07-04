#!/usr/bin/env bash
set -euo pipefail

expected_ip="${DREAMBAU_SERVER_IP:-46.225.160.119}"
failures=0

pass() {
  printf 'PASS %s\n' "$*"
}

fail() {
  printf 'FAIL %s\n' "$*" >&2
  failures=$((failures + 1))
}

check_dns_a() {
  local name="$1"
  local expected="$2"
  local values

  values="$(dig +short "$name" A | sort -u | tr '\n' ' ')"
  if printf '%s\n' "$values" | grep -q "\\b$expected\\b"; then
    pass "$name A contains $expected"
  else
    fail "$name A missing $expected; got: ${values:-<empty>}"
  fi
}

check_https_status() {
  local url="$1"
  local expected_status="${2:-200}"
  local status

  status="$(curl --max-time 15 -sS -o /tmp/matrix-readiness-body -w '%{http_code}' "$url" || true)"
  if [ "$status" = "$expected_status" ]; then
    pass "$url -> HTTP $status"
  else
    fail "$url -> HTTP ${status:-curl failed}, expected $expected_status"
  fi
}

check_json_contains() {
  local url="$1"
  local needle="$2"

  if curl --max-time 15 -fsS "$url" | grep -Fq "$needle"; then
    pass "$url contains $needle"
  else
    fail "$url does not contain $needle"
  fi
}

check_dns_a matrix.dreambau.com "$expected_ip"
check_dns_a chat.dreambau.com "$expected_ip"
check_dns_a element.dreambau.com "$expected_ip"

check_https_status https://matrix.dreambau.com/_matrix/client/versions
check_json_contains https://chat.dreambau.com/config.json '"brand": "Dreambau Chat"'
check_https_status https://element.dreambau.com/config.json

check_json_contains https://dreambau.com/.well-known/matrix/client '"base_url":"https://matrix.dreambau.com"'
check_json_contains https://dreambau.com/.well-known/matrix/server '"m.server":"matrix.dreambau.com:443"'

if [ "$failures" -eq 0 ]; then
  echo "All public Matrix readiness checks passed."
else
  echo "$failures public Matrix readiness check(s) failed." >&2
  exit 1
fi
