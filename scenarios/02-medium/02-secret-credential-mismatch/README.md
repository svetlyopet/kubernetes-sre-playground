# Scenario 02-02: Secret Credential Mismatch

**Difficulty:** Medium  
**Namespace:** `retail-shop`  
**Component:** `backend-db-credentials` Secret

## Learning Objectives

- Distinguish ConfigMap vs Secret configuration issues
- Diagnose database authentication failures in application logs
- Correlate application metrics with credential problems

## Trigger

```bash
./scenarios/04-secret-credential-mismatch/break.sh
```

## Symptoms

- Backend cannot authenticate to PostgreSQL
- `/ready` returns 503 with "database unreachable"
- Prometheus metric `db_connection_errors_total` increases
- PostgreSQL logs may show "password authentication failed"

## Investigation Commands

```bash
kubectl logs -n retail-shop -l app.kubernetes.io/name=backend --tail=50
kubectl get secret backend-db-credentials -n retail-shop -o jsonpath='{.data.DB_PASSWORD}' | base64 -d; echo
kubectl get secret postgresql-credentials -n retail-shop -o yaml
kubectl logs -n retail-shop postgresql-0 --tail=30
```

## Hints

<details>
<summary>Hint 1 — Where to look</summary>

Compare credentials used by the backend with those configured for PostgreSQL.
</details>

<details>
<summary>Hint 2 — What resource</summary>

Database passwords are stored in Secrets, not ConfigMaps.
</details>

<details>
<summary>Hint 3 — Specific field</summary>

`DB_PASSWORD` in `backend-db-credentials` must match `POSTGRES_PASSWORD` in `postgresql-credentials`.
</details>

## Root Cause

The backend Secret password was changed to `wrong-password` while PostgreSQL still uses the original password.

## Solution

```bash
./scripts/bootstrap-secrets.sh
kubectl -n retail-shop rollout restart deployment/backend
```

Or manually patch the Secret to match PostgreSQL credentials and restart the Deployment.

## Prevention

- Use a single source of truth for credentials (External Secrets, Sealed Secrets)
- Rotate credentials in coordinated steps across all consumers
