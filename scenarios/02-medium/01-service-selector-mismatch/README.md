# Scenario 02-01: Service Selector Mismatch

**Difficulty:** Medium  
**Namespace:** `retail-shop`  
**Component:** `backend` Service

## Learning Objectives

- Understand how Service selectors map to Pod endpoints
- Diagnose 502 errors when pods are healthy but Service has no endpoints
- Use `kubectl get endpoints` for networking troubleshooting

## Trigger

```bash
./scenarios/03-service-selector-mismatch/break.sh
```

## Symptoms

- Backend pods are Running and Ready
- `kubectl get endpoints backend -n retail-shop` shows empty subsets
- Frontend cannot reach `/api/products` (502 from nginx)
- Direct pod port-forward works, Service does not

## Investigation Commands

```bash
kubectl get pods -n retail-shop --show-labels
kubectl get svc backend -n retail-shop -o yaml
kubectl get endpoints backend -n retail-shop
kubectl run curl-test --rm -it --image=curlimages/curl -- \
  curl -s http://backend.retail-shop.svc.cluster.local:8080/health
```

## Hints

<details>
<summary>Hint 1 — Where to look</summary>

When pods are healthy but traffic fails, compare Service selectors with Pod labels.
</details>

<details>
<summary>Hint 2 — What resource</summary>

The ClusterIP Service routes traffic to pods matching its `spec.selector` labels.
</details>

<details>
<summary>Hint 3 — Specific field</summary>

`spec.selector.app.kubernetes.io/name` must match the label on backend pods: `backend`.
</details>

## Root Cause

The Service selector was changed to `backend-wrong`, which matches no running pods.

## Solution

```bash
kubectl -n retail-shop patch service backend \
  --type merge -p '{"spec":{"selector":{"app.kubernetes.io/name":"backend"}}}'
```

## Prevention

- Keep Service selectors and Deployment labels in sync via Kustomize commonLabels
- Add network/connectivity checks in smoke tests
