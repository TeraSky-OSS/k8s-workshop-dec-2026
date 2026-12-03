#!/usr/bin/env bash

set -euo pipefail

usage() {
  cat >&2 <<'EOF'
Usage: install-vcluster.sh

Downloads missing kubectl and vcluster CLIs into ~/.local/bin, creates the
vCluster in the host-cluster namespace, and prints its kubeconfig.
The vCluster name and host-cluster namespace are both the short hostname of
the machine running the script.

If kubectl already has a current context, that context is used as the host
cluster and no Google Cloud steps run. Otherwise the script installs gcloud if
missing, logs you in, lets you select a project and a GKE cluster, and
connects kubectl to it.

The kubeconfig may contain credentials. Redirect stdout to save it:
  umask 077 && ./scripts/install-vcluster.sh > "$(hostname -s).kubeconfig"

Without a current kubectl context, Google Cloud authentication may open a
browser. You need permission to list GKE clusters and create
namespaces/resources in the selected cluster.
EOF
}

if [[ $# -ne 0 ]]; then
  usage
  exit 2
fi

hostname=$(hostname -s)
if [[ -z $hostname ]]; then
  printf 'Error: could not determine the machine short hostname.\n' >&2
  exit 1
fi

name=$hostname
namespace=$hostname

if [[ ${#name} -gt 63 || ! $name =~ ^[a-z0-9]([-a-z0-9]*[a-z0-9])?$ ]]; then
  printf 'Error: vCluster name must be a lowercase DNS label: %s\n' "$name" >&2
  exit 2
fi

if [[ ${#namespace} -gt 63 || ! $namespace =~ ^[a-z0-9]([-a-z0-9]*[a-z0-9])?$ ]]; then
  printf 'Error: namespace must be a lowercase DNS label: %s\n' "$namespace" >&2
  exit 2
fi

if ! command -v curl >/dev/null 2>&1 || ! command -v tar >/dev/null 2>&1; then
  printf 'Error: curl and tar are required to download and unpack the CLI tools.\n' >&2
  exit 1
fi

os=$(uname -s)
architecture=$(uname -m)
case "$os:$architecture" in
  Darwin:arm64|Darwin:aarch64)
    platform_os=darwin
    platform_arch=arm64
    gcloud_archive=google-cloud-cli-darwin-arm.tar.gz
    ;;
  Darwin:x86_64)
    platform_os=darwin
    platform_arch=amd64
    gcloud_archive=google-cloud-cli-darwin-x86_64.tar.gz
    ;;
  Linux:arm64|Linux:aarch64)
    platform_os=linux
    platform_arch=arm64
    gcloud_archive=google-cloud-cli-linux-arm.tar.gz
    ;;
  Linux:x86_64|Linux:amd64)
    platform_os=linux
    platform_arch=amd64
    gcloud_archive=google-cloud-cli-linux-x86_64.tar.gz
    ;;
  *)
    printf 'Error: unsupported platform: %s %s (supported: macOS/Linux amd64/arm64).\n' \
      "$os" "$architecture" >&2
    exit 1
    ;;
esac

install_dir=${XDG_BIN_HOME:-"$HOME/.local/bin"}
mkdir -p "$install_dir"
original_path=$PATH
PATH="$install_dir:$PATH"
export PATH

temp_dir=$(mktemp -d)
trap 'rm -rf "$temp_dir"' EXIT

if ! command -v kubectl >/dev/null 2>&1; then
  if ! command -v shasum >/dev/null 2>&1 && ! command -v sha256sum >/dev/null 2>&1; then
    printf 'Error: shasum or sha256sum is required to verify the kubectl download.\n' >&2
    exit 1
  fi

  printf 'Resolving the latest kubectl release...\n' >&2
  kubectl_version=$(curl -fsSL https://dl.k8s.io/release/stable.txt)
  if [[ ! $kubectl_version =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    printf 'Error: received an invalid kubectl version: %s\n' "$kubectl_version" >&2
    exit 1
  fi

  kubectl_url="https://dl.k8s.io/release/${kubectl_version}/bin/${platform_os}/${platform_arch}/kubectl"
  kubectl_file="$temp_dir/kubectl"
  printf 'Downloading kubectl %s...\n' "$kubectl_version" >&2
  curl -fsSL "$kubectl_url" -o "$kubectl_file"
  kubectl_checksum=$(curl -fsSL "${kubectl_url}.sha256")

  if [[ ! $kubectl_checksum =~ ^[[:xdigit:]]{64}$ ]]; then
    printf 'Error: received an invalid kubectl checksum.\n' >&2
    exit 1
  fi
  if command -v shasum >/dev/null 2>&1; then
    printf '%s  %s\n' "$kubectl_checksum" "$kubectl_file" | shasum -a 256 --check --status
  else
    printf '%s  %s\n' "$kubectl_checksum" "$kubectl_file" | sha256sum --check --status
  fi

  chmod 0755 "$kubectl_file"
  mv "$kubectl_file" "$install_dir/kubectl"
fi

if ! command -v vcluster >/dev/null 2>&1; then
  vcluster_file="$temp_dir/vcluster"
  vcluster_url="https://github.com/loft-sh/vcluster/releases/latest/download/vcluster-${platform_os}-${platform_arch}"
  printf 'Downloading vcluster CLI for %s/%s...\n' "$platform_os" "$platform_arch" >&2
  curl -fsSL "$vcluster_url" -o "$vcluster_file"
  chmod 0755 "$vcluster_file"
  mv "$vcluster_file" "$install_dir/vcluster"
fi

case ":$original_path:" in
  *":$install_dir:"*) ;;
  *)
    printf 'For future terminals, add this to your shell configuration: export PATH="%s:$PATH"\n' \
      "$install_dir" >&2
    ;;
esac

connect_gke_with_gcloud() {
  if [[ $platform_os == darwin ]] && ! command -v python3 >/dev/null 2>&1; then
    printf 'Error: Google Cloud CLI on macOS requires Python 3.10 or newer. Install Python 3.10+ and rerun.\n' >&2
    exit 1
  fi

  if ! command -v gcloud >/dev/null 2>&1; then
    sdk_dir="$install_dir/google-cloud-sdk"
    if [[ -e $sdk_dir ]]; then
      printf 'Error: %s already exists but gcloud is not available; move it aside and retry.\n' \
        "$sdk_dir" >&2
      exit 1
    fi

    printf 'Downloading Google Cloud CLI...\n' >&2
    curl -fsSL "https://dl.google.com/dl/cloudsdk/channels/rapid/downloads/${gcloud_archive}" \
      -o "$temp_dir/$gcloud_archive"
    tar -xzf "$temp_dir/$gcloud_archive" -C "$temp_dir"
    mv "$temp_dir/google-cloud-sdk" "$sdk_dir"
    ln -s "$sdk_dir/bin/gcloud" "$install_dir/gcloud"
  fi

  if ! command -v gke-gcloud-auth-plugin >/dev/null 2>&1; then
    printf 'Installing GKE kubectl authentication plugin...\n' >&2
    if ! gcloud components install gke-gcloud-auth-plugin --quiet >&2; then
      printf 'Error: could not install gke-gcloud-auth-plugin. Install it with your Google Cloud CLI package manager, then rerun this script.\n' >&2
      exit 1
    fi
  fi
  if ! command -v gke-gcloud-auth-plugin >/dev/null 2>&1; then
    sdk_root=$(gcloud info --format='value(installation.sdk_root)')
    if [[ -x "$sdk_root/bin/gke-gcloud-auth-plugin" ]]; then
      ln -s "$sdk_root/bin/gke-gcloud-auth-plugin" "$install_dir/gke-gcloud-auth-plugin"
    else
      printf 'Error: gke-gcloud-auth-plugin was not found on PATH after installation.\n' >&2
      exit 1
    fi
  fi

  if ! gcloud auth print-access-token >/dev/null 2>"$temp_dir/gcloud-auth-error"; then
    printf 'Google Cloud credentials are missing or expired; starting Google Cloud login...\n' >&2
    if ! gcloud auth login >&2; then
      printf 'Error: Google Cloud login failed. Run `gcloud auth login` and rerun this script.\n' >&2
      exit 1
    fi
    if ! gcloud auth print-access-token >/dev/null; then
      printf 'Error: Google Cloud credentials are still unavailable after login. Check the selected account and try again.\n' >&2
      exit 1
    fi
  fi

  project=$(gcloud config get-value project 2>/dev/null || true)
  if [[ -z $project || $project == '(unset)' ]]; then
    printf 'No default Google Cloud project is configured. Fetching accessible projects...\n' >&2
    project_output=$(gcloud projects list --format='value(projectId)')
    projects=()
    while IFS= read -r project_id; do
      [[ -n $project_id ]] && projects[${#projects[@]}]=$project_id
    done <<< "$project_output"

    if [[ ${#projects[@]} -eq 0 ]]; then
      printf 'Error: no accessible Google Cloud projects were found.\n' >&2
      exit 1
    fi

    printf 'Select a Google Cloud project:\n' >&2
    for index in "${!projects[@]}"; do
      printf '  %d) %s\n' "$((index + 1))" "${projects[$index]}" >&2
    done
    if [[ ! -r /dev/tty ]]; then
      printf 'Error: project selection requires an interactive terminal.\n' >&2
      exit 1
    fi
    printf 'Project number: ' >&2
    IFS= read -r selection </dev/tty
    if [[ ! $selection =~ ^[0-9]+$ ]]; then
      printf 'Error: invalid project selection.\n' >&2
      exit 2
    fi
    selection_number=$((10#$selection))
    if (( selection_number < 1 || selection_number > ${#projects[@]} )); then
      printf 'Error: invalid project selection.\n' >&2
      exit 2
    fi
    project=${projects[$((selection_number - 1))]}
  fi

  printf 'Listing GKE clusters in project %s...\n' "$project" >&2
  cluster_output=$(gcloud container clusters list --project "$project" --format='csv[no-heading](name,location)')
  cluster_names=()
  cluster_locations=()
  while IFS=, read -r cluster_name cluster_location; do
    [[ -n $cluster_name && -n $cluster_location ]] || continue
    cluster_names[${#cluster_names[@]}]=$cluster_name
    cluster_locations[${#cluster_locations[@]}]=$cluster_location
  done <<< "$cluster_output"

  if [[ ${#cluster_names[@]} -eq 0 ]]; then
    printf 'Error: no GKE clusters were found in project %s.\n' "$project" >&2
    exit 1
  fi

  printf 'Select a GKE cluster:\n' >&2
  for index in "${!cluster_names[@]}"; do
    printf '  %d) %s (%s)\n' "$((index + 1))" "${cluster_names[$index]}" \
      "${cluster_locations[$index]}" >&2
  done
  if [[ ! -r /dev/tty ]]; then
    printf 'Error: GKE cluster selection requires an interactive terminal.\n' >&2
    exit 1
  fi
  printf 'Cluster number: ' >&2
  IFS= read -r selection </dev/tty
  if [[ ! $selection =~ ^[0-9]+$ ]]; then
    printf 'Error: invalid cluster selection.\n' >&2
    exit 2
  fi
  selection_number=$((10#$selection))
  if (( selection_number < 1 || selection_number > ${#cluster_names[@]} )); then
    printf 'Error: invalid cluster selection.\n' >&2
    exit 2
  fi

  cluster_index=$((selection_number - 1))
  cluster_name=${cluster_names[$cluster_index]}
  cluster_location=${cluster_locations[$cluster_index]}
  printf 'Fetching credentials for GKE cluster %s in %s...\n' "$cluster_name" "$cluster_location" >&2
  gcloud container clusters get-credentials "$cluster_name" \
    --location "$cluster_location" \
    --project "$project" >&2
}

if parent_context=$(kubectl config current-context 2>/dev/null) && [[ -n $parent_context ]]; then
  printf 'Using the current kubectl context as the host cluster: %s\n' "$parent_context" >&2
else
  connect_gke_with_gcloud

  if ! parent_context=$(kubectl config current-context); then
    printf 'Error: kubectl could not read the GKE context after fetching credentials.\n' >&2
    exit 1
  fi

  if [[ -z $parent_context ]]; then
    printf 'Error: no current kubectl context was set for the selected GKE cluster.\n' >&2
    exit 1
  fi
fi

printf 'Creating vCluster %s in namespace %s on host context %s...\n' \
  "$name" "$namespace" "$parent_context" >&2
if ! kubectl get namespace "$namespace" --output=name >/dev/null; then
  printf 'Error: expected namespace %s to already exist in the host cluster and be accessible.\n' \
    "$namespace" >&2
  exit 1
fi

vcluster create "$name" \
  --namespace "$namespace" \
  --connect >&2

if ! vcluster_context=$(kubectl config current-context); then
  printf 'Error: vCluster was created, but kubectl could not read the active context.\n' >&2
  exit 1
fi

printf 'Connected kubectl context: %s\n' "$vcluster_context" >&2
kubectl config view --minify --raw
