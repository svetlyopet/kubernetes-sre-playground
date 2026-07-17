#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

if [[ -f "${ROOT_DIR}/clusters/kubeadm/images.env" ]]; then
  # shellcheck disable=SC1091
  source "${ROOT_DIR}/clusters/kubeadm/images.env"
  IMAGE="${REGISTRY}retail-shop-backend:${BACKEND_TAG:-latest}"
else
  IMAGE="retail-shop-backend:latest"
fi

kubectl -n retail-shop set image deployment/backend backend="${IMAGE}"
kubectl -n retail-shop rollout status deployment/backend --timeout=120s
echo "Backend image restored to ${IMAGE}"
