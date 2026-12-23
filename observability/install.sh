#!/usr/bin/env bash
# Installs Prometheus, Loki, Grafana and Fluent Bit into namespace "monitoring"
# of the cluster your kubectl points to (the student's vcluster).
# Usage:  bash install.sh                                  (generates a Grafana password)
#         GRAFANA_ADMIN_PASSWORD='...' bash install.sh     (uses your own password)
set -euo pipefail
cd "$(dirname "$0")"

NS=monitoring

helm repo add prometheus-community https://prometheus-community.github.io/helm-charts >/dev/null
helm repo add grafana https://grafana.github.io/helm-charts >/dev/null
helm repo add fluent https://fluent.github.io/helm-charts >/dev/null
helm repo update >/dev/null

kubectl create namespace "$NS" --dry-run=client -o yaml | kubectl apply -f -

# Grafana admin password, in this order:
#   1. GRAFANA_ADMIN_PASSWORD, if you set it;
#   2. the one already in the Secret from an earlier run (so a re-run doesn't change it);
#   3. a new random one, which is printed once at the end.
GENERATED=""
if [[ -z "${GRAFANA_ADMIN_PASSWORD:-}" ]]; then
  GRAFANA_ADMIN_PASSWORD=$(kubectl -n "$NS" get secret grafana-admin \
    -o jsonpath='{.data.admin-password}' 2>/dev/null | base64 -d 2>/dev/null || true)
fi
if [[ -z "${GRAFANA_ADMIN_PASSWORD:-}" ]]; then
  GRAFANA_ADMIN_PASSWORD=$(LC_ALL=C tr -dc 'A-Za-z' < /dev/urandom | head -c 16 || true)
  GENERATED=1
fi

# Grafana admin login lives in a Secret, not in the values files.
kubectl -n "$NS" create secret generic grafana-admin \
  --from-literal=admin-user=admin \
  --from-literal=admin-password="$GRAFANA_ADMIN_PASSWORD" \
  --dry-run=client -o yaml | kubectl apply -f -

helm upgrade --install prometheus prometheus-community/prometheus -n "$NS" -f values/prometheus.yaml
helm upgrade --install loki grafana/loki -n "$NS" -f values/loki.yaml
helm upgrade --install grafana grafana/grafana -n "$NS" -f values/grafana.yaml
helm upgrade --install fluent-bit fluent/fluent-bit -n "$NS" -f values/fluent-bit.yaml

echo
kubectl -n "$NS" get pods,pvc

if [[ -n "$GENERATED" ]]; then
  echo
  echo "Grafana admin user: admin"
  echo "Grafana admin password (generated, shown only here): $GRAFANA_ADMIN_PASSWORD"
  echo "To read it again later:"
  echo "  kubectl -n $NS get secret grafana-admin -o jsonpath='{.data.admin-password}' | base64 -d; echo"
fi

# kubectl top needs the Metrics API, which the host admin enables (see vcluster-metrics/README.md).
# The install doesn't depend on it, so this only prints a hint.
echo
if kubectl top nodes >/dev/null 2>&1; then
  echo "Metrics API: available (kubectl top works)"
else
  echo "Metrics API: not available yet. kubectl top won't work until the host admin enables"
  echo "  the metrics-server integration (see observability/vcluster-metrics/README.md)."
fi
