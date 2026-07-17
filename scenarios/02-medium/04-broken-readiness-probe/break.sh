#!/usr/bin/env bash
set -euo pipefail

DRY_RUN=false
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=true

echo "Scenario 06: Broken Readiness Probe"
echo "===================================="

PATCH='{"spec":{"template":{"spec":{"containers":[{"name":"backend","readinessProbe":{"httpGet":{"path":"/healthz","port":"http"}}}]}}}}'

if [[ "${DRY_RUN}" == "true" ]]; then
  echo "[dry-run] Would change readiness probe path to /healthz"
  exit 0
fi

kubectl -n retail-shop patch deployment backend --type=strategic -p "${PATCH}"

echo
echo "Fault injected. Expected symptoms:"
echo "  - Pods Running but 0/1 Ready"
echo "  - Service endpoints empty despite running containers"
echo "  - curl to Service fails; direct pod port-forward to /ready works"
