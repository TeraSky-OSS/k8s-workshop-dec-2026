# Observability test stack (Prometheus, Loki, Grafana, Fluent Bit)

A test install for one student's vcluster. Everything goes into namespace `monitoring`.
Retention is 14 days. Nothing here is applied until you run the install.

## Files

| File | What it does |
|---|---|
| `install.sh` | Adds the Helm repos, creates the Grafana admin Secret, installs all four charts |
| `uninstall.sh` | Removes the four releases and the `monitoring` namespace, including the data |
| `values/prometheus.yaml` | Prometheus, 14-day retention, no Alertmanager, no pushgateway, no node exporter |
| `values/loki.yaml` | Loki single binary, filesystem storage, 14-day retention |
| `values/grafana.yaml` | Grafana with fixed data source UIDs (`prometheus`, `loki`) and the dashboard sidecar |
| `values/fluent-bit.yaml` | Fluent Bit DaemonSet that reads container logs and sends them to Loki |
| `expose-firewall.sh` | Run on your laptop (gcloud). Opens ports 3000, 9090, 8080 for one VM only |
| `port-forward.sh` | Run on the VM. Starts, stops, or shows the port-forwards to Grafana, Prometheus and the app |

## Before you start

- `kubectl` points at your vcluster: `kubectl config current-context`.
- Helm 3 or later is installed: `helm version`.
- The vcluster can reach the chart repositories.
- Pick a Grafana admin password. Don't put it in any file in the repo.

## 1. Install (on the VM)

Copy the folder to the VM from your laptop, replacing `<vm-ip>`:

```bash
sshpass -f ~/lab_password scp -r observability student@<vm-ip>:~/yaron_testing/
```

Then on the VM:

```bash
cd ~/yaron_testing/observability
GRAFANA_ADMIN_PASSWORD='choose-one' bash install.sh
```

`install.sh` ends by listing the pods and PVCs in `monitoring`. The PVCs bind to the cluster's default storage class, so no `storageClassName` is needed.

## 2. Load the dashboard settings (fixed UIDs and sidecar)

The dashboards refer to the data sources by the UIDs `prometheus` and `loki`. The values files set those UIDs, and turn on the sidecar that loads dashboards from ConfigMaps. Apply them with:

```bash
helm upgrade grafana grafana/grafana -n monitoring -f values/grafana.yaml
helm upgrade prometheus prometheus-community/prometheus -n monitoring -f values/prometheus.yaml
```

If you created a Prometheus or Loki data source by hand in the Grafana UI, delete it first (**Connections → Data sources → Delete**). Otherwise the provisioned one can conflict with it.

Check that the UIDs are right: **Connections → Data sources**, open each one, and look at the UID in the browser URL. Prometheus must show `prometheus`, and Loki must show `loki`.

## 3. Check that it works

```bash
kubectl -n monitoring get pods
```

In Grafana, open **Explore**, choose **Prometheus**, and run `up`. Each target should show `1`. Then run `cat_speed_kmh`, which needs the metrics-app running (see `day3/05-metrics/metrics-app/README.md`).

## 4. Known issues seen on the test cluster

These were observed on the lab vcluster, so they're worth knowing before you troubleshoot.

- **Container CPU and memory metrics are missing.** The `kubernetes-nodes` and `kubernetes-nodes-cadvisor` targets stay down. The vcluster's service account isn't allowed to use `nodes/proxy`, so Prometheus inside the vcluster can't read the kubelet. This is expected.
- **kube-state-metrics may restart at first.** It couldn't reach the vcluster API at the in-cluster address we saw. It isn't needed for the dashboards.
- **A Fluent Bit pod may stay Pending.** The DaemonSet pins one pod to each node. If that node already has 110 pods, the pod can't start. Those pods belong to other tenants on the host cluster, so only the cluster admin can free room. In our test, a restart of the DaemonSet scheduled all three pods.
- **Pushgateway was running.** The key in the values file was wrong (`pushgateway`). The chart's key is `prometheus-pushgateway`, which is fixed in `values/prometheus.yaml`.
- **Log label names need checking.** Fluent Bit adds labels such as `namespace_name`, `pod_name` and `container_name`. Check them in Loki before using them in lab text.

## 5. Open the ports to the internet (optional)

By default only SSH is open to the internet. To reach Grafana, Prometheus and the metrics-app from a browser, open three ports on one VM only:

| Port | Service |
|---|---|
| 3000 | Grafana |
| 9090 | Prometheus |
| 8080 | metrics-app |

**Step 1: firewall (on your laptop).** Log in with `gcloud auth login` and pick the project. Then run:

```bash
bash expose-firewall.sh <project> <zone> <vm-name> [source-range]
```

The script adds the network tag `workshop-monitoring` to the VM and creates the rule `workshop-monitoring-<vm-name>`. The rule only matches instances with that tag. The source range defaults to `0.0.0.0/0`, which means anyone. Pass your own IP as `<your-ip>/32` to limit access.

**Step 2: port-forwards (on the VM).**

```bash
bash port-forward.sh start     # starts all three forwards, bound to all interfaces
bash port-forward.sh status    # shows what is running and what is listening
bash port-forward.sh stop      # stops them
```

Then open `http://<vm-ip>:3000`, `http://<vm-ip>:9090` and `http://<vm-ip>:8080`.

**Security notes.**
- Prometheus has no login. Limit its access to your own IP, or skip opening 9090.
- Grafana has a login, but every student who uses the same admin password can open every Grafana that uses it. Give each student their own password.
- The forwards stop when the VM shuts down. They don't restart on their own.

## 6. Clean up after the session

On the VM, stop the forwards:

```bash
bash port-forward.sh stop
```

On your laptop, remove the firewall rule and the tag when you no longer need them:

```bash
gcloud compute firewall-rules delete workshop-monitoring-<vm-name> --project <project>
gcloud compute instances remove-tags <vm-name> --zone <zone> --project <project> --tags workshop-monitoring
```

To remove the monitoring stack as well, run `bash uninstall.sh` on the VM. That also deletes its data.
