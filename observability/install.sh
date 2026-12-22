#!/usr/bin/env bash
# Installs Prometheus, Loki, Grafana and Fluent Bit into namespace "monitoring"
# of the cluster your kubectl points to (the student's vcluster).
# Usage:  GRAFANA_ADMIN_PASSWORD='...' bash install.sh
set -euo pipefail
cd "$(dirname "$0")"

NS=monitoring
: "${GRAFANA_ADMIN_PASSWORD:?set GRAFANA_ADMIN_PASSWORD first (see README)}"

helm repo add prometheus-community https://prometheus-community.github.io/helm-charts >/dev/null
helm repo add grafana https://grafana.github.io/helm-charts >/dev/null
helm repo add fluent https://fluent.github.io/helm-charts >/dev/null
helm repo update >/dev/null

kubectl create namespace "$NS" --dry-run=client -o yaml | kubectl apply -f -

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
