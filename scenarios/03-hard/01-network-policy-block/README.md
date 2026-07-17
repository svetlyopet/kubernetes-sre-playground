# Scenario 03-01: NetworkPolicy Block

**Difficulty:** Hard  
**Namespace:** `retail-shop`  
**Component:** `deny-backend-to-postgres` NetworkPolicy

## Learning Objectives

- Troubleshoot connectivity when pods are healthy but network policy blocks traffic
- Audit NetworkPolicy ingress/egress rules
- Use targeted connectivity tests from within the cluster

## Trigger

```bash
./scenarios/07-network-policy-block/break.sh
```

## Symptoms

- PostgreSQL pod is Running and Ready
- Backend cannot connect — timeouts, not auth errors
- `db_connection_errors_total` increases
- Issue started after a NetworkPolicy was applied

## Investigation Commands

```bash
kubectl get networkpolicy -n retail-shop
kubectl describe networkpolicy deny-backend-to-postgres -n retail-shop
kubectl logs -n retail-shop -l app.kubernetes.io/name=backend --tail=50
kubectl run nettest --rm -it --image=nicolaka/netshoot -- \
  nc -zv postgresql.retail-shop.svc.cluster.local 5432
kubectl exec -n retail-shop deploy/backend -- sh -c 'nc -zv postgresql 5432 || true'
```

## Hints

<details>
<summary>Hint 1 — Where to look</summary>

When authentication works from init but fails later, or timeouts occur with healthy DB, check NetworkPolicies.
</details>

<details>
<summary>Hint 2 — What resource</summary>

A NetworkPolicy on PostgreSQL controls which pods may connect to port 5432.
</details>

<details>
<summary>Hint 3 — Specific field</summary>

The policy only allows ingress from pods labeled `backend-dummy`, not `backend`.
</details>

## Root Cause

NetworkPolicy `deny-backend-to-postgres` restricts PostgreSQL ingress to pods with label `backend-dummy`, blocking the real backend pods.

## Solution

```bash
kubectl -n retail-shop delete networkpolicy deny-backend-to-postgres
kubectl -n retail-shop rollout restart deployment/backend
```

For a proper fix, update the policy to allow the backend label or remove default-deny behavior.

## Prevention

- Document all NetworkPolicies and their intent
- Test connectivity after policy changes with netshoot/curl jobs
- Use label conventions consistently across tiers
