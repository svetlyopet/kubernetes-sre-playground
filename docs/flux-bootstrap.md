# Flux CD Bootstrap

This guide installs Flux CD v2 and connects it to this GitOps repository for a kubeadm cluster.

## Prerequisites

- `flux` CLI installed ([installation guide](https://fluxcd.io/flux/installation/))
- `kubectl` configured for your cluster
- GitHub/GitLab access to push this repository

## Install Flux Controllers

```bash
flux install
```

Verify:

```bash
flux check
kubectl -n flux-system get pods
```

Expected controllers: `source-controller`, `kustomize-controller`, `helm-controller`, `notification-controller`.

## Bootstrap with GitHub

Replace placeholders with your values:

```bash
export GITHUB_TOKEN=<your-personal-access-token>
export GITHUB_USER=svetlyopet
export GITHUB_REPO=kubernetes-sre-playground

flux bootstrap github \
  --owner="${GITHUB_USER}" \
  --repository="${GITHUB_REPO}" \
  --branch=main \
  --path=clusters/kubeadm \
  --personal
```

This command:
1. Creates a deploy key on the repository
2. Generates `clusters/kubeadm/flux-system/` with GitRepository and Kustomization
3. Commits and pushes Flux manifests to Git
4. Starts reconciling `./clusters/kubeadm`

## Manual Bootstrap (without flux bootstrap)

If you prefer manual setup:

```bash
# 1. Create GitRepository
kubectl apply -f - <<EOF
apiVersion: source.toolkit.fluxcd.io/v1
kind: GitRepository
metadata:
  name: flux-system
  namespace: flux-system
spec:
  interval: 1m
  url: https://github.com/svetlyopet/kubernetes-sre-playground
  ref:
    branch: main
EOF

# 2. Create root Kustomization
kubectl apply -f - <<EOF
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: flux-system
  namespace: flux-system
spec:
  interval: 10m
  path: ./clusters/kubeadm
  prune: true
  sourceRef:
    kind: GitRepository
    name: flux-system
EOF
```

## Reconciliation Order

Flux reconciles in this order:

1. **HelmRepositories** (`infrastructure/sources/`)
2. **infrastructure** Kustomization → metrics-server, local-path, ingress-nginx, observability
3. **apps** Kustomization → retail-shop application (depends on infrastructure)

Monitor progress:

```bash
flux get kustomizations
flux get helmreleases -A
watch kubectl get pods -A
```

First full sync may take 10–15 minutes (Prometheus stack is large).

## Configure Container Images

Before apps sync successfully, build and configure your image registry:

```bash
# Build images
make build-images REGISTRY=your-registry.example.com/sre-playground/ PUSH=true

# Update clusters/kubeadm/apps/kustomization.yaml
images:
  - name: retail-shop-backend
    newName: your-registry.example.com/sre-playground/retail-shop-backend
    newTag: latest
  - name: retail-shop-frontend
    newName: your-registry.example.com/sre-playground/retail-shop-frontend
    newTag: latest
```

Commit and push. Flux will reconcile the new image references.

## Bootstrap Secrets

Secrets are not stored in Git. Apply them after the first sync:

```bash
./scripts/bootstrap-secrets.sh
```

## Suspend / Resume Reconciliation

When running break/fix scenarios, suspend Flux to prevent it from reverting injected faults:

```bash
flux suspend kustomization apps -n flux-system
# ... practice scenario ...
flux resume kustomization apps -n flux-system
```

## Useful Commands

```bash
# Force reconciliation
flux reconcile source git flux-system
flux reconcile kustomization infrastructure --with-source
flux reconcile kustomization apps --with-source

# View events
flux events

# Check Helm release status
flux get helmreleases -A
```

## Troubleshooting

| Issue | Resolution |
|-------|------------|
| `GitRepository not ready` | Check deploy key, repo URL, branch name |
| HelmRelease stuck | `flux logs --level=error`, check chart version |
| Apps Kustomization fails | Ensure infrastructure is Ready first |
| ImagePullBackOff | Verify registry access from all nodes, update image names |
