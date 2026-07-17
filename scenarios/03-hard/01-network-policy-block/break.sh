#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DRY_RUN=false
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=true

echo "Scenario 07: NetworkPolicy Block"
echo "================================="

if [[ "${DRY_RUN}" == "true" ]]; then
  echo "[dry-run] Would apply NetworkPolicy blocking backend to postgres traffic"
  exit 0
fi

kubectl apply -f "${ROOT_DIR}/manifests/networkpolicy.yaml"

echo
echo "Fault injected. Expected symptoms:"
echo "  - Backend logs show database connection timeouts"
echo "  - /ready endpoint fails"
echo "  - PostgreSQL pod is Running; connectivity blocked by policy"
