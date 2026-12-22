# Observability test stack (Prometheus, Loki, Grafana, Fluent Bit)

A test install for one student's vcluster. It goes into namespace `monitoring`.
Retention is 14 days. Nothing here is applied until you run `install.sh`.

## Files

| File | What it does |
|---|---|
| `install.sh` | Adds the Helm repos, creates the Grafana admin Secret, installs all four charts |
| `uninstall.sh` | Removes the four releases and the `monitoring` namespace, including the data |
| `values/prometheus.yaml` | Prometheus, 14-day retention, no Alertmanager, no node exporter |
| `values/loki.yaml` | Loki single binary, filesystem storage, 14-day retention |
| `values/grafana.yaml` | Grafana with Prometheus and Loki data sources already set |
| `values/fluent-bit.yaml` | Fluent Bit DaemonSet that reads container logs and sends them to Loki |

## Before you start

- `kubectl` points at your vcluster. Check with `kubectl config current-context`.
- Helm 3 or later is installed (`helm version`).
- The vcluster can reach the chart repositories (checked: HTTP 200).
- Pick a Grafana admin password. Don't put it in any file in the repo.

## Install (on the lab VM)

Copy the folder to the VM:

```bash
sshpass -f ~/lab_password scp -r ~/k8s-workshop-dec-2026/observability student@<vm-ip>:~/
```

Then on the VM:

```bash
cd ~/observability
GRAFANA_ADMIN_PASSWORD='choose-one' bash install.sh
```

`install.sh` ends by listing the pods and PVCs in `monitoring`.

## Test checklist

Run each check and note what you see. The expected results are the hypothesis we are testing.

1. **Pods start.** `kubectl -n monitoring get pods`
   - Expected: `prometheus-server`, `kube-state-metrics`, `loki-0`, `grafana`, and one `fluent-bit` pod per node are Running.
   - Watch for `Pending` PVCs: that means the vcluster has no storage class. Set `storageClassName` in the values files and reinstall.
   - Watch for `fluent-bit` pods that fail to start: that means host log access is blocked.

2. **Prometheus targets.** Open the UI and check the target list.
   ```bash
   kubectl -n monitoring port-forward svc/prometheus-server 9090:80
   ```
   Then open http://localhost:9090/targets on your machine.
   - Expected: `kube-state-metrics` is UP.
   - Expected: the `kubelet` and `cadvisor` jobs are DOWN with 403. That's the `nodes/proxy` permission we saw earlier.

3. **Container metrics.** In the Prometheus UI, run `container_cpu_usage_seconds_total`.
   - Expected: no results. If you see results, the container metrics are reachable after all.

4. **Logs reach Loki.** In Grafana (step 5), open Explore, choose the Loki data source, and run `{job="fluent-bit"}`.
   - Expected: lines from this vcluster's pods, with labels such as `namespace_name` and `pod_name`.
   - Note the label names. The lab text uses `namespace=`, so the label names may need to change.

5. **Grafana.**
   ```bash
   kubectl -n monitoring port-forward svc/grafana 3000:80
   ```
   Then open http://localhost:3000 and log in as `admin` with the password you chose. Check that both data sources show green on the Connections page.

## Cleanup

```bash
bash uninstall.sh
```

This deletes the data too. Use it only when the test is finished.
