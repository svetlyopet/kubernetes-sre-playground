#!/usr/bin/env bash
set -euo pipefail

DRY_RUN=false
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=true

echo "Scenario 02: ConfigMap Typo"
echo "============================"

if [[ "${DRY_RUN}" == "true" ]]; then
  echo "[dry-run] Would patch backend-config DB_HOST to postgresql.invalid"
  exit 0
fi

kubectl -n retail-shop patch configmap backend-config \
  --type merge -p '{"data":{"DB_HOST":"postgresql.invalid"}}'

kubectl -n retail-shop rollout restart deployment/backend
kubectl -n retail-shop rollout status deployment/backend --timeout=120s || true

echo
echo "Fault injected. Expected symptoms:"
echo "  - Backend pods in CrashLoopBackOff or Running but not Ready"
echo "  - Logs show database connection / DNS resolution errors"
echo "  - Readiness probe failing on /ready"
