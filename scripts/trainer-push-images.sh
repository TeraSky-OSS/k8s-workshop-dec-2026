#!/usr/bin/env bash
# TRAINER ONLY. Builds hello-web v1 and v2 and pushes them to
# $REGISTRY/$REGISTRY_PROJECT (values from lab.env), so Day 2 does not depend on every participant finishing Day 1 labs 2-3.
# Run `docker login "$REGISTRY"` first (type the password when asked; it is never stored here).
# Safe to re-run: the same tags are simply rebuilt and pushed again.
set -euo pipefail
cd "$(dirname "$0")/.."

[[ -f lab.env ]] || { echo "lab.env not found. Run: cp lab.env.example lab.env  (then edit it)"; exit 1; }
# shellcheck disable=SC1091
source lab.env

src="day1/docker/hello-web"
platform="${PLATFORM:-linux/amd64}"      # cluster nodes' architecture; override: PLATFORM=linux/arm64
image="$REGISTRY/$REGISTRY_PROJECT/hello-web"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

for v in v1 v2; do
  cp "$src/Dockerfile" "$tmp/Dockerfile"
  # generate the page here, so edits to the participants' copy of index.html cannot leak in
  printf '<h1>Hello from hello-web %s</h1>\n' "$v" > "$tmp/index.html"
  docker build --platform "$platform" --tag "$image:$v" "$tmp"
  docker push "$image:$v"
done

echo "Pushed $image:v1 and $image:v2"
