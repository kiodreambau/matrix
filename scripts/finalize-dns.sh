#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

expected_ip="${DREAMBAU_SERVER_IP:-46.225.160.119}"
remote="${DREAMBAU_SSH_HOST:-dreambau-root}"
timeout_seconds="${DREAMBAU_DNS_TIMEOUT_SECONDS:-1800}"

deadline=$((SECONDS + timeout_seconds))

wait_for_a_record() {
  local host="$1"
  local required_ip="$2"

  echo "Waiting for $host A -> $required_ip"
  while [ "$SECONDS" -lt "$deadline" ]; do
    values="$(dig +short "$host" A | sort -u | tr '\n' ' ')"
    if printf '%s\n' "$values" | grep -q "\\b$required_ip\\b"; then
      echo "ok: $host A contains $required_ip"
      return 0
    fi
    echo "not ready: $host got ${values:-<empty>}"
    sleep 15
  done

  echo "Timed out waiting for $host A -> $required_ip" >&2
  return 1
}

wait_for_k8s_certificate() {
  local certificate="$1"

  echo "Waiting for Kubernetes certificate $certificate"
  while [ "$SECONDS" -lt "$deadline" ]; do
    if ssh "$remote" "kubectl get certificate '$certificate' -n matrix -o jsonpath='{.status.conditions[?(@.type==\"Ready\")].status}' 2>/dev/null" | grep -q True; then
      echo "ok: certificate $certificate is ready"
      return 0
    fi
    ssh "$remote" "kubectl get certificate,order,challenge -n matrix -o wide | sed -n '1,160p'" || true
    sleep 15
  done

  echo "Timed out waiting for certificate $certificate" >&2
  return 1
}

wait_for_https() {
  local url="$1"

  echo "Waiting for $url"
  while [ "$SECONDS" -lt "$deadline" ]; do
    if curl --max-time 15 -fsS "$url" >/dev/null; then
      echo "ok: $url"
      return 0
    fi
    sleep 15
  done

  echo "Timed out waiting for $url" >&2
  return 1
}

wait_for_a_record matrix.dreambau.com "$expected_ip"
wait_for_a_record chat.dreambau.com "$expected_ip"
wait_for_a_record element.dreambau.com "$expected_ip"
wait_for_a_record dreambau.com "$expected_ip"

./scripts/apply-k8s.sh
./scripts/apply-root-discovery.sh

wait_for_k8s_certificate matrix-dreambau-com-tls
wait_for_k8s_certificate chat-dreambau-com-tls
wait_for_k8s_certificate element-dreambau-com-tls
wait_for_k8s_certificate dreambau-com-tls

wait_for_https https://matrix.dreambau.com/_matrix/client/versions
wait_for_https https://chat.dreambau.com/config.json
wait_for_https https://element.dreambau.com/config.json
wait_for_https https://dreambau.com/.well-known/matrix/client
wait_for_https https://dreambau.com/.well-known/matrix/server

./scripts/check-public-readiness.sh

echo "DNS and Matrix discovery finalization complete."
