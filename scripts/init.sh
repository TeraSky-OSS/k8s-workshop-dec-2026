#!/usr/bin/env bash
# Fills the __PLACEHOLDERS__ in the lab files with the values from lab.env.
# Safe to run again: it only changes files that still contain a placeholder.
set -euo pipefail
cd "$(dirname "$0")/.."

[[ -f lab.env ]] || { echo "lab.env not found. Run: cp lab.env.example lab.env  (then edit it)"; exit 1; }
# shellcheck disable=SC1091
source lab.env

# placeholder|value   (plain list: works with old bash too)
PAIRS=(
  "__STUDENT__|$STUDENT"
  "__REGISTRY__|$REGISTRY"
  "__REGISTRY_PROJECT__|$REGISTRY_PROJECT"
  "__INGRESS_CLASS__|$INGRESS_CLASS"
  "__INGRESS_DOMAIN__|$INGRESS_DOMAIN"
  "__GRAFANA_URL__|$GRAFANA_URL"
  "__KIBANA_URL__|$KIBANA_URL"
  "__ARGOCD_URL__|$ARGOCD_URL"
  "__GITOPS_REPO_URL__|${GITOPS_REPO_URL//STUDENT/$STUDENT}"
)

files=$(grep -rlE '__[A-Z_]+__' day1 day2 day3 day4 README.md 2>/dev/null || true)
[[ -n "$files" ]] || { echo "Nothing to do: no placeholders left."; exit 0; }

for f in $files; do
  for pair in "${PAIRS[@]}"; do
    k="${pair%%|*}"; v="${pair#*|}"
    # '|' is the sed delimiter; escape '&' and '\' in the value
    v="${v//\\/\\\\}"; v="${v//&/\\&}"
    if sed --version >/dev/null 2>&1; then sed -i "s|$k|$v|g" "$f"; else sed -i '' "s|$k|$v|g" "$f"; fi
  done
  echo "updated $f"
done
left=$(grep -rnE '__[A-Z_]+__' day1 day2 day3 day4 || true)
[[ -z "$left" ]] || { echo "WARNING: unknown placeholders left:"; echo "$left"; }
echo "Done. Check with: git diff --stat"
