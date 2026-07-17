#!/usr/bin/env bash
set -euo pipefail

DRY_RUN=false
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=true

echo "Scenario 04: Secret Credential Mismatch"
echo "========================================"

if [[ "${DRY_RUN}" == "true" ]]; then
  echo "[dry-run] Would patch backend-db-credentials with wrong password"
  exit 0
fi

kubectl -n retail-shop patch secret backend-db-credentials \
  --type merge -p '{"stringData":{"DB_PASSWORD":"wrong-password"}}'

kubectl -n retail-shop rollout restart deployment/backend
kubectl -n retail-shop rollout status deployment/backend --timeout=120s || true

echo
echo "Fault injected. Expected symptoms:"
echo "  - Backend logs show authentication failed for database user"
echo "  - Readiness probe failing"
echo "  - db_connection_errors_total metric increasing"
