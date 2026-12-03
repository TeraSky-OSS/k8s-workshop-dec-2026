# Day 2 · Kubernetes lab 1 — your first pod (15 min)

**Goal:** know where you are, create a pod, look at it, go inside, delete it.

## 0. Where am I? (do this before every lab)

```bash
export KUBECONFIG=~/kubeconfig         # path from your handout
kubectl config current-context
kubectl config view --minify --output 'jsonpath={..namespace}'; echo
```

Expected: the course cluster, and **your** namespace (your user name). If the namespace is empty or not yours:

```bash
kubectl config set-context --current --namespace=<your-user>
```

`~/k8s-lab/scripts/check-env.sh` prints all of this in one go.

## Steps

```bash
cd ~/k8s-lab/day2/02-pod
cat pod.yaml                 # read it: apiVersion, kind, metadata, spec
```

**1. Ask the cluster first, then apply**

```bash
kubectl diff -f pod.yaml                     # shows what would be created
kubectl apply -f pod.yaml --dry-run=server   # the API checks the file, nothing is created
kubectl apply -f pod.yaml
```

Expected: `pod/hello-web created`.

**2. Look**

```bash
kubectl get pods
kubectl get pods -o wide
kubectl describe pod hello-web
```

Expected: `READY 1/1`, `STATUS Running`. In `describe`, read the **Events** at the bottom: Scheduled → Pulling → Pulled → Created → Started.

**3. Logs, and go inside**

```bash
kubectl logs hello-web
kubectl exec -it hello-web -- sh
id            # inside the pod
exit
```

Expected: `uid=101` — not root.

**4. Find it by label**

```bash
kubectl get pods -l app=hello-web
```

**5. Delete it**

```bash
kubectl delete pod hello-web
kubectl get pods
```

Expected: the pod is gone and **nothing brings it back**. That is why we need a Deployment (next lab).

## Common problems

| STATUS | Meaning | First command |
|---|---|---|
| `ErrImagePull` / `ImagePullBackOff` | wrong image name, or no access | `kubectl describe pod hello-web` |
| `Pending` | no node can take it | `kubectl describe pod hello-web` |
| `Forbidden` | wrong namespace | go back to step 0 |

If the registry is private and your trainer tells you to, create a pull secret (password typed, not saved in a file):

```bash
read -rs -p "Registry password: " REG_PASS; echo
kubectl create secret docker-registry regcred --docker-server=<registry> --docker-username=<user> --docker-password="$REG_PASS"
unset REG_PASS
kubectl patch serviceaccount default -p '{"imagePullSecrets":[{"name":"regcred"}]}'
```

## Cleanup

```bash
kubectl delete pod hello-web --ignore-not-found
```
