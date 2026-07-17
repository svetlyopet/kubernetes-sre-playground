#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

pass=0
fail=0

check() {
  local name="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    echo -e "${GREEN}[OK]${NC} ${name}"
    pass=$((pass + 1))
  else
    echo -e "${RED}[FAIL]${NC} ${name}"
    fail=$((fail + 1))
  fi
}

echo "Validating kubeadm cluster prerequisites..."
echo

check "kubectl connectivity" kubectl cluster-info
check "metrics-server deployment" kubectl -n kube-system get deployment metrics-server
check "metrics-server functional" kubectl top nodes
check "local-path storage class" kubectl get storageclass local-path
check "ingress-nginx controller" kubectl -n ingress-nginx get deployment ingress-nginx-controller
check "flux controllers" kubectl -n flux-system get deployment source-controller
check "flux kustomize controller" kubectl -n flux-system get deployment kustomize-controller
check "flux helm controller" kubectl -n flux-system get deployment helm-controller

echo
if [[ "${fail}" -gt 0 ]]; then
  echo -e "${RED}${fail} check(s) failed.${NC} See docs/prerequisites-kubeadm.md"
  exit 1
fi

echo -e "${GREEN}All ${pass} checks passed.${NC} Cluster is ready for deployment."
