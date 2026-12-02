# Day 2 · Kubernetes lab 3 — roll out and roll back (8 min)

**Goal:** update `v1` → `v2` with no downtime, then undo.

The Deployment from lab 2 must be running (`kubectl get deployment hello-web`). Check where you are first: `~/k8s-lab/scripts/check-env.sh`.

This lab edits the file `day2/03-deployment/deployment.yaml` from lab 2 with `sed -i` (GNU sed: use the Linux lab VM, not macOS). Do the "put the file back" step at the end: lab 5 starts from `v1`.

## Steps

**1. Change the image tag in the file**

```bash
cd ~/k8s-lab/day2/03-deployment
sed -i 's|hello-web:v1|hello-web:v2|' deployment.yaml
grep image: deployment.yaml
kubectl diff -f deployment.yaml
```

Expected: the diff shows only the image line.

**2. Apply and watch the rollout**

```bash
kubectl apply -f deployment.yaml
kubectl rollout status deployment/hello-web
kubectl get pods -l app=hello-web
```

Expected: `successfully rolled out`; new pods come in, old pods go out, step by step.

**3. History**

```bash
kubectl rollout history deployment/hello-web
```

**4. Undo**

```bash
kubectl rollout undo deployment/hello-web
kubectl rollout status deployment/hello-web
kubectl get deployment hello-web -o jsonpath='{.spec.template.spec.containers[0].image}'; echo
```

Expected: the image is `…hello-web:v1` again.

> `rollout undo` changes the cluster, not your file. Put the file back too:
> `sed -i 's|hello-web:v2|hello-web:v1|' ~/k8s-lab/day2/03-deployment/deployment.yaml`

## Cleanup

Keep the Deployment.
