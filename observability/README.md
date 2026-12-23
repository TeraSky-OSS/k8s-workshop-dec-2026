# Observability: metrics and logs

A test install for one student's vcluster: Prometheus, Loki, Grafana, Fluent Bit, and our own metrics app.
Everything goes into namespace `monitoring`, except the metrics app, which goes into `default`.
Retention is 14 days.

**Run every command from this `observability/` folder.** On the lab VM, that folder is `~/yaron_testing/observability`.

## Folders

| Folder | What it holds | Who runs it |
|---|---|---|
| `observability_stack/` | Helm install of Prometheus, Loki, Grafana and Fluent Bit: `install.sh`, `uninstall.sh`, `values/` | Student, in their vcluster |
| `metrics_app/` | Our demo app: source, Dockerfile, deployment, README | Student, on the VM, then in the vcluster |
| `grafana/` | Dashboards (JSON) and the Prometheus and Loki connectors (YAML) | Student, in their vcluster |
| `ops/scripts/` | `port-forward.sh` (on the VM) and `expose-firewall.sh` (on your laptop) | Trainer or student, for access from outside |
| `ops/gcp/` | How to open and close the monitoring ports on a GCP VM | Trainer |
| `ops/metrics_server/` | Turns on vcluster's metrics-server integration, so `kubectl top` works | Host admin only, on the host cluster |

## Before you start

- `kubectl` points at your vcluster: `kubectl config current-context`.
- Helm 3 or later is installed: `helm version`.
- The vcluster can reach the chart repositories.
- Decide on a Grafana admin password, or let `observability_stack/install.sh` generate one (it prints it once). Don't put it in any file in the repo.
- For `kubectl top`, the host admin must first enable the metrics-server integration. See [ops/metrics_server/README.md](ops/metrics_server/README.md). `install.sh` prints whether the Metrics API is available, and the install works either way.

## 1. Load the Grafana settings

The dashboards refer to the data sources by the UIDs `prometheus` and `loki`. The Grafana values turn on two sidecars: one loads data sources from `grafana/datasources/`, and one loads dashboards from ConfigMaps. Apply them with:

```bash
helm upgrade grafana grafana/grafana -n monitoring -f observability_stack/values/grafana.yaml
helm upgrade prometheus prometheus-community/prometheus -n monitoring -f observability_stack/values/prometheus.yaml
kubectl apply -f grafana/datasources/
```

If you created a Prometheus or Loki data source by hand in the Grafana UI, delete it first (**Connections → Data sources → Delete**). Otherwise the provisioned one can conflict with it.

The Grafana admin password is set when Grafana first starts. Changing the Secret later doesn't change the login; change it in the Grafana UI instead.

Check that the UIDs are right: **Connections → Data sources**, open each one, and look at the UID in the browser URL. Prometheus must show `prometheus`, and Loki must show `loki`.

## 2. Check that it works

```bash
kubectl -n monitoring get pods
```

In Grafana, open **Explore**, choose **Prometheus**, and run `up`. Each target should show `1`. Then run `cat_speed_kmh`, which needs the metrics app running (see [metrics_app/README.md](metrics_app/README.md)).

## 3. Known issues seen on the test cluster

These were observed on the lab vcluster, so they're worth knowing before you troubleshoot.

- **Container CPU and memory metrics are missing.** The `kubernetes-nodes` and `kubernetes-nodes-cadvisor` targets stay down. The vcluster's service account isn't allowed to use `nodes/proxy`, so Prometheus inside the vcluster can't read the kubelet. This is expected.
- **kube-state-metrics is turned off.** In the vcluster it crash-looped, because it couldn't reach the vcluster API at the in-cluster address (`10.0.20.176:443`). No dashboard uses its metrics, so it is disabled in `observability_stack/values/prometheus.yaml`.
- **A Fluent Bit pod may stay Pending.** The DaemonSet pins one pod to each node. If that node already has 110 pods, the pod can't start. Those pods belong to other tenants on the host cluster, so only the cluster admin can free room. In our test, a restart of the DaemonSet scheduled all three pods.
- **Pushgateway was running.** The key in the values file was wrong (`pushgateway`). The chart's key is `prometheus-pushgateway`, which is fixed in `observability_stack/values/prometheus.yaml`.
- **Log label names need checking.** Fluent Bit adds labels such as `namespace_name`, `pod_name` and `container_name`. Check them in Loki before using them in lab text.

## 4. Open the ports to the internet (optional)

By default only SSH is open to the internet. To reach Grafana, Prometheus and the metrics app from a browser, open three ports on one VM only:

| Port | Service |
|---|---|
| 3000 | Grafana |
| 9090 | Prometheus |
| 8080 | metrics app |

**Step 1: firewall (on your laptop, from this folder).** Log in with `gcloud auth login` and pick the project. Then run:

```bash
bash ops/scripts/expose-firewall.sh <project> <zone> <vm-name> [source-range]
```

The script adds the network tag `workshop-monitoring` to the VM and creates the rule `workshop-monitoring-<vm-name>`. The rule only matches instances with that tag. The source range defaults to `0.0.0.0/0`, which means anyone. Pass your own IP as `<your-ip>/32` to limit access. The GCP steps are in [ops/gcp/README.md](ops/gcp/README.md).

**Step 2: port-forwards (on the VM, from this folder).**

```bash
bash ops/scripts/port-forward.sh start     # starts all three forwards, bound to all interfaces
bash ops/scripts/port-forward.sh status    # shows what is running and what is listening
bash ops/scripts/port-forward.sh stop      # stops them
```

Then open `http://<vm-ip>:3000`, `http://<vm-ip>:9090` and `http://<vm-ip>:8080`.

**Security notes.**
- Prometheus has no login. Limit its access to your own IP, or skip opening 9090.
- Grafana has a login. Don't share the admin password with anyone who doesn't need it.
- If a forward drops, the script restarts it within a few seconds. The forwards stop when the VM shuts down, so run `start` again after a restart.

## 5. Clean up after the session

On the VM, stop the forwards:

```bash
bash ops/scripts/port-forward.sh stop
```

On your laptop, remove the firewall rule and the tag when you no longer need them:

```bash
gcloud compute firewall-rules delete workshop-monitoring-<vm-name> --project <project>
gcloud compute instances remove-tags <vm-name> --zone <zone> --project <project> --tags workshop-monitoring
```

To remove the monitoring stack as well, run `bash observability_stack/uninstall.sh` on the VM. That also deletes its data.
