#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "Restoring baseline (healthy) cluster state..."

# Reconcile Flux kustomizations
if kubectl -n flux-system get kustomization infrastructure >/dev/null 2>&1; then
  flux reconcile kustomization infrastructure --with-source || true
  flux reconcile kustomization apps --with-source || true
fi

# Re-apply secrets (may have been changed by scenarios)
"${ROOT_DIR}/scripts/bootstrap-secrets.sh"

# Apply baseline manifests directly as fallback
kubectl apply -k "${ROOT_DIR}/manifests/base"
kubectl apply -k "${ROOT_DIR}/infrastructure/observability" 2>/dev/null || true

# Remove common scenario artifacts
kubectl -n retail-shop delete networkpolicy --all --ignore-not-found
kubectl -n retail-shop delete servicemonitor backend --ignore-not-found 2>/dev/null || true

# Reset deployments to known-good image tags if env file exists
if [[ -f "${ROOT_DIR}/clusters/kubeadm/images.env" ]]; then
  # shellcheck disable=SC1091
  source "${ROOT_DIR}/clusters/kubeadm/images.env"
  kubectl -n retail-shop set image deployment/backend \
    backend="${REGISTRY}retail-shop-backend:${BACKEND_TAG:-latest}" || true
  kubectl -n retail-shop set image deployment/frontend \
    frontend="${REGISTRY}retail-shop-frontend:${FRONTEND_TAG:-latest}" || true
fi

echo "Waiting for retail-shop pods..."
kubectl -n retail-shop rollout status deployment/backend --timeout=180s || true
kubectl -n retail-shop rollout status deployment/frontend --timeout=180s || true
kubectl -n retail-shop rollout status statefulset/postgresql --timeout=180s || true

echo "Baseline restore complete. Verify with: kubectl get pods -n retail-shop"
