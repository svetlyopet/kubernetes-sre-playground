#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
"${ROOT_DIR}/scripts/bootstrap-secrets.sh"
kubectl -n retail-shop rollout restart deployment/backend
kubectl -n retail-shop rollout status deployment/backend --timeout=120s
echo "Database credentials restored from bootstrap secrets"
