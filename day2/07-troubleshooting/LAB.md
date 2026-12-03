# Day 2 · Kubernetes lab 6 — four broken apps (25 min)

**Goal:** use the four steps — `get` → `describe` → `logs` → `events` — to find each cause, fix the YAML, apply again.

Check where you are: `~/k8s-lab/scripts/check-env.sh`.

```bash
cd ~/k8s-lab/day2/07-troubleshooting
kubectl apply -f app-1.yaml -f app-2.yaml -f app-3.yaml -f app-4.yaml
kubectl get pods
```

Wait ~1 minute. **None of the four is healthy.** For each app: write down the STATUS, the cause, and your fix.

## The four steps

```bash
kubectl get pods                         # STATUS, READY, RESTARTS
kubectl describe pod <pod>               # Events at the bottom
kubectl logs <pod>                       # what the app said (add --previous after a crash)
kubectl get events --sort-by=.lastTimestamp
```

| App | You see | Where to look first |
|---|---|---|
| `app-1` | ? | `describe` |
| `app-2` | ? | `logs`, `logs --previous` |
| `app-3` | ? | `describe` (Events: `FailedScheduling`) |
| `app-4` | ? | `describe` (Events) |

## Fix and verify

Edit the YAML (`nano app-N.yaml`), then `kubectl apply -f app-N.yaml`, then `kubectl get pods -w`. A fixed app shows `1/1 Running`.

## Bonus — the Service that does not answer

```bash
kubectl apply -f app-5-bonus.yaml
kubectl get pods -l app=app-5                 # Running — so the pods are fine
kubectl get endpoints app-5                   # <none> ... why?
kubectl describe service app-5
kubectl get pods --show-labels
```

## Solutions (try first!)

<details><summary>app-1</summary>

`ImagePullBackOff` / `ErrImagePull`. `describe` Events: `manifest ... not found`. The tag `1.30-alpne` has a typo → `1.30-alpine`.
</details>

<details><summary>app-2</summary>

`CrashLoopBackOff`, restarts climbing. `kubectl logs <pod> --previous` shows `cannot open /etc/app/settings.conf`; the container exits with code 1. Fix: the start command must not fail — e.g. `command: ["sh", "-c", "echo started; sleep 3600"]`.
</details>

<details><summary>app-3</summary>

`Pending`. `describe` Events: `0/N nodes are available: Insufficient cpu`. The request `cpu: "64"` is larger than any node → use `25m`.

If you see **no pod at all** and the Deployment shows `0/1`: the namespace quota blocked it. `kubectl describe replicaset -l app=app-3` shows the quota error in its Events. Same fix.
</details>

<details><summary>app-4</summary>

`CreateContainerConfigError`. `describe` Events: `configmap "app-4-config" not found`. Fix: create it, the pod starts by itself:
`kubectl create configmap app-4-config --from-literal=greeting=hello`
</details>

<details><summary>app-5 (bonus)</summary>

Endpoints `<none>`: the Service selector is `app: web-5`, the pods are labelled `app: app-5`. Change the selector to `app: app-5`, apply, check `kubectl get endpoints app-5`.
</details>

## Cleanup

```bash
kubectl delete -f app-1.yaml -f app-2.yaml -f app-3.yaml -f app-4.yaml -f app-5-bonus.yaml --ignore-not-found
kubectl delete configmap app-4-config --ignore-not-found
```
