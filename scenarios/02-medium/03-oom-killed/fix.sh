#!/usr/bin/env bash
set -euo pipefail

PATCH='{"spec":{"template":{"spec":{"containers":[{"name":"backend","resources":{"limits":{"memory":"128Mi","cpu":"200m"},"requests":{"memory":"64Mi","cpu":"50m"}}}]}}}}'

kubectl -n retail-shop patch deployment backend --type=strategic -p "${PATCH}"
kubectl -n retail-shop rollout status deployment/backend --timeout=120s
echo "Backend memory limits restored to 128Mi"
