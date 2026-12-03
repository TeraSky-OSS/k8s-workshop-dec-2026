# Day 3 · Lab 2 — an Ingress (10 min)

**Goal:** give `hello-web` a host name and open it in the browser. No more `port-forward`.

You need the `hello-web` Deployment and Service. Check: `kubectl get deployment,service hello-web`.
If missing: `kubectl apply -f ~/k8s-lab/day3/00-prereq/hello-web.yaml`.

```bash
cd ~/k8s-lab/day3/02-ingress
cat ingress.yaml        # find: ingressClassName, host, path, Service name and port
```

## Steps

**1. Apply**

```bash
kubectl apply -f ingress.yaml --dry-run=server
kubectl apply -f ingress.yaml
kubectl get ingress hello-web
kubectl describe ingress hello-web
```

Expected: an `ADDRESS` (can take up to a minute); in `describe`, `Backends` lists pod IPs.

**2. Open it**

Browser: `http://<your-user>.<domain>` (the exact name is in `kubectl get ingress`, column HOSTS).

Or from the VM:

```bash
source ~/k8s-lab/lab.env
curl -s "http://$STUDENT.$INGRESS_DOMAIN"
```

If the name does not resolve in your environment, call the ingress address with a `Host` header:

```bash
ADDR=$(kubectl get ingress hello-web -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
curl -s -H "Host: $STUDENT.$INGRESS_DOMAIN" "http://$ADDR"
```

Expected: `<h1>Hello from hello-web v1</h1>`

**3. See the rule at work** — a path that does not exist:

```bash
curl -s -o /dev/null -w '%{http_code}\n' "http://$STUDENT.$INGRESS_DOMAIN/nope"
```

Expected: `404` (this comes from the app; you will find it in the logs on lab 6).

## Common problems

| Problem | Check |
|---|---|
| `404 Not Found` page from the ingress controller (not from nginx hello-web) | host name does not match the rule: `kubectl get ingress` |
| `503 Service Temporarily Unavailable` | Service has no endpoints: `kubectl get endpoints hello-web` |
| no `ADDRESS` after 2 minutes | wrong `ingressClassName`: ask your trainer for the class name |

## Cleanup

Keep the Ingress — labs 5 and 6 use it for traffic.
