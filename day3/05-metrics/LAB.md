# Day 3 · Lab 5 — metrics in Grafana (10 min)

**Goal:** find your pods in Grafana and watch the graph move when you send traffic.

Grafana URL: see `GRAFANA_URL` in `lab.env` (login in your handout — read-only).
You need `hello-web` with its Ingress (labs from Day 2 and Day 3 lab 2).

## Steps

**1. A quick look from the command line** (right now, no history)

```bash
kubectl top pods
```

Expected: CPU (millicores) and memory per pod. If you see `Metrics API not available`, tell your trainer.

**2. Open the dashboard**

Grafana (__GRAFANA_URL__) → *Dashboards* → **Kubernetes / Compute Resources / Namespace (Pods)**.
At the top choose: *namespace* = **your user name**, time range = *Last 15 minutes*.

Find: CPU usage per pod, memory per pod, and the **requests** and **limits** you wrote in your YAML.

**3. Send traffic and watch**

```bash
cd ~/k8s-lab/day3/05-metrics
./send-traffic.sh 120
```

While it runs, watch the CPU panel. Metrics arrive every minute or so — the graph moves, a little.

**4. Open the second dashboard**

**Kubernetes / Compute Resources / Pod** → your namespace → one `hello-web` pod.

**5. Ask your own question (only if your login can use *Explore*)**

*Explore* → data source Prometheus → run:

```promql
sum(rate(container_cpu_usage_seconds_total{namespace="<your-user>", container!=""}[5m])) by (pod)
```

```promql
sum(container_memory_working_set_bytes{namespace="<your-user>", container!=""}) by (pod)
```

Change `by (pod)` to `by (container)` and run again.

## Common problems

- Empty dashboard → wrong *namespace* selected, or time range too small.
- No data at all for the last minutes → metrics are scraped about every minute; wait and refresh.
- No *Explore* in the menu → your role is Viewer; use the dashboards.

## Cleanup

Nothing to clean up.
