# Scenario 02-04: Broken Readiness Probe

**Difficulty:** Medium  
**Namespace:** `retail-shop`  
**Component:** `backend` Deployment probes

## Learning Objectives

- Distinguish Running vs Ready pod states
- Understand how failed readiness probes remove pods from Service endpoints
- Debug probe configuration without confusing liveness failures

## Trigger

```bash
./scenarios/06-broken-readiness-probe/break.sh
```

## Symptoms

- Pods show `Running` but `0/1 Ready`
- No endpoints on backend Service
- Probe failures in `kubectl describe pod` Events
- Application process is actually healthy

## Investigation Commands

```bash
kubectl get pods -n retail-shop -l app.kubernetes.io/name=backend
kubectl describe pod -n retail-shop -l app.kubernetes.io/name=backend
kubectl get endpoints backend -n retail-shop
kubectl exec -n retail-shop deploy/backend -- wget -qO- http://localhost:8080/ready
kubectl exec -n retail-shop deploy/backend -- wget -qO- http://localhost:8080/healthz || echo "404 expected"
```

## Hints

<details>
<summary>Hint 1 — Where to look</summary>

Readiness failures appear in pod Events and explain why endpoints are empty.
</details>

<details>
<summary>Hint 2 — What resource</summary>

Probe configuration lives on the Deployment container spec.
</details>

<details>
<summary>Hint 3 — Specific field</summary>

Readiness probe path should be `/ready`, not `/healthz` (which does not exist).
</details>

## Root Cause

Readiness probe was pointed to `/healthz`, returning 404, so Kubernetes never marks pods Ready.

## Solution

```bash
kubectl -n retail-shop patch deployment backend --type=strategic -p \
  '{"spec":{"template":{"spec":{"containers":[{"name":"backend","readinessProbe":{"httpGet":{"path":"/ready","port":"http"}}}]}}}}'
```

## Prevention

- Test probe paths match actual application endpoints
- Use `/health` for liveness (process up) and `/ready` for readiness (dependencies OK)
- Monitor endpoint count alongside pod count
