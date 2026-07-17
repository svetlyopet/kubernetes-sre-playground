#!/usr/bin/env bash
set -euo pipefail

PATCH='{"spec":{"template":{"spec":{"containers":[{"name":"backend","readinessProbe":{"httpGet":{"path":"/ready","port":"http"},"initialDelaySeconds":5,"periodSeconds":5}}}]}}}}'

kubectl -n retail-shop patch deployment backend --type=strategic -p "${PATCH}"
kubectl -n retail-shop rollout status deployment/backend --timeout=120s
echo "Readiness probe restored to /ready"
