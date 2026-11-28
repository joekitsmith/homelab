# platform

Third-party and shared components that every app relies on, each in its own folder. Helm-based components keep a `values.yaml` here and are deployed by Argo CD as multi-source Applications.

| Folder | Purpose |
|---|---|
| `argocd/` | Argo CD managing itself |
| `gateway-api/` | Pinned Gateway API CRDs (standard channel) |
| `traefik/` | Traefik values and the shared Gateway |
| `sealed-secrets/` | Sealed Secrets controller |
| `cloudflared/` | Cloudflare Tunnel connector (server only, not the local cluster) |
| `cnpg/` | CloudNativePG, only if an app needs Postgres |

## Adding a component

1. Create `platform/<name>/` with an `application.yaml` (an Argo CD Application), a `kustomization.yaml` that lists it, and any values or manifests.
2. Label the Application so a branch override can reach it:
   - `git-ref: helm-values` for an upstream Helm chart. Use two sources: the chart first, then this repo with `ref: values`.
   - `git-ref: path` for manifests kept in this repo. Use one source whose `path:` is a `manifests/` subfolder with its own `kustomization.yaml`, so the Application and its manifests are built separately.
3. Set the `argocd.argoproj.io/sync-wave` annotation. A wave starts only when the previous one is healthy.

   | Wave | Components |
   |---|---|
   | 0 | Argo CD |
   | 1 | Gateway API CRDs, Sealed Secrets |
   | 2 | Traefik |
   | 3 | Apps and cloudflared |

4. Add `../../platform/<name>` to `clusters/local/kustomization.yaml` and `clusters/pi/kustomization.yaml` as needed.

To try a branch on the local cluster, push it and run `TARGET_REVISION=<branch> mise run local-bootstrap`. The labels let the root app point every component at that branch.
