#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

# Pinned chart version
# shellcheck source=bootstrap/versions.env
source "${repo_root}/bootstrap/versions.env"

fail() { echo "error: $*" >&2; exit 1; }

cluster=""
while [ $# -gt 0 ]; do
  case "$1" in
    --cluster) cluster=${2:-}; shift 2 ;;
    *) fail "unknown argument: $1" ;;
  esac
done

# kubectl context for the chosen cluster (KUBE_CONTEXT overrides)
case "$cluster" in
  local) context=${KUBE_CONTEXT:-k3d-${CLUSTER_NAME:-homelab}} ;;
  pi) context=${KUBE_CONTEXT:-pi} ;;
  *) fail "usage: argocd-install.sh --cluster local|pi" ;;
esac
TARGET_REVISION=${TARGET_REVISION:-main}

# Fail early if a prerequisite is missing
for tool in helm kubectl; do
  command -v "$tool" >/dev/null || fail "${tool} not found; run 'mise install'"
done
kubectl config get-contexts "$context" >/dev/null 2>&1 || fail "kubectl context ${context} not found"

# Install or upgrade Argo CD from the pinned chart
helm upgrade --install argocd argo-cd \
  --repo https://argoproj.github.io/argo-helm --version "$ARGOCD_CHART_VERSION" \
  --kube-context "$context" --namespace argocd --create-namespace \
  --values "${repo_root}/platform/argocd/values.yaml" \
  --wait --timeout 5m

# Hand the cluster over to git: the root app follows clusters/<cluster> on TARGET_REVISION
sed "s|targetRevision: main|targetRevision: ${TARGET_REVISION}|" "${repo_root}/bootstrap/argocd/root-${cluster}.yaml" \
  | kubectl --context "$context" apply -f -

# Wait for the root app to sync
kubectl --context "$context" -n argocd wait application/root --for=jsonpath='{.status.sync.status}'=Synced --timeout=180s
kubectl --context "$context" -n argocd wait application/root --for=jsonpath='{.status.health.status}'=Healthy --timeout=120s

echo "Argo CD is running; the root app follows clusters/${cluster} on ${TARGET_REVISION}"
echo "UI:       kubectl --context ${context} -n argocd port-forward svc/argocd-server 8080:443  (then https://localhost:8080, user admin)"
echo "Password: kubectl --context ${context} -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo"
