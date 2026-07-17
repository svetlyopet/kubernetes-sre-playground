#!/usr/bin/env bash
set -euo pipefail

DRY_RUN=false
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=true

echo "Scenario 05: OOMKilled"
echo "======================"

PATCH='{"spec":{"template":{"spec":{"containers":[{"name":"backend","resources":{"limits":{"memory":"32Mi"},"requests":{"memory":"32Mi"}}}]}}}}'

if [[ "${DRY_RUN}" == "true" ]]; then
  echo "[dry-run] Would set backend memory limit to 32Mi"
  exit 0
fi

kubectl -n retail-shop patch deployment backend --type=strategic -p "${PATCH}"

echo
echo "Fault injected. Expected symptoms:"
echo "  - Pods restarting with reason OOMKilled"
echo "  - kubectl describe pod shows Last State: Terminated, Reason: OOMKilled"
echo "  - Intermittent 502/503 from frontend"
