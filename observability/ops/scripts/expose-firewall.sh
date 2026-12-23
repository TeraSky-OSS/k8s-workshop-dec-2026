#!/usr/bin/env bash
# Run on your laptop (needs gcloud logged in).
# Opens Grafana (3000), Prometheus (9090) and metrics-app (8080) on ONE VM only:
# it tags the VM and creates a firewall rule that matches only that tag.
# Usage: bash ops/scripts/expose-firewall.sh <project> <zone> <vm-name> [source-range]
#   source-range defaults to 0.0.0.0/0 (anyone). Use <your-ip>/32 to limit access.
set -euo pipefail

PROJECT=${1:?usage: ops/scripts/expose-firewall.sh <project> <zone> <vm-name> [source-range]}
ZONE=${2:?zone}
VM=${3:?vm name}
SRC=${4:-0.0.0.0/0}
TAG=workshop-monitoring
RULE="${TAG}-${VM}"

gcloud compute instances add-tags "$VM" --project "$PROJECT" --zone "$ZONE" --tags "$TAG"

if gcloud compute firewall-rules describe "$RULE" --project "$PROJECT" >/dev/null 2>&1; then
  echo "rule $RULE already exists"
else
  gcloud compute firewall-rules create "$RULE" --project "$PROJECT" \
    --network default --direction INGRESS --action ALLOW \
    --rules tcp:3000,tcp:9090,tcp:8080 \
    --source-ranges "$SRC" --target-tags "$TAG" \
    --description "Grafana 3000, Prometheus 9090, metrics-app 8080 for $VM only"
fi

echo
echo "Done. Ports 3000, 9090, 8080 are open from $SRC to $VM only."
echo "Next, on the VM: bash ops/scripts/port-forward.sh start"
