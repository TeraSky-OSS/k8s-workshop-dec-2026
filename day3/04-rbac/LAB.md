# Day 3 · Lab 4 — who may do what? (10 min)

**Goal:** ask the cluster who you are and what you may do. Read a real `Forbidden` error.

No YAML in this lab — it is "ask and test". The trainer shows the Role and RoleBinding on screen.

## Steps

**1. Who am I?**

```bash
kubectl auth whoami
```

Expected: your user name and groups.

**2. What may I do here (my namespace)?**

```bash
kubectl auth can-i create deployments
kubectl auth can-i delete pods
kubectl auth can-i create secrets
kubectl auth can-i --list
```

Expected: `yes` for the first ones. `--list` shows resources and verbs. (Your role is probably the ready-made `edit`: look and change, but not give access to others.)

**3. Things you probably may NOT do**

```bash
kubectl auth can-i create roles
kubectl auth can-i create rolebindings
kubectl auth can-i delete nodes
```

Expected: `no`.

**4. And in another namespace?**

```bash
kubectl auth can-i get pods -n kube-system
kubectl get pods -n kube-system
```

Expected: `no`, then an error. Read it — it has four parts:

```
Error from server (Forbidden): pods is forbidden: User "student01" cannot list resource "pods" in API group "" in the namespace "kube-system"
                                ^resource             ^who               ^action              ^API group             ^namespace
```

**5. Prove it to yourself** — in your own namespace the same command works:

```bash
kubectl get pods
```

**6. Answer, in your notes:** which of the three ready-made roles — `view`, `edit`, `admin` — do you have? How can you tell from step 3?

## Cleanup

Nothing to clean up (read-only lab).
