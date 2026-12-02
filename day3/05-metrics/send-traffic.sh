#!/usr/bin/env bash
# Sends a little traffic to hello-web through the Ingress: mostly good requests, some 404s.
# Usage: ./send-traffic.sh [count]     (default 120 requests, about 2 minutes)
set -euo pipefail
# shellcheck disable=SC1091
source "$(dirname "$0")/../../lab.env"
COUNT="${1:-120}"
HOST="http://${STUDENT}.${INGRESS_DOMAIN}"
echo "Sending $COUNT requests to $HOST (Ctrl+C to stop)"
for i in $(seq 1 "$COUNT"); do
  curl -s -o /dev/null "$HOST/"
  if (( i % 10 == 0 )); then
    code=$(curl -s -o /dev/null -w '%{http_code}' "$HOST/this-page-does-not-exist")
    echo "request $i: sent one bad request -> HTTP $code"
  fi
  sleep 1
done
echo "done"
