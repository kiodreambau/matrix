#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if command -v kubectl >/dev/null 2>&1; then
  kubectl apply -f k8s/dreambau-matrix.yaml
  exit 0
fi

remote="${DREAMBAU_SSH_HOST:-dreambau-root}"
tmp="/tmp/dreambau-matrix.yaml"

scp k8s/dreambau-matrix.yaml "$remote:$tmp" >/dev/null
ssh "$remote" "kubectl apply -f '$tmp'"
