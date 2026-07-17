# Scenario 01-01: Image Pull Backoff

**Difficulty:** Easy  
**Namespace:** `retail-shop`  
**Component:** `backend` Deployment

## Learning Objectives

- Diagnose `ImagePullBackOff` and `ErrImagePull` pod states
- Use `kubectl describe` to read container runtime events
- Understand how image names, tags, and registries affect pod scheduling

## Trigger

```bash
./scenarios/01-image-pull-backoff/break.sh
```

## Symptoms

- Backend pods stuck in `ImagePullBackOff` or `ErrImagePull`
- `kubectl get pods -n retail-shop` shows 0/1 Ready for backend pods
- Frontend may show "Backend unreachable"
- Events mention a failed image pull for a non-existent tag

## Investigation Commands

```bash
kubectl get pods -n retail-shop
kubectl describe pod -n retail-shop -l app.kubernetes.io/name=backend
kubectl get events -n retail-shop --sort-by='.lastTimestamp'
kubectl get deployment backend -n retail-shop -o yaml | grep image:
```

## Hints

<details>
<summary>Hint 1 — Where to look</summary>

Start with pod status and events. Image pull failures appear in `kubectl describe pod` under Events.
</details>

<details>
<summary>Hint 2 — What resource</summary>

The container image is defined on the Deployment spec, not the Service or ConfigMap.
</details>

<details>
<summary>Hint 3 — Specific field</summary>

Check `spec.template.spec.containers[].image` on the `backend` Deployment for an invalid tag.
</details>

## Root Cause

The backend Deployment was patched to use image `retail-shop-backend:does-not-exist-v99`, which does not exist in the container registry accessible to the cluster.

## Solution

Restore the correct image tag:

```bash
kubectl -n retail-shop set image deployment/backend backend=retail-shop-backend:latest
kubectl -n retail-shop rollout status deployment/backend
```

Or run the instructor fix script:

```bash
./scenarios/01-image-pull-backoff/fix.sh
```

## Prevention

- Pin images to immutable tags or digests in manifests
- Use image pull policies appropriate for your registry
- Validate image existence in CI before deploying
