#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

RETAIL_ENV="${ROOT_DIR}/secrets/templates/retail-shop.env"
OBS_ENV="${ROOT_DIR}/secrets/templates/observability.env"

if [[ ! -f "${RETAIL_ENV}" ]]; then
  cp "${ROOT_DIR}/secrets/templates/retail-shop.env.template" "${RETAIL_ENV}"
  echo "Created ${RETAIL_ENV} from template (edit passwords before production use)"
fi

if [[ ! -f "${OBS_ENV}" ]]; then
  cp "${ROOT_DIR}/secrets/templates/observability.env.template" "${OBS_ENV}"
  echo "Created ${OBS_ENV} from template"
fi

# shellcheck disable=SC1090
source "${RETAIL_ENV}"
# shellcheck disable=SC1090
source "${OBS_ENV}"

kubectl apply -f - <<EOF
apiVersion: v1
kind: Secret
metadata:
  name: backend-db-credentials
  namespace: retail-shop
type: Opaque
stringData:
  DB_USER: ${DB_USER}
  DB_PASSWORD: ${DB_PASSWORD}
---
apiVersion: v1
kind: Secret
metadata:
  name: postgresql-credentials
  namespace: retail-shop
type: Opaque
stringData:
  POSTGRES_USER: ${POSTGRES_USER}
  POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
  POSTGRES_DB: ${POSTGRES_DB}
EOF

kubectl create namespace observability --dry-run=client -o yaml | kubectl apply -f -

kubectl apply -f - <<EOF
apiVersion: v1
kind: Secret
metadata:
  name: grafana-admin
  namespace: observability
type: Opaque
stringData:
  admin-user: ${GRAFANA_ADMIN_USER}
  admin-password: ${GRAFANA_ADMIN_PASSWORD}
EOF

echo "Secrets applied to retail-shop and observability namespaces."
