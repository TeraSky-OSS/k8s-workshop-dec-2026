# Day 3 · Lab 6 — logs in Kibana (10 min)

**Goal:** find the requests you sent in lab 5, and find the one that failed.

Kibana URL: see `KIBANA_URL` in `lab.env` (login in your handout — read-only).

## Steps

**1. Make some fresh traffic** (if lab 5 was a while ago)

```bash
cd ~/k8s-lab/day3/05-metrics && ./send-traffic.sh 30
```

**2. Compare with `kubectl logs`** — one pod only, and gone when the pod is deleted:

```bash
kubectl logs deploy/hello-web --tail=5
```

**3. Open Kibana → Discover** (__KIBANA_URL__)

- Choose the **data view** for container logs (name in your handout).
- Time range: *Last 15 minutes*.

**4. Filter to your namespace** — type in the search bar (KQL) and press Enter:

```
kubernetes.namespace: "<your-user>"
```

Expected: log lines from all your pods in one list. Open one line: you see fields added for you — `kubernetes.namespace`, `kubernetes.pod.name`, `kubernetes.container.name`, time.

**5. Find your requests**

```
kubernetes.namespace: "<your-user>" and message: "GET"
```

**6. Find the one that failed** — the bad requests from lab 5:

```
kubernetes.namespace: "<your-user>" and message: "404"
```

Open the line: which path was requested? From which pod?

**7. Graph first, then logs** — in lab 5's Grafana graph, find when the traffic started. In Kibana, narrow the time range to the same minutes.

> Field names above are the ones used in this training environment. If a field is empty, open any log line and read the real names.

## Common problems

- No results → time range too small; or wrong data view.
- `404` search finds nothing → run `./send-traffic.sh` again (it sends a bad request every 10th call).
- Cannot see other users' logs → correct: you only see your own namespace.

## Cleanup

Nothing to clean up.
