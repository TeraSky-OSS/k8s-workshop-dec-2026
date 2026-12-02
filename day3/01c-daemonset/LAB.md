# Day 3 · Lab 3 — look at a DaemonSet, read only (5 min)

**Goal:** find the DaemonSets that the platform team runs, and see that there is **one pod per node**.

**This lab only reads.** You do **not** create a DaemonSet. You have the `edit` role in your own namespace, so you could, but it would put a pod on every node of our shared cluster. Nothing to delete at the end.

Check where you are: `~/k8s-lab/scripts/check-env.sh`.

## Part 1 — list DaemonSets

```bash
kubectl get ds -A
```

`ds` is short for `daemonsets`. `-A` means all namespaces.

Expected (names differ per cluster):

```
NAMESPACE     NAME        DESIRED   CURRENT   READY   UP-TO-DATE   AVAILABLE   NODE SELECTOR            AGE
kube-system   kube-proxy  4         4         4       4            4           kubernetes.io/os=linux   90d
logging       log-agent   4         4         4       4            4           <none>                   30d
```

`DESIRED` = number of nodes that should have a pod. It should equal `CURRENT` and `READY`.

**If you see `Forbidden`** (`daemonsets.apps is forbidden: User ... cannot list resource "daemonsets" ... at the cluster scope`): normal, you only have rights in your namespace. Try the namespace your trainer names (for example `kubectl get ds -n kube-system`). If that is also Forbidden, go to the fallback in the table below; you can still do the steps with the sample output on screen.

## Part 2 — describe one

Pick a name and namespace from part 1 (the log collector if there is one).

```bash
NS=kube-system          # replace with the namespace from part 1
DS=kube-proxy           # replace with the name from part 1
kubectl describe ds "$DS" -n "$NS" | head -40
```

Look for these lines:

```
Desired Number of Nodes Scheduled: 4
Current Number of Nodes Scheduled: 4
Number of Nodes Scheduled with Up-to-date Pods: 4
Pods Status:  4 Running / 0 Waiting / 0 Succeeded / 0 Failed
```

Also find: the image, and `Node-Selector` (which nodes get a pod).

## Part 3 — one pod per node

```bash
kubectl get pods -n "$NS" -o wide | grep "$DS"
kubectl get nodes
```

Expected: one pod per row, each with a **different** name in the `NODE` column; the number of pods equals `DESIRED` in part 1. (`kubectl get nodes` may be Forbidden: skip it, you can count the distinct `NODE` values.)

**Questions for the room:** What happens when a new node joins? (It gets a pod automatically.) Why are there no DaemonSets in your own namespace? (Your platform team runs them; they belong to the cluster, not to one app.)

## Trainer variant (optional, trainer only)

On the trainer's own namespace, to show the pod appearing on every node: `trainer-demo-daemonset.yaml`. **Blast radius:** one 5 m CPU / 8 Mi pod on every schedulable node. Check the context first.

```bash
kubectl config current-context
kubectl diff -f trainer-demo-daemonset.yaml
kubectl apply -f trainer-demo-daemonset.yaml --dry-run=server
kubectl apply -f trainer-demo-daemonset.yaml
kubectl get ds node-hello
kubectl get pods -l app=node-hello -o wide
```

Then `kubectl logs ds/node-hello` (shows one pod's log: `hello from node <name>`). **Clean up straight away** — this deletes the DaemonSet and its pods on all nodes:

```bash
kubectl delete -f trainer-demo-daemonset.yaml
```

## Common problems

| You see | Why | Do |
|---|---|---|
| `Forbidden` on `kubectl get ds -A` | cluster-wide read is not part of your role | `kubectl get ds -n kube-system` or the namespace your trainer names |
| `Forbidden` on every DaemonSet command | no read access to system namespaces | **Fallback:** follow the trainer's projector demo, and read the sample outputs in this guide. Check what you may do: `kubectl auth can-i list daemonsets -n kube-system` |
| `No resources found` in your namespace | there are none there, by design | add `-A` or `-n <namespace>` |
| `DESIRED` is smaller than the number of nodes | a node selector or taint excludes some nodes (for example control-plane nodes) | `kubectl describe ds` and read `Node-Selector` and `Tolerations` |
| `READY` is lower than `DESIRED` | pods still starting, or failing | `kubectl get pods -n "$NS" -o wide`; for pods you may read, `kubectl describe pod` |
| `kubectl get nodes` is Forbidden | nodes are cluster-level, not in your namespace | skip it; count distinct `NODE` values |

## Cleanup

Students: nothing to clean up. You created nothing.

Trainer: only if you ran the variant, `kubectl delete -f trainer-demo-daemonset.yaml` (see above).
