# Scenario 03-02: Prometheus Scrape Misconfiguration

**Difficulty:** Hard  
**Namespace:** `retail-shop` / `observability`  
**Component:** `backend` ServiceMonitor

## Learning Objectives

- Troubleshoot observability when the application is healthy but metrics are missing
- Inspect Prometheus scrape targets and ServiceMonitor configuration
- Correlate Grafana empty panels with upstream scrape failures

## Trigger

```bash
./scenarios/08-prometheus-scrape-misconfig/break.sh
```

**Prerequisite:** Observability stack must be deployed (`kube-prometheus-stack` running).

## Symptoms

- Retail shop application works via browser/curl
- Grafana "Retail Shop Overview" dashboard shows no data
- Prometheus target for backend returns 404 on scrape path
- No `http_requests_total` series in Prometheus

## Investigation Commands

```bash
kubectl get servicemonitor -n retail-shop
kubectl get servicemonitor backend -n retail-shop -o yaml
kubectl port-forward -n observability svc/kube-prometheus-stack-prometheus 9090:9090
# Open http://localhost:9090/targets and find backend target

kubectl exec -n retail-shop deploy/backend -- wget -qO- http://localhost:8080/metrics | head
kubectl exec -n retail-shop deploy/backend -- wget -qO- http://localhost:8080/metrics-wrong || echo "404 expected"
```

## Hints

<details>
<summary>Hint 1 — Where to look</summary>

When the app works but dashboards are empty, check Prometheus scrape targets before the application.
</details>

<details>
<summary>Hint 2 — What resource</summary>

ServiceMonitor CRDs tell Prometheus Operator how to scrape the backend Service.
</details>

<details>
<summary>Hint 3 — Specific field</summary>

`spec.endpoints[].path` should be `/metrics`, not `/metrics-wrong`.
</details>

## Root Cause

ServiceMonitor scrape path was changed to `/metrics-wrong`, which returns 404.

## Solution

```bash
./scenarios/08-prometheus-scrape-misconfig/fix.sh
```

Or manually patch `spec.endpoints[0].path` back to `/metrics`.

## Prevention

- Validate ServiceMonitor paths in CI against application `/metrics` endpoint
- Alert on `up{job=...} == 0` for critical scrape targets
- Include observability checks in deployment smoke tests
