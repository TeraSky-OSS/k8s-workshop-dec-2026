# Day 2 · Kubernetes lab 4 — a Service (10 min)

**Goal:** give the pods one stable name, call it by name from another pod, reach it from your VM.

```bash
cd ~/k8s-lab/day2/05-service
cat service.yaml             # find: selector (must match the pod labels), port, targetPort
```

## Steps

**1. Create the Service**

```bash
kubectl apply -f service.yaml
kubectl get service hello-web
kubectl get endpoints hello-web
```

Expected: a `CLUSTER-IP`; **three** pod IPs in the endpoints (one per pod).

**2. Call it by name from another pod**

```bash
kubectl apply -f client-pod.yaml
kubectl wait --for=condition=Ready pod/client --timeout=60s
kubectl exec client -- wget -qO- http://hello-web
```

Expected: `<h1>Hello from hello-web v1</h1>` — the name `hello-web` is **service discovery**.

**3. Reach it from your VM with port-forward**

```bash
kubectl port-forward service/hello-web 8080:80
```

Leave it running. In a **second terminal**:

```bash
curl http://localhost:8080
```

Stop the forward with `Ctrl+C` in the first terminal.

**4. Pods change, the name stays**

```bash
kubectl delete pod -l app=hello-web --wait=false
kubectl exec client -- wget -qO- http://hello-web
```

Expected: still answers.

## Common problems

- Endpoints empty → the Service `selector` does not match the pod labels: `kubectl describe service hello-web`, `kubectl get pods --show-labels`.
- `bind: address already in use` → pick another local port: `8081:80`.

## Cleanup

```bash
kubectl delete pod client
```

Keep the Service and the Deployment.
