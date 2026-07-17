# Kubernetes SRE Playground

A hands-on GitOps repository for practicing Kubernetes Site Reliability Engineering on a **self-managed kubeadm cluster**. Deploy a 3-tier application with a full observability stack, then break things on purpose and fix them like a production SRE.

## What's Inside

- **3-tier application** — nginx frontend, Go backend API, PostgreSQL database
- **Observability stack** — Prometheus, Grafana, Loki, Alertmanager via kube-prometheus-stack
- **Flux CD GitOps** — declarative deployment from this repository
- **8 break/fix scenarios** — escalating difficulty from ImagePullBackOff to Prometheus scrape misconfiguration
- **Scripts & runbooks** — automated fault injection, baseline reset, tiered hints, and solutions

## Architecture

```
[Browser] → ingress-nginx (:30080) → frontend → backend → PostgreSQL
                                              ↓
                                    Prometheus / Loki → Grafana
```

See [docs/architecture.md](docs/architecture.md) for details.

## Quick Start

### 1. Prerequisites

You need a running kubeadm cluster with kubectl access. See [docs/prerequisites-kubeadm.md](docs/prerequisites-kubeadm.md).

```bash
./scripts/validate-cluster.sh
```

### 2. Install Flux CD

```bash
flux install
flux bootstrap github --owner=<you> --repository=kubernetes-sre-playground \
  --branch=main --path=clusters/kubeadm --personal
```

See [docs/flux-bootstrap.md](docs/flux-bootstrap.md) for full instructions.

### 3. Build and Push Container Images

```bash
make build-images REGISTRY=your-registry/ PUSH=true
```

Update image names in [clusters/kubeadm/apps/kustomization.yaml](clusters/kubeadm/apps/kustomization.yaml), commit, and push.

### 4. Bootstrap Secrets

```bash
cp secrets/templates/retail-shop.env.template secrets/templates/retail-shop.env
cp secrets/templates/observability.env.template secrets/templates/observability.env
./scripts/bootstrap-secrets.sh
```

### 5. Verify Deployment

```bash
kubectl get pods -n retail-shop
kubectl get pods -n observability

# Access the app (replace NODE_IP)
curl http://NODE_IP:30080/
curl http://NODE_IP:30080/api/products
```

Add `grafana.local` to `/etc/hosts` pointing to your node IP, then open Grafana via ingress.

## Local Development (without Kubernetes)

Run the application stack locally with Docker Compose:

```bash
make compose-up
# Frontend: http://localhost:8081
# Backend:  http://localhost:8080/api/products
```

## SRE Scenarios

| Scenario | Difficulty |
|----------|------------|
| [Image Pull Backoff](scenarios/01-easy/01-image-pull-backoff/) | Easy |
| [ConfigMap Typo](scenarios/01-easy/02-configmap-typo/) | Easy |
| [Service Selector Mismatch](scenarios/02-medium/01-service-selector-mismatch/) | Medium |
| [Secret Credential Mismatch](scenarios/02-medium/02-secret-credential-mismatch/) | Medium |
| [OOMKilled](scenarios/02-medium/03-oom-killed/) | Medium |
| [Broken Readiness Probe](scenarios/02-medium/04-broken-readiness-probe/) | Medium |
| [NetworkPolicy Block](scenarios/03-hard/01-network-policy-block/) | Hard |
| [Prometheus Scrape Misconfig](scenarios/03-hard/02-prometheus-scrape-misconfig/) | Hard |

```bash
# Run a scenario
./scripts/deploy-baseline.sh                          # ensure healthy state
flux suspend kustomization apps -n flux-system        # optional: prevent Flux revert
./scenarios/02-medium/01-service-selector-mismatch/break.sh       # inject fault
# ... troubleshoot and fix ...
./scripts/reset-scenario.sh scenarios/02-medium/01-service-selector-mismatch  # or fix manually
```

Full catalog: [scenarios/README.md](scenarios/README.md)

## Repository Layout

```
├── apps/                  # Application source code and Dockerfiles
├── clusters/kubeadm/      # Flux CD cluster entry point
├── infrastructure/        # Cluster add-ons and observability (HelmReleases)
├── manifests/base/        # Retail shop Kustomize base
├── scenarios/             # Break/fix exercises
├── scripts/               # Bootstrap, validation, and reset scripts
├── secrets/templates/     # Secret templates (not committed with real values)
└── docs/                  # Architecture and setup guides
```

## Makefile Targets

```bash
make help              # List available targets
make build-images      # Build container images
make bootstrap-secrets # Apply secrets to cluster
make validate-cluster  # Check prerequisites
make deploy-baseline   # Restore healthy state
make kustomize-build   # Validate all Kustomize overlays
make compose-up        # Run locally with Docker Compose
```

## License

MIT — see [LICENSE](LICENSE).
