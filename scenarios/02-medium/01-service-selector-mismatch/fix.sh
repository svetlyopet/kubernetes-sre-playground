#!/usr/bin/env bash
set -euo pipefail

kubectl -n retail-shop patch service backend \
  --type merge -p '{"spec":{"selector":{"app.kubernetes.io/name":"backend"}}}'
echo "Backend service selector restored"
