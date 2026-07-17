# kubeadm Cluster Prerequisites

This playground targets a **self-managed Kubernetes cluster** created with kubeadm on virtual machines — not EKS, GKE, or AKS. The following add-ons must be installed before Flux syncs workloads.

## Minimum Requirements

| Requirement | Version |
|-------------|---------|
| Kubernetes | 1.28+ |
| Nodes | 1 control plane + 1+ workers (single-node works for most scenarios) |
| CPU | 4 cores total |
| Memory | 8 GB RAM total |
| Disk | 20 GB free |

## Required Add-ons

### 1. kubectl and cluster access

Ensure `kubectl cluster-info` works from your workstation.

### 2. metrics-server

Required for `kubectl top` and resource visibility.

```bash
kubectl apply -k infrastructure/metrics-server/
```

The overlay includes `--kubelet-insecure-tls` for kubeadm clusters using self-signed kubelet certificates.

Verify:

```bash
kubectl top nodes
```

### 3. local-path-provisioner

Provides dynamic PVC provisioning for PostgreSQL.

```bash
kubectl apply -k infrastructure/local-path-provisioner/
```

Verify:

```bash
kubectl get storageclass local-path
```

### 4. ingress-nginx

Exposes the application via NodePort (no cloud load balancer needed).

After Flux deploys infrastructure, ingress-nginx listens on:
- **HTTP:** NodePort `30080`
- **HTTPS:** NodePort `30443`

Manual install (before Flux):

```bash
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-nginx --create-namespace \
  --set controller.service.type=NodePort \
  --set controller.service.nodePorts.http=30080 \
  --set controller.service.nodePorts.https=30443
```

### 5. Flux CD v2

See [flux-bootstrap.md](flux-bootstrap.md) for installation.

Verify:

```bash
flux check
kubectl -n flux-system get pods
```

## Validation Script

Run the automated prerequisite check:

```bash
./scripts/validate-cluster.sh
```

All checks must pass before deploying the playground.

## kubeadm-Specific Notes

### No cloud LoadBalancer

Services of type `LoadBalancer` stay in `Pending` state. This playground uses:
- **NodePort** for ingress-nginx (port 30080)
- **ClusterIP** for internal services

Access the app: `http://<any-node-ip>:30080/`

### Self-signed kubelet certificates

metrics-server may fail without `--kubelet-insecure-tls`. The provided overlay handles this.

### Storage

Without a cloud CSI driver, PostgreSQL uses `local-path` StorageClass. Data is stored on the node where the pod runs. This is fine for a learning environment but not for production HA.

### Single-node clusters

All components run on one node. Multi-node scenarios (node cordon, worker failure) require additional worker nodes.

## Optional: Local Container Registry

For air-gapped or local-only image workflows:

```bash
docker run -d -p 5001:5000 --name registry registry:2
```

Configure containerd on each node to allow insecure registry `localhost:5001` (or your registry host), then:

```bash
make build-images REGISTRY=localhost:5001/ PUSH=true
```

## Troubleshooting Prerequisites

| Symptom | Fix |
|---------|-----|
| `kubectl top` fails | Install/restart metrics-server |
| PVC stuck Pending | Install local-path-provisioner |
| Cannot reach app on :30080 | Check ingress-nginx NodePort and firewall |
| Flux pods CrashLoop | Run `flux check`, verify Git credentials |
