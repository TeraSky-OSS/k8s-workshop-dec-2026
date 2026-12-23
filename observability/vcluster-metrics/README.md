# Metrics API for `kubectl top` (vcluster integration)

`kubectl top pods` and `kubectl top nodes` need the Metrics API. In a vcluster, the fastest way to get it is vcluster's built-in metrics-server integration: the host cluster's metrics-server answers inside the vcluster.

**This is a host-cluster change, done by the host admin.** It is not part of `install.sh`, which runs inside the student's vcluster. It restarts the vcluster's control plane, so every workload in that vcluster is affected. Do it when the control plane is stable and nobody is using it.

Source: [vcluster metrics-server integration](https://vcluster.com/docs/vcluster/integrations/metrics-server).

## Requirements

- The host cluster has a metrics-server (in `kube-system`). Check it on the host with `kubectl --context <host-context> -n kube-system get deploy metrics-server`.
- The vcluster runs in Shared Nodes mode. Check it in the vcluster's values file.
- If the host uses network policies, allow egress from the vcluster to the metrics-server pods (label `k8s-app: metrics-server`).

## Steps (host admin)

**1. Save the current values**, so you can roll back. Use the command that matches how the vcluster was created:

```bash
vcluster list                                                    # find the vcluster and its namespace
# Helm install:
helm get values <vcluster-release> -n <host-namespace> > vcluster-values-before.yaml
```

**2. Add the integration.** Merge `vcluster-values.yaml` from this folder into the saved values. Keep everything else as it was.

**3. Apply it** with the same tool that created the vcluster. The exact command depends on how it was installed; check that before you run anything:

```bash
helm upgrade <vcluster-release> <vcluster-chart> -n <host-namespace> -f vcluster-values-after.yaml
```

**4. Check it inside the vcluster** (student context):

```bash
kubectl get apiservice v1beta1.metrics.k8s.io   # AVAILABLE should be True
kubectl top nodes
kubectl top pods -A
```

If `kubectl top` says `Metrics API not available`, the integration isn't active yet. Check the vcluster pod's logs on the host.

## Roll back

Apply `vcluster-values-before.yaml` with the same command as in step 3. This removes the integration and restarts the control plane again.

## What this does not fix

- It adds `kubectl top` and the Metrics API. It doesn't add the kubelet's container CPU and memory series (`container_cpu_usage_seconds_total`, `container_memory_working_set_bytes`) that Prometheus would scrape. Those still come from the kubelet, which the vcluster can't reach. The dashboards need the app metrics (`cat_*`) for now.
