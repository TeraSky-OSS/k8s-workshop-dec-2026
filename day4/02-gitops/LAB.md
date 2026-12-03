# Day 4 · Lab 4 — GitOps with Argo CD (20 min)

**Goal:** Git decides what runs. You create an Application, press Sync, then switch on automatic sync and self-heal.

Your trainer prepared one **Git repository per student** (`GITOPS_REPO_URL` in `lab.env`), with a web editor, and an Argo CD **project** for you. The repository already holds the folder `hello-web/` — the same two files as in `~/k8s-lab/day4/02-gitops/hello-web/` (a Deployment and a Service).

Argo CD URL: `ARGOCD_URL` in `lab.env` (login in your handout).

> **Clean start:** make sure no other `hello-web` Deployment or Service is left in your namespace, so Argo CD owns them:
> `kubectl delete deployment,service hello-web --ignore-not-found`

## Part 1 — create the Application and sync (10 min)

**1. Read it** — four things: where is the Git repo, which folder, which cluster, which namespace.

```bash
cd ~/k8s-lab/day4/02-gitops
cat application.yaml
```

**2. Create it**

```bash
kubectl apply -f application.yaml --dry-run=server
kubectl apply -f application.yaml
kubectl get application hello-web
```

Expected: `SYNC STATUS: OutOfSync`. (Nothing runs yet: Git says "2 copies", the cluster has none.)

**3. Open the Argo CD screen** → your `hello-web` application → status **OutOfSync**, **Missing**.

**4. Press Sync** (button *SYNC* → *SYNCHRONIZE*).

Expected: **Synced** and **Healthy**; a Deployment, a ReplicaSet, 2 pods and a Service in the tree.

```bash
kubectl get deployment,pods,service -l app=hello-web
```

**5. Open hello-web**

```bash
kubectl port-forward service/hello-web 8080:80 &
sleep 2; curl http://localhost:8080; kill %1
```

Expected: `<h1>Hello from hello-web v2</h1>`

## Part 2 — automatic sync and self-heal (10 min)

**6. Switch it on** — a second file with `automated: {prune: true, selfHeal: true}`:

```bash
diff application.yaml application-auto.yaml
kubectl apply -f application-auto.yaml
```

**7. Change the copies in Git** — in the web editor (or `git clone` your repo): edit `hello-web/deployment.yaml`, set `replicas: 3`, commit to `main`.

Argo CD checks Git about every 3 minutes. Don't wait — press **Refresh** in the screen, or:

```bash
kubectl annotate application hello-web argocd.argoproj.io/refresh=normal --overwrite
kubectl get pods -l app=hello-web -w
```

Expected: a third pod appears. **Git changed → the cluster followed.**

**8. Change it by hand — the robot puts it back**

```bash
kubectl scale deployment hello-web --replicas=5
kubectl get pods -l app=hello-web -w
```

Expected: within seconds Argo CD sets it back to **3** (the number in Git). `kubectl` changes are undone: that is *self-heal*.

**9. Undo with Git** — in your Git repo, revert the `replicas: 3` commit (web editor: *Revert*; or `git revert HEAD && git push`). Refresh. The cluster goes back to **2**.

## Habits

One folder per environment · small commits · review before merge · **no `kubectl edit` in GitOps namespaces** · never plain Secrets in Git.

## Common problems

| Problem | Check |
|---|---|
| `Application` stays `Unknown` / `ComparisonError` | wrong `repoURL` or no access: `kubectl describe application hello-web` |
| `OutOfSync` but Sync fails with `permission denied` / `not permitted in project` | the Application's `project`/namespace does not match your project: handout |
| nothing happens after the Git commit | Refresh (step 7); then check that you committed to `main` |
| `kubectl scale` is not undone | automatic sync / self-heal not applied: redo step 6 |

## Cleanup

Deleting the Application **also deletes** the Deployment, pods and Service it created (that is what the default does here):

```bash
kubectl delete application hello-web
kubectl get deployment,service -l app=hello-web
```
