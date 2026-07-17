#!/usr/bin/env bash
set -euo pipefail

DRY_RUN=false
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=true

echo "Scenario 03: Service Selector Mismatch"
echo "======================================="

if [[ "${DRY_RUN}" == "true" ]]; then
  echo "[dry-run] Would patch backend Service selector to wrong label"
  exit 0
fi

kubectl -n retail-shop patch service backend \
  --type merge -p '{"spec":{"selector":{"app.kubernetes.io/name":"backend-wrong"}}}'

echo
echo "Fault injected. Expected symptoms:"
echo "  - kubectl get endpoints backend -n retail-shop shows no addresses"
echo "  - Frontend returns 502 Bad Gateway for /api/products"
echo "  - Backend pods are Running and Ready"
