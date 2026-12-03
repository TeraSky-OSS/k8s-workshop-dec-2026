# Day 2 · Kubernetes lab 2 — a Deployment (12 min)

**Goal:** deploy `hello-web:v1` three times, see it heal, scale it.

Check where you are first: `~/k8s-lab/scripts/check-env.sh` (right cluster, your namespace).

```bash
cd ~/k8s-lab/day2/03-deployment
cat deployment.yaml          # find: replicas, selector, template
```

## Steps

**1. Apply**

```bash
kubectl apply -f deployment.yaml --dry-run=server
kubectl apply -f deployment.yaml
kubectl get deployment,replicaset,pods -l app=hello-web
```

Expected: `deployment.apps/hello-web created`; `READY 3/3`; one ReplicaSet; three pods `Running`.

**2. Heal — delete a pod and watch**

```bash
kubectl get pods -l app=hello-web          # copy one pod name
kubectl delete pod <pod-name>
kubectl get pods -l app=hello-web -w       # Ctrl+C to stop watching
```

Expected: the deleted pod `Terminating`, a **new** pod with a new name starts — still 3.

**3. Scale**

```bash
kubectl scale deployment hello-web --replicas=5
kubectl get pods -l app=hello-web
kubectl scale deployment hello-web --replicas=3
```

Expected: 5 pods, then back to 3.

> `kubectl scale` changes the cluster only. The file still says `replicas: 3`. Remember this on Day 4 (GitOps).

## Common problems

- `ImagePullBackOff` → image name/tag; `kubectl describe pod <pod>` shows the exact error.
- `no objects passed to apply` → wrong folder.
- `Error from server (Forbidden)` → wrong namespace.

## Cleanup

Keep the Deployment — the next labs use it.
