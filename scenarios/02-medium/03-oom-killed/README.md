# Scenario 02-03: OOMKilled

**Difficulty:** Medium  
**Namespace:** `retail-shop`  
**Component:** `backend` Deployment resources

## Learning Objectives

- Identify OOMKilled containers from pod status and events
- Understand memory requests vs limits
- Use `kubectl top` and resource metrics for capacity troubleshooting

## Trigger

```bash
./scenarios/05-oom-killed/break.sh
```

## Symptoms

- Backend pods restart repeatedly
- `kubectl describe pod` shows `Reason: OOMKilled`
- Restart count increases over time
- Application intermittently unavailable

## Investigation Commands

```bash
kubectl get pods -n retail-shop -l app.kubernetes.io/name=backend
kubectl describe pod -n retail-shop -l app.kubernetes.io/name=backend
kubectl top pod -n retail-shop -l app.kubernetes.io/name=backend
kubectl get deployment backend -n retail-shop -o jsonpath='{.spec.template.spec.containers[0].resources}'
```

## Hints

<details>
<summary>Hint 1 — Where to look</summary>

Check pod container last state and restart count in `kubectl describe pod`.
</details>

<details>
<summary>Hint 2 — What resource</summary>

Memory limits are set on the Deployment container `resources.limits.memory`.
</details>

<details>
<summary>Hint 3 — Specific field</summary>

The backend memory limit was reduced to 32Mi, below what the Go runtime needs.
</details>

## Root Cause

Memory limit set to 32Mi causes the Linux OOM killer to terminate the backend process.

## Solution

Restore reasonable memory limits:

```bash
kubectl -n retail-shop patch deployment backend --type=strategic -p \
  '{"spec":{"template":{"spec":{"containers":[{"name":"backend","resources":{"limits":{"memory":"128Mi"},"requests":{"memory":"64Mi"}}}]}}}}'
```

## Prevention

- Load-test to determine realistic memory requirements
- Set requests based on average usage, limits with headroom
- Alert on container restart rate and OOM events
