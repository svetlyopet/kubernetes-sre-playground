#!/usr/bin/env bash
set -euo pipefail

kubectl apply -f - <<'EOF'
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: backend
  namespace: retail-shop
  labels:
    app.kubernetes.io/name: backend
    release: kube-prometheus-stack
spec:
  selector:
    matchLabels:
      app.kubernetes.io/name: backend
  namespaceSelector:
    matchNames:
      - retail-shop
  endpoints:
    - port: http
      path: /metrics
      interval: 15s
EOF

echo "ServiceMonitor restored. Wait ~30s for Prometheus to rescrape."
