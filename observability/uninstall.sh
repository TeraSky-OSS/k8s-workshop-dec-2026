#!/usr/bin/env bash
# Removes the monitoring stack AND its data (the namespace holds the volumes).
# Usage:  bash uninstall.sh
set -euo pipefail

NS=monitoring
helm uninstall fluent-bit loki grafana prometheus -n "$NS" 2>/dev/null || true
kubectl delete namespace "$NS" --ignore-not-found
