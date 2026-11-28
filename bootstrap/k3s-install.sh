#!/usr/bin/env bash
set -euo pipefail

# Pinned k3s version
# shellcheck source=bootstrap/versions.env
source "$(dirname "${BASH_SOURCE[0]}")/versions.env"

SSD_MOUNT=${SSD_MOUNT:-/mnt/ssd}
STORAGE_DIR=${STORAGE_DIR:-${SSD_MOUNT}/k3s-storage}
CONFIG_FILE=/etc/rancher/k3s/config.yaml

fail() { echo "error: $*" >&2; exit 1; }

# Preflight checks
[ "$(id -u)" -eq 0 ] || fail "run as root, for example with sudo"
[ -n "${TLS_SAN:-}" ] || fail "set TLS_SAN to the server's Tailscale hostname"
[ "$(uname -m)" = "aarch64" ] || fail "expected an arm64 machine, found $(uname -m)"
grep -qw memory /sys/fs/cgroup/cgroup.controllers 2>/dev/null \
  || fail "the memory cgroup is not enabled; add 'cgroup_memory=1 cgroup_enable=memory' to /boot/firmware/cmdline.txt and reboot"
mountpoint -q "$SSD_MOUNT" || fail "${SSD_MOUNT} is not a mounted drive"
command -v curl >/dev/null || fail "curl is required"

# k3s configuration; Traefik and the Gateway API CRDs are managed from git instead
mkdir -p "$STORAGE_DIR" "$(dirname "$CONFIG_FILE")"
new_config=$(cat <<EOF
disable:
  - traefik
  - gateway-api-crd
write-kubeconfig-mode: "0644"
tls-san:
  - ${TLS_SAN}
default-local-storage-path: ${STORAGE_DIR}
EOF
)
config_changed=false
if [ "$(cat "$CONFIG_FILE" 2>/dev/null || true)" != "$new_config" ]; then
  printf '%s\n' "$new_config" > "$CONFIG_FILE"
  config_changed=true
fi

# Install the pinned version using the installer from the same release tag
installed=$(k3s --version 2>/dev/null | head -n 1 || true)
if [[ "$installed" != *"$K3S_VERSION"* ]]; then
  installer=$(mktemp)
  curl -sfL "https://raw.githubusercontent.com/k3s-io/k3s/${K3S_VERSION//+/%2B}/install.sh" -o "$installer"
  INSTALL_K3S_VERSION="$K3S_VERSION" sh "$installer"
  rm -f "$installer"
elif [ "$config_changed" = true ]; then
  systemctl restart k3s
fi

# Wait until the node is ready
k3s kubectl wait --for=condition=Ready node --all --timeout=180s
echo "k3s ${K3S_VERSION} is running; kubeconfig is /etc/rancher/k3s/k3s.yaml, served at ${TLS_SAN}"
