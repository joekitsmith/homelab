#!/usr/bin/env bash
set -euo pipefail

# Pinned k3s version
# shellcheck source=bootstrap/versions.env
source "$(dirname "${BASH_SOURCE[0]}")/versions.env"

CLUSTER_NAME=${CLUSTER_NAME:-homelab}
CONTEXT="k3d-${CLUSTER_NAME}"
IMAGE="rancher/k3s:${K3S_VERSION//+/-}"

# Fail early if a prerequisite is missing
for tool in k3d kubectl; do
  command -v "$tool" >/dev/null || { echo "${tool} not found; run 'mise install'" >&2; exit 1; }
done
docker info >/dev/null 2>&1 || { echo "Docker is not running" >&2; exit 1; }

port_in_use() { nc -z 127.0.0.1 "$1" >/dev/null 2>&1; }

if k3d cluster list "$CLUSTER_NAME" >/dev/null 2>&1; then
  # Reuse the existing cluster, starting it if it is stopped
  echo "cluster ${CLUSTER_NAME} already exists"
  k3d cluster start "$CLUSTER_NAME"
else
  # Use 80/443 unless either is taken, in which case use 8080/8443 (HTTP_PORT and HTTPS_PORT override)
  if [ -z "${HTTP_PORT:-}" ] && [ -z "${HTTPS_PORT:-}" ]; then
    if port_in_use 80 || port_in_use 443; then
      HTTP_PORT=8080
      HTTPS_PORT=8443
    fi
  fi
  HTTP_PORT=${HTTP_PORT:-80}
  HTTPS_PORT=${HTTPS_PORT:-443}

  # Single-node cluster; Traefik and the Gateway API CRDs are managed from git instead
  k3d cluster create "$CLUSTER_NAME" \
    --image "$IMAGE" \
    --servers 1 \
    --agents 0 \
    --k3s-arg "--disable=traefik@server:0" \
    --k3s-arg "--disable=gateway-api-crd@server:0" \
    --port "${HTTP_PORT}:80@loadbalancer" \
    --port "${HTTPS_PORT}:443@loadbalancer" \
    --wait
  echo "HTTP on localhost:${HTTP_PORT}, HTTPS on localhost:${HTTPS_PORT}"
fi

# Point kubectl at the cluster
k3d kubeconfig merge "$CLUSTER_NAME" --kubeconfig-merge-default --kubeconfig-switch-context >/dev/null
kubectl --context "$CONTEXT" wait --for=condition=Ready node --all --timeout=120s

# Warn if the running k3s differs from the pinned version
running=$(kubectl --context "$CONTEXT" get nodes -o jsonpath='{.items[0].status.nodeInfo.kubeletVersion}')
if [ "$running" != "$K3S_VERSION" ]; then
  echo "warning: cluster runs ${running} but ${K3S_VERSION} is pinned; recreate it with 'mise run local-down' and 'mise run local-up'" >&2
fi
