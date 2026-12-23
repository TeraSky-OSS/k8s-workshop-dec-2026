# Opening ports on a GCP VM for the workshop

How to expose Grafana, Prometheus and the metrics-app from a lab VM on Google Cloud,
how to detach them again, and how to clean up. Works for any VM in the project.

Replace the placeholders in `<angle brackets>` with your own values:

| Placeholder | Meaning |
|---|---|
| `<project>` | The GCP project ID that holds the VM |
| `<zone>` | The VM's zone, for example `us-central1-a` |
| `<vm-name>` | The VM's name |
| `<vm-ip>` | The VM's external IP |
| `<your-ip>` | Your public IP, for limiting access |

## How it works

Google Cloud controls which traffic reaches a VM with **firewall rules**. Each rule has:

- **Source ranges:** who may connect, such as `0.0.0.0/0` (anyone) or one IP.
- **Allowed ports:** which ports are open, such as `tcp:3000`.
- **Target tags:** which VMs the rule applies to. A rule with no tags applies to every VM on the network. A rule with a tag applies only to VMs that carry that tag.

So the workshop setup uses a tag. The rule opens the ports only for VMs with the tag, and the tag is attached only to the VM you choose.

The VM itself must also listen on the port. On the lab VM, that's a `kubectl port-forward` bound to all interfaces. The firewall only lets packets through. The port-forward answers them.

| Port | Service | Process on the VM |
|---|---|---|
| 3000 | Grafana | `port-forward svc/grafana 3000:80` in namespace `monitoring` |
| 9090 | Prometheus | `port-forward svc/prometheus-server 9090:80` in namespace `monitoring` |
| 8080 | metrics-app | `port-forward svc/metrics-app 8080:80` in namespace `default` |

## Before you start

- You're logged in to gcloud on your laptop: `gcloud auth login`, then `gcloud config set project <project>`.
- You can see the VM: `gcloud compute instances describe <vm-name> --zone <zone>`.
- Check which tags the VM already has, so you don't remove one by mistake:
  ```bash
  gcloud compute instances describe <vm-name> --zone <zone> --format="value(tags.items.list())"
  ```

## Option A: use the script (recommended)

`ops/scripts/expose-firewall.sh` does steps 1 and 2 below:

```bash
bash ops/scripts/expose-firewall.sh <project> <zone> <vm-name> [source-range]
```

The default source range is `0.0.0.0/0`, which means anyone. Pass `<your-ip>/32` to limit access.

Then start the port-forwards on the VM (step 3).

## Option B: step by step

### 1. Tag the VM

```bash
gcloud compute instances add-tags <vm-name> --zone <zone> --project <project> --tags workshop-monitoring
```

This only changes the VM's tags. No traffic changes until a rule matches the tag.

### 2. Create the firewall rule

```bash
gcloud compute firewall-rules create workshop-monitoring-<vm-name> --project <project> \
  --network default --direction INGRESS --action ALLOW \
  --rules tcp:3000,tcp:9090,tcp:8080 \
  --source-ranges <source-range> --target-tags workshop-monitoring \
  --description "Grafana 3000, Prometheus 9090, metrics-app 8080 for <vm-name> only"
```

Use `0.0.0.0/0` for anyone, or `<your-ip>/32` for only your address.

Check the rule:

```bash
gcloud compute firewall-rules describe workshop-monitoring-<vm-name> --project <project> \
  --format="yaml(name,direction,sourceRanges,allowed,targetTags,disabled)"
```

### 3. Start the port-forwards on the VM

Copy `ops/scripts/port-forward.sh` to the VM, or use the copy already there, then run:

```bash
bash ops/scripts/port-forward.sh start
bash ops/scripts/port-forward.sh status
```

`start` binds the three forwards to all interfaces and writes logs to `~/.port-forwards/`.

### 4. Check from your laptop

```bash
nc -vz -w 10 <vm-ip> 3000
nc -vz -w 10 <vm-ip> 9090
nc -vz -w 10 <vm-ip> 8080
```

Reading the results:
- **`succeeded`:** the firewall lets the traffic through, and something is listening.
- **`Connection refused`:** the firewall lets it through, but nothing is listening on the VM. Start the port-forwards.
- **Timeout:** the firewall still blocks it. Check the tag (step 1) and the rule (step 2). A rule can take a few seconds to apply.

Then open the URLs in a browser:
- Grafana: `http://<vm-ip>:3000`
- Prometheus: `http://<vm-ip>:9090`
- metrics-app: `http://<vm-ip>:8080`

## Detaching without deleting

To close the ports but keep the rule for later, remove the tag from the VM. The rule then matches no VM.

```bash
gcloud compute instances remove-tags <vm-name> --zone <zone> --project <project> --tags workshop-monitoring
```

To reattach, add the tag again:

```bash
gcloud compute instances add-tags <vm-name> --zone <zone> --project <project> --tags workshop-monitoring
```

Another option is to disable the rule. The rule and the tag both stay, but the rule has no effect:

```bash
gcloud compute firewall-rules update workshop-monitoring-<vm-name> --project <project> --disabled
gcloud compute firewall-rules update workshop-monitoring-<vm-name> --project <project> --no-disabled
```

## Clean up

When the session is over, close the ports completely:

1. Stop the port-forwards on the VM: `bash ops/scripts/port-forward.sh stop`.
2. Remove the tag from the VM (see above).
3. Delete the rule:
   ```bash
   gcloud compute firewall-rules delete workshop-monitoring-<vm-name> --project <project>
   ```

Check that the ports are closed. From your laptop, `nc -vz -w 10 <vm-ip> 3000` should time out or fail, not succeed.

## Checks and warnings

- **Prometheus has no login.** Anyone who can reach port 9090 can read its data. Limit the source range to your IP, or leave 9090 closed.
- **Grafana has a login.** Give each student their own admin password. A shared password lets anyone with it open every Grafana that uses it.
- **The rule persists.** A rule stays in the project even when the VM is off. Remove the tag or the rule when you're finished.
- **The port-forwards don't survive a VM restart.** Run `ops/scripts/port-forward.sh start` again after a restart.
- **The same tag can match other VMs.** Only attach `workshop-monitoring` to VMs you intend to expose.
- **Other rules may also open these ports.** Check the project's rules for ones that match your VM's tags, or that have no target tags, before you assume a port is closed. For example, a rule with no target tags applies to every VM on the network.

## Checking which rules apply to a VM

A rule applies to a VM if it has no target tags, or if one of its target tags is on the VM. To list the rules that match a tag:

```bash
gcloud compute firewall-rules list --project <project> \
  --format="json(name,sourceRanges,allowed,targetTags,disabled)" \
  | python3 -c 'import json,sys; [print(r["name"], r.get("sourceRanges"), r.get("allowed"), r.get("targetTags")) for r in json.load(sys.stdin) if "workshop-monitoring" in (r.get("targetTags") or [])]'
```

## History

- The rule `workshop-monitoring-5hd1` was created by hand for the VM `k8s-wksh-it-helm-keep-5hd1`, opening 3000, 9090 and 8080 to `0.0.0.0/0`.
- The tag `workshop-monitoring` was then removed from that VM, which detached the rule. The rule itself still exists, and it applies to no VM.
