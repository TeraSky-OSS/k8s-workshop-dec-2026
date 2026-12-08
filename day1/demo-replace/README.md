# Demo · replace, don't fix (hello-web in three colours)

**Time:** about 10 minutes · **Where:** your lab VM, in your own vCluster namespace

**Idea:** a change in Kubernetes is a new desired state, not a manual fix. You apply a file that says "run the yellow image". Kubernetes replaces the old pods with new ones, one by one, and the page stays up.

The image tag is the colour. The page in the browser changes colour when the tag changes.

| File | Image tag | Page |
|---|---|---|
| `v1.yaml` | `argoproj/rollouts-demo:blue` | blue |
| `v2.yaml` | `argoproj/rollouts-demo:yellow` | yellow |
| `v3.yaml` | `argoproj/rollouts-demo:green` | green |
| `v4.yaml` | `argoproj/rollouts-demo:white` | **no page: this tag does not exist** (optional section after step 7) |

Each file has the same Deployment (`hello-web`, 1 replica) and the same Service (`hello-web`, type `LoadBalancer`). You do not edit any file. Do not use `bad-*` or `slow-*` tags.

---

## 0. Check where you are

```bash
kubectl config current-context
kubectl auth whoami
```

Expected: the context name is `vcluster_<hostname>_<hostname>_gke` (your VM's vCluster). If it is something else, stop and ask your trainer.

Go to this folder in the repo (the course repo is cloned to `~/k8s-workshop-dec-2026`):

```bash
cd ~/k8s-workshop-dec-2026/day1/demo-replace
ls
```

Expected: `README.md  v1.yaml  v2.yaml  v3.yaml`

---

## 1. Create your demo namespace and make it the default

The files have no namespace in them on purpose. `kubectl apply` puts them in the namespace of your current context.

```bash
kubectl create namespace hello-web-demo
kubectl config set-context --current --namespace=hello-web-demo
kubectl config view --minify --output 'jsonpath={..namespace}{"\n"}'
```

Expected: `hello-web-demo`

If `create namespace` says `AlreadyExists`, that is fine.

---

## 2. Check the file first (nothing is changed)

```bash
kubectl apply -f v1.yaml --dry-run=server
```

Expected: `deployment.apps/hello-web created (server dry run)` and `service/hello-web created (server dry run)`.

---

## 3. Deploy the blue version

```bash
kubectl apply -f v1.yaml
kubectl rollout status deploy/hello-web
kubectl get deploy,pods -l app=hello-web
```

Expected: `deployment "hello-web" successfully rolled out`. One pod `Running`.

Wait for the external IP (1–3 minutes on GKE):

```bash
kubectl get svc hello-web -w
```

Press Ctrl+C when `EXTERNAL-IP` shows an address instead of `<pending>`. Note it as `<EXTERNAL-IP>`.

Open `http://<EXTERNAL-IP>` in your browser. Expected: a grid of **blue** squares.

**No external IP after 5 minutes?** Use port-forward on the VM, then tunnel it to your laptop:

```bash
kubectl port-forward svc/hello-web 8080:80
```

From your laptop, in a second terminal: `ssh -L 8080:localhost:8080 student@<VM-IP>`, then open `http://localhost:8080`.

---

## 4. Apply the yellow version

See what will change before you apply it:

```bash
kubectl diff -f v2.yaml
```

Expected: the image line changes from `:blue` to `:yellow` (and the `color` label). Then apply:

```bash
kubectl apply -f v2.yaml
kubectl get pods -l app=hello-web -L color -w
```

Expected: new pods with `COLOR=yellow` start, old pods (`blue`) go to `Terminating`, one by one. Ctrl+C when only yellow pods are left.

```bash
kubectl rollout status deploy/hello-web
```

Expected: `successfully rolled out`. Refresh the browser: the page is **yellow**.

---

## 5. Apply the green version

```bash
kubectl diff -f v3.yaml
kubectl apply -f v3.yaml
kubectl rollout status deploy/hello-web
```

Expected: the page is **green**.

---

## 6. Go back to yellow (a rollback)

A wrong version? Apply the file you want. The file is the desired state, so you do not need a special rollback command:

```bash
kubectl apply -f v2.yaml
kubectl rollout status deploy/hello-web
```

Expected: the page is **yellow** again.

---

## 7. Reset to blue

```bash
kubectl apply -f v1.yaml
kubectl rollout status deploy/hello-web
```

Expected: the page is **blue**.

---

## Optional: a tag that does not exist (white)

`v4.yaml` uses `argoproj/rollouts-demo:white`. That tag does not exist on Docker Hub, so the new pod cannot start.

```bash
kubectl apply -f v4.yaml
kubectl get pods -l app=hello-web -L color
```

Expected: the new pod shows `ErrImagePull` and then `ImagePullBackOff`, and the **old pod keeps running**. The browser still shows the colour you had before. This is because `maxUnavailable: 0`: Kubernetes never removes the working pod until the new one is ready.

```bash
kubectl describe pod -l app=hello-web,color=white | grep -A3 "Failed\|Back-off" | head -10
```

Expected: an event like `Failed to pull image "argoproj/rollouts-demo:white": ... not found`.

Go back to a working version:

```bash
kubectl apply -f v1.yaml
kubectl rollout status deploy/hello-web
```

Expected: the broken pod is removed and the page is **blue**.

---

## Check what happened

```bash
kubectl get deploy hello-web -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
kubectl get pods -l app=hello-web -L color
```

---

## Cleanup

Remove the Deployment and the Service. The namespace stays:

```bash
kubectl delete -f v1.yaml
```

Optional: remove the namespace too (deletes everything in `hello-web-demo`, nothing else), then go back to the default namespace:

```bash
kubectl delete namespace hello-web-demo
kubectl config set-context --current --namespace=default
```

---

## Troubleshooting

| Symptom | Check | Fix |
|---|---|---|
| `EXTERNAL-IP` stays `<pending>` | `kubectl describe svc hello-web` (events at the bottom) | Wait 3–5 minutes, or use the port-forward above |
| Pods `CrashLoopBackOff` or not `Ready` | `kubectl logs deploy/hello-web`, `kubectl describe pod -l app=hello-web` | Tell your trainer. Do not change the securityContext in the file |
| `ImagePullBackOff` | `kubectl describe pod -l app=hello-web` (event message) | Check the VM's internet access, then apply the file again |
| `Forbidden` | `kubectl auth can-i create deployments -n hello-web-demo` | Check the namespace with `kubectl config view --minify`; ask your trainer |
| Page does not change colour | `kubectl get pods -l app=hello-web -L color` | Hard-refresh the browser (Ctrl+Shift+R) |
