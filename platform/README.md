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
