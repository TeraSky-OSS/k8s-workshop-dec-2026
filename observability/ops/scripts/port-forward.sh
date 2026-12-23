#!/usr/bin/env bash
# Run on the VM. Makes Grafana (3000), Prometheus (9090) and metrics-app (8080) reachable
# from outside, by running kubectl port-forward bound to all interfaces in the background.
# If a forward drops (the vcluster API can drop for a moment), it restarts by itself.
# Usage: bash ops/scripts/port-forward.sh start|stop|status
# The forwards stop when the VM shuts down. Run "start" again after a restart.
set -euo pipefail

ACTION=${1:-status}
STATE=$HOME/.port-forwards
mkdir -p "$STATE"

# name | namespace | service | local:remote
FORWARDS=(
  "grafana|monitoring|svc/grafana|3000:80"
  "prometheus|monitoring|svc/prometheus-server|9090:80"
  "metrics-app|default|svc/metrics-app|8080:80"
)

is_running() {
  [[ -f "$STATE/$1.pid" ]] && kill -0 "$(cat "$STATE/$1.pid")" 2>/dev/null
}

start_one() {
  local name=$1 ns=$2 svc=$3 ports=$4
  if is_running "$name"; then
    echo "$name: already running (pid $(cat "$STATE/$name.pid"))"
    return
  fi
  # setsid gives the loop its own process group, so "stop" ends the loop and its kubectl together.
  setsid bash -c '
    while true; do
      kubectl -n "$1" port-forward --address 0.0.0.0 "$2" "$3" >> "$4" 2>&1
      echo "[$(date +%T)] forward ended, restarting in 3s" >> "$4"
      sleep 3
    done' _ "$ns" "$svc" "$ports" "$STATE/$name.log" < /dev/null > /dev/null 2>&1 &
  echo $! > "$STATE/$name.pid"
  echo "$name: started (pid $!, port ${ports%%:*})"
}

stop_one() {
  local name=$1
  if is_running "$name"; then
    kill -- "-$(cat "$STATE/$name.pid")" 2>/dev/null || kill "$(cat "$STATE/$name.pid")" 2>/dev/null || true
    echo "$name: stopped"
  else
    echo "$name: not running"
  fi
  rm -f "$STATE/$name.pid"
}

status_one() {
  local name=$1 port=$2
  if is_running "$name"; then
    echo "$name: running (pid $(cat "$STATE/$name.pid")), listening on port $port"
  else
    echo "$name: not running"
  fi
}

case "$ACTION" in
  start)
    for f in "${FORWARDS[@]}"; do
      IFS='|' read -r name ns svc ports <<< "$f"
      start_one "$name" "$ns" "$svc" "$ports"
    done
    sleep 5
    ss -tlnp | grep -E ':(3000|9090|8080)\b' || echo "warning: nothing listening yet, see $STATE/*.log"
    ;;
  stop)
    for f in "${FORWARDS[@]}"; do
      IFS='|' read -r name _ _ _ <<< "$f"
      stop_one "$name"
    done
    ;;
  status)
    for f in "${FORWARDS[@]}"; do
      IFS='|' read -r name _ _ ports <<< "$f"
      status_one "$name" "${ports%%:*}"
    done
    ss -tlnp | grep -E ':(3000|9090|8080)\b' || true
    ;;
  *)
    echo "usage: bash ops/scripts/port-forward.sh start|stop|status" >&2
    exit 1
    ;;
esac
