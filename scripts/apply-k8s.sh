#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
kubectl apply -f k8s/dreambau-matrix.yaml

