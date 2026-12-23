# metrics app: build, deploy, and dashboards

A small web page with log buttons that also exposes every Prometheus metric type.
You build it on the lab VM, deploy it into your vcluster, and load two Grafana dashboards:

- **metrics-app: all metric types**: the finished dashboard, one panel per metric.
- **metrics-app: PLACEHOLDERS**: the same layout, empty. You write the queries yourself.

Run the commands below from the `observability/` folder, on the lab VM, after the monitoring stack is installed (see [observability/README.md](../README.md)). Each step says where to run it.

| File | What it is |
|---|---|
| `app.py` | The app: web page, log buttons, metrics, background simulation |
| `requirements.txt` | `prometheus-client`, pinned |
| `Dockerfile` | Container image (slim Python, non-root) |
| `deployment.yaml` | Deployment and Service, with Prometheus scrape annotations |
| `../grafana/dashboards/metrics-app-final.json` | Finished dashboard |
| `../grafana/dashboards/metrics-app-placeholders.json` | Dashboard with placeholders |

## 0. Before you start

- The monitoring stack is installed in namespace `monitoring` (`helm list -n monitoring` shows four releases).
- You have a Docker Hub account, and a namespace (your username or an organization) that your account can push to.
- Set the registry and namespace in your shell on the VM:

```bash
export REGISTRY=docker.io
export REGISTRY_PROJECT=<your-dockerhub-namespace>
```

The `REGISTRY` value is always the registry **host**. For Docker Hub that is `docker.io`. Your Docker Hub username or organization goes in `REGISTRY_PROJECT`, not in `REGISTRY`.

## 1. Copy the observability folder to the VM

On your laptop, from the repo root (the folder that contains `observability/`), replace `<vm-ip>`:

```bash
sshpass -f ~/lab_password scp -r observability student@<vm-ip>:~/yaron_testing/
```

The folder is now `~/yaron_testing/observability` on the VM. Every command below runs from there:

```bash
cd ~/yaron_testing/observability
```

## 2. Log in, build, and push the image (on the VM)

```bash
docker login                       # Docker Hub: no host argument
cd metrics_app
docker build -t "$REGISTRY/$REGISTRY_PROJECT/metrics-app:v1" .
docker push "$REGISTRY/$REGISTRY_PROJECT/metrics-app:v1"
cd ..
```

If the push fails with `denied: requested access to the resource is denied`, your account can't write to `$REGISTRY_PROJECT`. Check the namespace on the Docker Hub website, under your account's namespaces, and ask your trainer if you need access.

Optional: run the image on the VM before you push, to check it.

```bash
docker run -d --rm --name metrics-test -p 18080:8080 "$REGISTRY/$REGISTRY_PROJECT/metrics-app:v1"
curl -s localhost:18080/healthz          # expect: ok
curl -s localhost:18080/metrics | grep -c '^# TYPE'
docker rm -f metrics-test
```

## 3. Put your image name in the manifest and deploy

```bash
cd metrics_app
sed -i "s|__REGISTRY__|$REGISTRY|; s|__REGISTRY_PROJECT__|$REGISTRY_PROJECT|" deployment.yaml
grep 'image:' deployment.yaml            # the placeholders must be gone
kubectl apply -f deployment.yaml
kubectl rollout status deployment/metrics-app
kubectl get pods -l app=metrics-app
cd ..
```

If the pod shows `ErrImagePull` or `ImagePullBackOff`, check the error with `kubectl describe pod -l app=metrics-app`. A private repository needs a pull secret in the namespace. Ask your trainer.

## 4. Check the app

```bash
kubectl port-forward svc/metrics-app 8081:80 &
curl -s localhost:8081/healthz           # expect: ok
curl -s localhost:8081/metrics | grep '^cat_'
```

Press a few buttons, and look at the logs:

```bash
curl -s -o /dev/null -w '%{http_code}\n' -X POST -d action=error localhost:8081/log    # 303
curl -s -o /dev/null -w '%{http_code}\n' -X POST -d action=fatal localhost:8081/log    # 303
kubectl logs deploy/metrics-app --tail=20
```

The buttons are `debug`, `info`, `warning`, `error`, `fatal`, `exception`, and `burst`.
A `fatal` line doesn't stop the app.

To reach the app from your browser, use `ops/scripts/port-forward.sh` (see [observability/README.md](../README.md), section 4). It binds port 8080 to all interfaces.

## 5. Load the Grafana settings

Run this from `~/yaron_testing/observability`. It sets the data source UIDs and turns on the sidecars. Apply them once:

```bash
helm upgrade grafana grafana/grafana -n monitoring -f observability_stack/values/grafana.yaml
helm upgrade prometheus prometheus-community/prometheus -n monitoring -f observability_stack/values/prometheus.yaml
kubectl apply -f grafana/datasources/
```

If you created a Prometheus or Loki data source by hand in Grafana, delete it first, as explained in [observability/README.md](../README.md).

## 6. Load the two dashboards

Run this from `~/yaron_testing/observability`.

**Option A: Grafana UI.** Log in to Grafana, then go to **Dashboards → New → Import**, click **Upload dashboard JSON file**, and pick a file from `grafana/dashboards/`. Choose a folder, then click **Import**. Repeat for the second file.

**Option B: ConfigMaps.** Each dashboard is stored in a ConfigMap labelled `grafana_dashboard=1`, and the Grafana sidecar loads it automatically:

```bash
kubectl -n monitoring create configmap metrics-app-final-dashboard \
  --from-file=metrics-app-final.json=grafana/dashboards/metrics-app-final.json \
  --dry-run=client -o yaml | kubectl label --local -f - grafana_dashboard=1 -o yaml | kubectl apply -f -

kubectl -n monitoring create configmap metrics-app-placeholders-dashboard \
  --from-file=metrics-app-placeholders.json=grafana/dashboards/metrics-app-placeholders.json \
  --dry-run=client -o yaml | kubectl label --local -f - grafana_dashboard=1 -o yaml | kubectl apply -f -

kubectl -n monitoring get configmap -l grafana_dashboard=1
```

Use one option, not both, or the dashboard will be loaded twice.

## 7. Check the dashboards

Log in to Grafana at `http://<vm-ip>:3000` (after the port-forwards are running), or use a local port-forward:

```bash
kubectl -n monitoring port-forward svc/grafana 3000:80
```

- **Quick check:** in **Explore**, choose **Prometheus** and run `cat_speed_kmh`. You should see a value.
- **metrics-app: all metric types:** the panels fill in within a minute. Press a few buttons, then refresh. The logs panel needs Loki.
- **metrics-app: PLACEHOLDERS:** empty on purpose. Edit each panel and write its query. Each panel's description says which metric to use and which visualization to build.

If panels show "data source not found", the Grafana settings weren't applied (step 5). If the panels are empty but Explore shows data, check the time range (last 30 minutes).

## Cleanup

From `~/yaron_testing/observability`:

```bash
kubectl delete -f metrics_app/deployment.yaml
kubectl -n monitoring delete configmap metrics-app-final-dashboard metrics-app-placeholders-dashboard --ignore-not-found
```

## Rollback: take everything down

Use this to return the lab to the state before the metrics lab. Removing the app's Deployment and Service is the rollback. There is no earlier revision to return to (`kubectl rollout history deploy/metrics-app` shows only revision 1).

**On the VM**, from `~/yaron_testing/observability`:

```bash
bash ops/scripts/port-forward.sh stop
kubectl -n default delete deploy/metrics-app svc/metrics-app --ignore-not-found
bash observability_stack/uninstall.sh   # removes the monitoring stack AND its data
```

Check that nothing is left:

```bash
kubectl get ns monitoring                        # expect: NotFound
kubectl -n default get all -l app=metrics-app    # expect: No resources found
```

**On your laptop:** detach the firewall tag from the VM. Keep the rule `workshop-monitoring-<vm-name>`: it applies to no VM once the tag is gone, and it's ready for the next time.

```bash
gcloud compute instances remove-tags <vm-name> --zone <zone> --project <project> --tags workshop-monitoring
```

Check that the ports are closed. Each should time out:

```bash
nc -vz -G 5 <vm-ip> 3000
nc -vz -G 5 <vm-ip> 9090
nc -vz -G 5 <vm-ip> 8080
```
