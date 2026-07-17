#!/usr/bin/env bash
set -euo pipefail

DRY_RUN=false
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=true

echo "Scenario 08: Prometheus Scrape Misconfiguration"
echo "================================================="

PATCH='{"spec":{"endpoints":[{"port":"http","path":"/metrics-wrong","interval":"15s"}]}}'

if [[ "${DRY_RUN}" == "true" ]]; then
  echo "[dry-run] Would patch ServiceMonitor to scrape /metrics-wrong"
  exit 0
fi

kubectl -n retail-shop patch servicemonitor backend --type=merge -p "${PATCH}" 2>/dev/null || \
  kubectl apply -f - <<'EOF'
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: backend
  namespace: retail-shop
  labels:
    release: kube-prometheus-stack
spec:
  selector:
    matchLabels:
      app.kubernetes.io/name: backend
  endpoints:
    - port: http
      path: /metrics-wrong
      interval: 15s
EOF

echo
echo "Fault injected. Expected symptoms:"
echo "  - Application works normally via Ingress"
echo "  - Grafana dashboards show no backend metrics"
echo "  - Prometheus target for backend shows DOWN or 404"
