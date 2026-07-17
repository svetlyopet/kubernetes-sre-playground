# Scenario Catalog

Hands-on break/fix exercises for Kubernetes SRE practice. Each scenario injects a realistic production fault into the **Retail Shop** 3-tier application running on your kubeadm cluster.

## Before You Start

1. Deploy the baseline stack (see [root README](../README.md))
2. Verify healthy state: `kubectl get pods -n retail-shop`
3. Run a scenario's `break.sh`, troubleshoot without reading the solution, then compare with the README

## Reset Between Scenarios

```bash
./scripts/deploy-baseline.sh
```

Or fix a single scenario:

```bash
./scripts/reset-scenario.sh scenarios/01-image-pull-backoff
```

## Difficulty Guide

| Scenario | Difficulty | Skills Tested |
|----------|------------|---------------|
| [Image Pull Backoff](01-easy/01-image-pull-backoff/) | Easy | Pod events, image tags, `describe` |
| [ConfigMap Typo](01-easy/02-configmap-typo/) | Easy | ConfigMaps, logs, CrashLoopBackOff |
| [Service Selector Mismatch](02-medium/01-service-selector-mismatch/) | Medium | Services, endpoints, networking |
| [Secret Credential Mismatch](02-medium/02-secret-credential-mismatch/) | Medium | Secrets, DB auth, metrics |
| [OOMKilled](02-medium/03-oom-killed/) | Medium | Resource limits, OOM, restarts |
| [Broken Readiness Probe](02-medium/04-broken-readiness-probe/) | Medium-Hard | Probes, Ready vs Running |
| [NetworkPolicy Block](03-hard/01-network-policy-block/) | Hard | NetworkPolicy, connectivity |
| [Prometheus Scrape Misconfig](03-hard/02-prometheus-scrape-misconfig/) | Hard | ServiceMonitor, observability |

## Recommended Progression

**Beginner (01–02):** Pod status, logs, ConfigMaps  
**Intermediate (03–05):** Networking, secrets, resource management  
**Advanced (06–08):** Probes, network policy, monitoring stack

## Scenario Workflow

```bash
# 1. Ensure baseline is healthy
./scripts/deploy-baseline.sh

# 2. Break something
./scenarios/03-service-selector-mismatch/break.sh

# 3. Investigate (examples)
kubectl get pods,svc,endpoints -n retail-shop
kubectl logs -n retail-shop -l app.kubernetes.io/name=backend

# 4. Fix manually, then verify
curl http://<node-ip>:30080/

# 5. Compare with README solution (only after attempting fix)
cat scenarios/02-medium/01-service-selector-mismatch/README.md
```

## Dry Run

Every `break.sh` supports `--dry-run` to preview changes without applying them:

```bash
./scenarios/05-oom-killed/break.sh --dry-run
```

## Flux Note

Break scripts patch **live cluster state**. Flux may revert changes on the next reconciliation (every 5 minutes). For uninterrupted practice:

```bash
flux suspend kustomization apps -n flux-system
# ... work on scenario ...
flux resume kustomization apps -n flux-system
```

## Future Scenarios (not in v1)

- Node cordon / scheduling failure (requires multi-node cluster)
- Ingress backend port mismatch
- CoreDNS resolution failure
- Worker node disk pressure
