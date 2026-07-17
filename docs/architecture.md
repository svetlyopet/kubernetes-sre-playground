# Architecture

The Kubernetes SRE Playground deploys a 3-tier web application with a full observability stack on a self-managed kubeadm cluster, delivered via Flux CD GitOps.

## Component Overview

```mermaid
flowchart TB
  User[User Browser] --> Ingress[ingress-nginx NodePort :30080]
  Ingress --> Frontend[frontend Deployment x2]
  Frontend --> Backend[backend Deployment x2]
  Backend --> PostgreSQL[postgresql StatefulSet]
  Backend --> Metrics[/metrics endpoint]
  Metrics --> Prometheus[Prometheus]
  Promtail[Promtail] --> Loki[Loki]
  Backend --> Promtail
  Prometheus --> Grafana[Grafana]
  Loki --> Grafana
```

## Namespaces

| Namespace | Contents |
|-----------|----------|
| `retail-shop` | Frontend, backend, PostgreSQL, Ingress, app ConfigMaps/Secrets |
| `observability` | Prometheus, Grafana, Alertmanager, Loki, Promtail |
| `ingress-nginx` | NGINX Ingress Controller |
| `flux-system` | Flux controllers, HelmReleases, GitRepository |

## Application Tier

### Frontend (Presentation)

- **Image:** `retail-shop-frontend`
- **Tech:** nginx + static HTML/JS
- **Port:** 8080 (Service port 80)
- **Config:** `frontend-config` ConfigMap (`BACKEND_URL`)
- **Endpoints:** `/`, `/health`, proxies `/api/*` to backend

### Backend (Application)

- **Image:** `retail-shop-backend`
- **Tech:** Go HTTP server
- **Port:** 8080
- **Config:** `backend-config` ConfigMap + `backend-db-credentials` Secret
- **Endpoints:**
  - `GET /health` — liveness (process up)
  - `GET /ready` — readiness (DB connectivity)
  - `GET /api/products` — product list JSON
  - `GET /metrics` — Prometheus metrics

### PostgreSQL (Data)

- **Image:** `postgres:16-alpine`
- **Storage:** 1Gi PVC via `local-path` StorageClass
- **Config:** `postgresql-config` ConfigMap (init SQL), `postgresql-credentials` Secret
- **Service:** Headless ClusterIP `postgresql:5432`

## Observability

| Signal | Tool | Collection |
|--------|------|------------|
| Metrics | Prometheus (kube-prometheus-stack) | ServiceMonitor scrapes backend `/metrics`; node-exporter on all nodes |
| Dashboards | Grafana | Sidecar loads `retail-shop-overview` dashboard |
| Logs | Loki + Promtail | Promtail DaemonSet on all nodes |
| Alerts | Alertmanager | PrometheusRules: BackendDown, HighErrorRate, DatabaseConnectionErrors |

### Key Metrics

- `http_requests_total{path, method, code}` — request counter
- `db_connection_errors_total` — database connection failures
- `kube_pod_container_status_restarts_total` — pod restarts (infra metric)

## GitOps Flow

```mermaid
flowchart LR
  Git[Git Repository] --> Flux[Flux GitRepository]
  Flux --> InfraK[infrastructure Kustomization]
  Flux --> AppsK[apps Kustomization]
  InfraK --> InfraPath[infrastructure/]
  AppsK --> AppsPath[clusters/kubeadm/apps/]
  AppsPath --> Manifests[manifests/base/]
```

1. **infrastructure** Kustomization syncs cluster add-ons and observability (HelmReleases)
2. **apps** Kustomization syncs the retail-shop application (depends on infrastructure)

## Network Path

```
Internet/Node IP:30080
  → ingress-nginx
  → frontend:80
  → backend:8080 (via nginx proxy /api/)
  → postgresql:5432
```

## Healthy State Checklist

```bash
# All pods running
kubectl get pods -n retail-shop
kubectl get pods -n observability
kubectl get pods -n ingress-nginx

# Endpoints populated
kubectl get endpoints -n retail-shop

# Application responds
curl http://<node-ip>:30080/
curl http://<node-ip>:30080/api/products

# Metrics available (port-forward)
kubectl port-forward -n observability svc/kube-prometheus-stack-prometheus 9090:9090
# Query: http_requests_total{namespace="retail-shop"}

# Grafana accessible (add grafana.local to /etc/hosts pointing to node IP)
curl -H "Host: grafana.local" http://<node-ip>:30080/
```

Expected pod count in `retail-shop`:
- 2x frontend
- 2x backend
- 1x postgresql

## Storage Dependencies

PostgreSQL requires the `local-path` StorageClass (installed by infrastructure Kustomization). On kubeadm clusters without cloud CSI drivers, local-path-provisioner provides dynamic PVC provisioning using node-local storage.
