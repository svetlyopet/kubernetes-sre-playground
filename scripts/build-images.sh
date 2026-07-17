#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REGISTRY="${REGISTRY:-localhost:5001/}"
BACKEND_TAG="${BACKEND_TAG:-latest}"
FRONTEND_TAG="${FRONTEND_TAG:-latest}"

BACKEND_IMAGE="${REGISTRY}retail-shop-backend:${BACKEND_TAG}"
FRONTEND_IMAGE="${REGISTRY}retail-shop-frontend:${FRONTEND_TAG}"

echo "Building backend image: ${BACKEND_IMAGE}"
docker build -t "${BACKEND_IMAGE}" "${ROOT_DIR}/apps/backend"

echo "Building frontend image: ${FRONTEND_IMAGE}"
docker build -t "${FRONTEND_IMAGE}" "${ROOT_DIR}/apps/frontend"

if [[ "${PUSH:-false}" == "true" ]]; then
  echo "Pushing images..."
  docker push "${BACKEND_IMAGE}"
  docker push "${FRONTEND_IMAGE}"
fi

echo
echo "Images built successfully."
echo "Set these in clusters/kubeadm/apps/kustomization.yaml:"
echo "  retail-shop-backend  -> ${REGISTRY}retail-shop-backend:${BACKEND_TAG}"
echo "  retail-shop-frontend -> ${REGISTRY}retail-shop-frontend:${FRONTEND_TAG}"
