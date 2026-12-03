# Day 2 · Kubernetes lab 5 — ConfigMap and Secret (10 min)

**Goal:** change the page text **without** building a new image; read a Secret as a variable.

The Deployment and Service from labs 2 and 4 must exist.

## Steps

**1. Create the ConfigMap and the Secret**

```bash
cd ~/k8s-lab/day2/06-config
kubectl apply -f configmap.yaml
kubectl create secret generic hello-web-secret --from-literal=APP_PASSWORD='demo-only-not-real'
kubectl get configmap,secret
```

> The Secret is created from the command line on purpose: **never put a real Secret in a file that goes to Git.**
> The value above is a demo value.

**2. Update the Deployment to use them**

```bash
kubectl diff -f deployment-config.yaml
kubectl apply -f deployment-config.yaml
kubectl rollout status deployment/hello-web
```

**3. See the new page**

```bash
kubectl port-forward service/hello-web 8080:80 &
sleep 2; curl http://localhost:8080; kill %1
```

Expected: `<h1>Hello from a ConfigMap</h1>`

**4. Change the text — same image**

```bash
sed -i 's|Hello from a ConfigMap|Hello from MY ConfigMap|' configmap.yaml
kubectl apply -f configmap.yaml
kubectl rollout restart deployment/hello-web      # pods read the ConfigMap again
kubectl rollout status deployment/hello-web
kubectl port-forward service/hello-web 8080:80 &
sleep 2; curl http://localhost:8080; kill %1
```

Expected: the new text. The image did not change.

**5. Read the Secret as a variable**

```bash
POD=$(kubectl get pod -l app=hello-web -o jsonpath='{.items[0].metadata.name}')
kubectl exec "$POD" -- printenv APP_PASSWORD
```

Expected: `demo-only-not-real`

**6. A Secret is only encoded (not encrypted by default)**

```bash
kubectl get secret hello-web-secret -o jsonpath='{.data.APP_PASSWORD}' | base64 -d; echo
```

Anyone who may read the Secret can decode it. Encryption at rest is optional and set up by the platform team, not by you.

## Common problems

- `CreateContainerConfigError` → the ConfigMap or Secret name in the Deployment does not exist (typo, or step 1 skipped). `kubectl describe pod <pod>`.
- Text did not change → the pods were not restarted (step 4, `rollout restart`).

## Cleanup

Keep everything until the troubleshooting lab; then:

```bash
kubectl delete deployment,service hello-web
kubectl delete configmap hello-web-page
kubectl delete secret hello-web-secret
```
