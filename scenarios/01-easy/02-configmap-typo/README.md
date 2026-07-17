# Scenario 01-02: ConfigMap Typo

**Difficulty:** Easy  
**Namespace:** `retail-shop`  
**Component:** `backend-config` ConfigMap

## Learning Objectives

- Trace application configuration from ConfigMap to running pods
- Diagnose `CrashLoopBackOff` caused by misconfiguration (not code bugs)
- Understand that ConfigMap changes require pod restart unless using mounted volumes with reload

## Trigger

```bash
./scenarios/02-configmap-typo/break.sh
```

## Symptoms

- Backend pods crash or fail readiness checks
- Logs contain DNS or connection errors for hostname `postgresql.invalid`
- `/ready` endpoint returns 503

## Investigation Commands

```bash
kubectl get pods -n retail-shop -l app.kubernetes.io/name=backend
kubectl logs -n retail-shop -l app.kubernetes.io/name=backend --tail=50
kubectl get configmap backend-config -n retail-shop -o yaml
kubectl exec -n retail-shop deploy/backend -- env | grep DB_
```

## Hints

<details>
<summary>Hint 1 — Where to look</summary>

Application logs and environment variables reveal what hostname the backend is trying to reach.
</details>

<details>
<summary>Hint 2 — What resource</summary>

Non-secret configuration for the backend lives in a ConfigMap consumed via `envFrom`.
</details>

<details>
<summary>Hint 3 — Specific field</summary>

The `DB_HOST` key in `backend-config` should point to the PostgreSQL Service name: `postgresql`.
</details>

## Root Cause

`DB_HOST` was changed from `postgresql` to `postgresql.invalid`, an unresolvable hostname.

## Solution

```bash
kubectl -n retail-shop patch configmap backend-config \
  --type merge -p '{"data":{"DB_HOST":"postgresql"}}'
kubectl -n retail-shop rollout restart deployment/backend
```

## Prevention

- Validate ConfigMaps in CI (schema, required keys)
- Use structured config with defaults and startup validation
- Document required ConfigMap keys in runbooks
