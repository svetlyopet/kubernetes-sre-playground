#!/usr/bin/env bash
set -euo pipefail

kubectl -n retail-shop delete networkpolicy deny-backend-to-postgres --ignore-not-found
kubectl -n retail-shop rollout restart deployment/backend
kubectl -n retail-shop rollout status deployment/backend --timeout=120s
echo "NetworkPolicy removed and backend restarted"
