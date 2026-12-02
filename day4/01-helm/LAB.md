# Day 4 · Helm labs (lab 1: 12 min, lab 2: 15 min)

Check where you are: `~/k8s-lab/scripts/check-env.sh`. Load your settings:

```bash
source ~/k8s-lab/lab.env
echo "$HELM_CHART  version $HELM_CHART_VERSION"
```

Three words: **chart** = the package · **values** = your choices · **release** = one installed copy.

---

## Lab 1 — install hello-web from the course registry (12 min)

**1. Look before you install**

```bash
helm show chart  "$HELM_CHART" --version "$HELM_CHART_VERSION"
helm show values "$HELM_CHART" --version "$HELM_CHART_VERSION"
helm template my-web "$HELM_CHART" --version "$HELM_CHART_VERSION" \
  --set image.repository="$REGISTRY/$REGISTRY_PROJECT/hello-web" | head -40
```

Expected: chart info; the list of values (`replicaCount`, `image`, `message` …); the YAML Helm *would* create.

**2. Install**

```bash
helm install my-web "$HELM_CHART" --version "$HELM_CHART_VERSION" \
  --set image.repository="$REGISTRY/$REGISTRY_PROJECT/hello-web"
helm list
helm status my-web
```

Expected: `STATUS: deployed`, `REVISION: 1`.

**3. What did Helm create?**

```bash
helm get manifest my-web | head -30
kubectl get all -l app=my-web
```

Expected: a Deployment, a ReplicaSet, 2 pods, a Service.

**4. Open it**

```bash
kubectl port-forward service/my-web 8080:80 &
sleep 2; curl http://localhost:8080; kill %1
```

Expected: `<h1>Hello from the hello-web Helm chart</h1>`

> **No access to the chart registry?** The same chart is in this repository. Use `CHART=~/k8s-lab/day4/01-helm/hello-web` instead of `"$HELM_CHART" --version …`.

---

## Lab 2 — values, upgrade, break it, roll back (15 min)

**1. Read your values file**

```bash
cd ~/k8s-lab/day4/01-helm
cat my-values.yaml          # replicaCount: 3, message: ..., image: ...
```

Keep this file in Git. **No passwords in values files.**

**2. Upgrade with your values**

```bash
helm upgrade my-web "$HELM_CHART" --version "$HELM_CHART_VERSION" -f my-values.yaml
helm history my-web
kubectl get pods -l app=my-web
```

Expected: `REVISION 2`, **3** pods.

**3. Check the new text**

```bash
kubectl port-forward service/my-web 8080:80 &
sleep 2; curl http://localhost:8080; kill %1
```

Expected: `<h1>Hello from MY values file</h1>`

**4. Change a value in the file** — set `replicaCount: 4` and `message: "My own text"`, then:

```bash
helm upgrade my-web "$HELM_CHART" --version "$HELM_CHART_VERSION" -f my-values.yaml
helm history my-web
```

**5. Break it on purpose** — an image tag that does not exist:

```bash
helm upgrade my-web "$HELM_CHART" --version "$HELM_CHART_VERSION" -f my-values.yaml --set image.tag=v999
kubectl get pods -l app=my-web
```

Expected: a new pod in `ErrImagePull` / `ImagePullBackOff`; the old pods keep serving.

> Helm does not wait for pods by default (Helm 4: `--wait` defaults to `hookOnly`), so `helm upgrade` reports success even though the new pod fails. To make Helm wait and undo a failed upgrade itself, add `--rollback-on-failure` (Helm 3 name: `--atomic`; the old name still works in Helm 4 with a warning). Not needed in this lab.

**6. Roll back the whole app**

```bash
helm history my-web
helm rollback my-web 3          # the last good revision (look at the history for the number)
kubectl rollout status deployment/my-web
helm history my-web
```

Expected: a **new** revision that says `Rollback to 3`; all pods `Running`.

**7. Uninstall**

```bash
helm uninstall my-web
kubectl get all -l app=my-web
```

Expected: everything Helm created is gone (and the release history with it).

## Common problems

- `Error: INSTALLATION FAILED: ... cannot re-use a name that is still in use` → `helm list`; use another release name or `helm uninstall` the old one.
- `ImagePullBackOff` right after install → `--set image.repository=…` missing or wrong project.
- `helm: command not found` → trainer.

## Cleanup

```bash
helm uninstall my-web 2>/dev/null; helm list
```
