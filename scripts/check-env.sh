#!/usr/bin/env bash
# Shows where you are. Run it before every lab.
set -uo pipefail
echo "kubectl context : $(kubectl config current-context 2>&1)"
echo "namespace       : $(kubectl config view --minify --output 'jsonpath={..namespace}' 2>/dev/null)"
echo "who am i        : $(kubectl auth whoami -o jsonpath='{.status.userInfo.username}' 2>&1)"
echo "docker          : $(docker version --format '{{.Server.Version}}' 2>&1 | head -1)"
echo "helm            : $(helm version --short 2>&1 | head -1)"
echo "git             : $(git --version 2>&1)"
