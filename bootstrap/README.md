# bootstrap

Scripts that create a cluster and hand it over to Argo CD, plus the pinned non-CLI versions they use (`versions.env`).

| Script | Purpose |
|---|---|
| `k3d-up.sh` | Local k3d cluster on the pinned k3s version |
| `k3s-install.sh` | Installs the pinned k3s on the server, with preflight checks |
| `sealing-key.sh` | Creates the shared Sealed Secrets key pair and installs it into a cluster |
| `argocd-install.sh` | Installs the pinned Argo CD chart and the root app for a cluster |

`argocd/` holds the root app for each cluster. Most of these scripts are wrapped by mise tasks (`mise tasks`).
