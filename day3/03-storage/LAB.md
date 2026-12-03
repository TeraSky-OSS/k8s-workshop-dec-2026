# Day 3 · Lab 3 — persistent storage (12 min)

**Goal:** the pod is deleted — the file stays.

```bash
cd ~/k8s-lab/day3/03-storage
cat pvc.yaml pod-with-disk.yaml      # find: the request (size, access mode) and volumes + volumeMounts
```

## Steps

**1. Ask for a disk**

```bash
kubectl apply -f pvc.yaml
kubectl get pvc data
```

Expected: `Bound`, **or** `Pending`. `Pending` can be normal: some disks are made only when a pod asks for them.

**2. Start a pod that uses it**

```bash
kubectl apply -f pod-with-disk.yaml
kubectl wait --for=condition=Ready pod/disk-demo --timeout=120s
kubectl get pvc data
kubectl describe pvc data          # Events show the disk being provisioned
```

Expected: PVC `Bound`, pod `Running`.

**3. Write a file**

```bash
kubectl exec disk-demo -- sh -c 'echo "I was here" > /data/hello.txt'
kubectl exec disk-demo -- cat /data/hello.txt
```

**4. Delete the pod — not the PVC**

```bash
kubectl delete pod disk-demo
kubectl get pvc data                # still Bound
```

**5. New pod, same disk**

```bash
kubectl apply -f pod-with-disk.yaml
kubectl wait --for=condition=Ready pod/disk-demo --timeout=120s
kubectl exec disk-demo -- cat /data/hello.txt
```

Expected: `I was here` — the file survived the pod.

## Cleanup — read before you run

The next command **deletes the PVC. This deletes the data you just wrote** (in most clusters the disk goes with it).

```bash
kubectl delete pod disk-demo
kubectl delete pvc data
kubectl get pvc
```

## Common problems

- PVC stays `Pending` and the pod stays `Pending` → `kubectl describe pvc data`: no default StorageClass or the quota is used up. Ask your trainer.
- `exceeded quota` → only one small PVC is allowed per namespace.
