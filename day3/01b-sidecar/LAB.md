# Day 3 · Lab 2 — a sidecar next to the app (8 min)

**Goal:** run `hello-web` with a helper container in the same pod. See `2/2`, read each container's log with `-c`, and go inside one container with `exec -c`.

Check where you are: `~/k8s-lab/scripts/check-env.sh`. It must show your own namespace.

## Part 1 — run it

```bash
cd ~/k8s-lab/day3/01b-sidecar
cat hello-web-sidecar.yaml        # find: two containers (web, sidecar) and the shared emptyDir "page"
kubectl apply -f hello-web-sidecar.yaml --dry-run=server
kubectl diff -f hello-web-sidecar.yaml    # "diff" shows the new objects; exit code 1 just means "there are changes"
kubectl apply -f hello-web-sidecar.yaml
kubectl get pods -l app=hello-web-sidecar
```

Expected (the name suffix is different for you):

```
NAME                                 READY   STATUS    RESTARTS   AGE
hello-web-sidecar-6d8f7c9b5d-x7k2p   2/2     Running   0          20s
```

`2/2` = two containers in the pod, both ready.

## Part 2 — look at each container

```bash
POD=$(kubectl get pod -l app=hello-web-sidecar -o jsonpath='{.items[0].metadata.name}')
kubectl logs "$POD"               # no -c: it asks which container
kubectl logs "$POD" -c sidecar --tail=3
kubectl logs "$POD" -c web --tail=3
```

Expected: the first command fails with `a container name must be specified for pod ..., choose one of: [web sidecar]`. The second shows `page refreshed at …` lines. The third shows nginx start-up lines or access log lines.

## Part 3 — go inside, see what is shared

```bash
kubectl exec "$POD" -c sidecar -- wget -qO- http://localhost:8080
sleep 6
kubectl exec "$POD" -c web -- cat /usr/share/nginx/html/index.html
```

Expected: `<h1>Hello from the sidecar</h1><p>Updated: <date></p>`. The second date is newer than the first.

Two things to notice. The `sidecar` container reached nginx on `localhost:8080`: containers of one pod share the network. The `web` container reads a file that the `sidecar` container wrote: they share the `emptyDir`.

## Optional extra — native sidecar (only if you finish early)

Needs Kubernetes v1.29 or newer; stable since v1.33 ([docs](https://kubernetes.io/docs/concepts/workloads/pods/sidecar-containers/)). Check: `kubectl version` — look at the **Server Version**.

```bash
diff hello-web-sidecar.yaml hello-web-native-sidecar.yaml | head -30
kubectl apply -f hello-web-native-sidecar.yaml
kubectl get pods -l app=hello-web-native
```

Expected: `READY 2/2`, `Running`. Now `sidecar` is listed under `initContainers:` with `restartPolicy: Always`. Kubernetes starts it first and waits until its `startupProbe` succeeds, then starts `web`; on shutdown, `web` stops first. Read its log: `kubectl logs <pod> -c sidecar --tail=2`.

## Common problems

| You see | Why | Do |
|---|---|---|
| `error: a container name must be specified` | the pod has two containers | add `-c web` or `-c sidecar` |
| `READY 1/2` for more than a minute | one container is not ready | `kubectl describe pod "$POD"`; check **Events** and each container's **State** |
| `ImagePullBackOff` | image not reachable | `kubectl describe pod "$POD"`; tell your trainer |
| `exceeded quota` | namespace limit | run Cleanup of lab 1, then retry |
| Native sidecar: `Unknown field "restartPolicy"` or the pod shows `Init:0/1` forever | cluster older than v1.29 | skip the extra; tell your trainer the server version |
| `wget: can't connect` | web not started yet | wait 10 s and retry |

## Cleanup

This deletes only the two Deployments of this lab (and their pods). Nothing else is touched.

```bash
kubectl delete -f hello-web-sidecar.yaml -f hello-web-native-sidecar.yaml --ignore-not-found
kubectl get pods -l 'app in (hello-web-sidecar,hello-web-native)'
```

Expected: `No resources found in <your-namespace> namespace.`
