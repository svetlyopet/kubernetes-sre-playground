#!/usr/bin/env bash
set -euo pipefail

kubectl -n retail-shop patch configmap backend-config \
  --type merge -p '{"data":{"DB_HOST":"postgresql"}}'
kubectl -n retail-shop rollout restart deployment/backend
kubectl -n retail-shop rollout status deployment/backend --timeout=120s
echo "DB_HOST restored to postgresql"
