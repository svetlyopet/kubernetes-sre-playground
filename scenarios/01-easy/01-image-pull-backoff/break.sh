#!/usr/bin/env bash
set -euo pipefail

DRY_RUN=false
if [[ "${1:-}" == "--dry-run" ]]; then
  DRY_RUN=true
fi

NAMESPACE=retail-shop
DEPLOYMENT=backend

echo "Scenario 01: Image Pull Backoff"
echo "================================"

if ! kubectl -n "${NAMESPACE}" get deployment "${DEPLOYMENT}" >/dev/null 2>&1; then
  echo "ERROR: deployment/${DEPLOYMENT} not found in ${NAMESPACE}"
  exit 1
fi

PATCH='{"spec":{"template":{"spec":{"containers":[{"name":"backend","image":"retail-shop-backend:does-not-exist-v99"}]}}}}'

if [[ "${DRY_RUN}" == "true" ]]; then
  echo "[dry-run] Would patch deployment/${DEPLOYMENT} with invalid image tag"
  exit 0
fi

kubectl -n "${NAMESPACE}" patch deployment "${DEPLOYMENT}" --type=strategic -p "${PATCH}"

echo
echo "Fault injected. Expected symptoms:"
echo "  - Pods in ImagePullBackOff or ErrImagePull state"
echo "  - kubectl describe pod shows 'Failed to pull image'"
echo "  - Backend service unavailable"
echo
echo "Investigate with:"
echo "  kubectl get pods -n ${NAMESPACE}"
echo "  kubectl describe pod -n ${NAMESPACE} -l app.kubernetes.io/name=backend"
