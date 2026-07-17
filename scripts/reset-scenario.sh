#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <scenario-directory>"
  echo "Example: $0 scenarios/01-easy/01-image-pull-backoff"
  exit 1
fi

SCENARIO_DIR="$1"
if [[ ! -d "${SCENARIO_DIR}" ]]; then
  SCENARIO_DIR="${ROOT_DIR}/${1}"
fi

if [[ ! -d "${SCENARIO_DIR}" ]]; then
  echo "Scenario directory not found: $1"
  exit 1
fi

if [[ -x "${SCENARIO_DIR}/fix.sh" ]]; then
  echo "Running fix for $(basename "${SCENARIO_DIR}")..."
  exec "${SCENARIO_DIR}/fix.sh"
fi

echo "No fix.sh found in ${SCENARIO_DIR}. Run scripts/deploy-baseline.sh instead."
exit 1
