# homelab
k3s + Argo CD on a Raspberry Pi, serving joekitsmith.dev

## Architecture

```mermaid
flowchart LR
    browser([Browser]) --> cloudflare[Cloudflare]
    cloudflare -->|tunnel| cloudflared
    cloudflared --> traefik[Traefik Gateway]
    traefik -->|HTTPRoute| apps[Apps]
    github[(GitHub: this repo)] --->|watched by| argocd[Argo CD]
    argocd --->|applies| apps
    classDef inCluster fill:#1f3a5f,stroke:#58a6ff,color:#ffffff
    class cloudflared,traefik,apps,argocd inCluster
```

The shaded boxes run in the k3s cluster.

Cloudflare terminates HTTPS, and a tunnel carries requests to `cloudflared` in the cluster, which hands them to Traefik. Each app ships an `HTTPRoute` that attaches to Traefik's shared Gateway. Argo CD watches this repository and applies what is in it: platform components from `platform/` and every app under `apps/`. The local k3d cluster runs the same manifests without the tunnel, so an app is at `<name>.localhost` there.

## Layout

| Path | Contents |
|---|---|
| `bootstrap/` | Scripts that create the cluster, install the sealing key and install Argo CD |
| `clusters/local`, `clusters/pi` | The Argo CD Applications for the local cluster and for the server, including the `apps` ApplicationSet |
| `platform/` | Argo CD itself, Gateway API, Traefik, Sealed Secrets and the tunnel connector |
| `apps/` | One folder per app, each with a `base/` and `overlays/{local,pi}/`, plus `_template/` |
| `terraform/cloudflare/` | The Cloudflare tunnel, routes and DNS records |
| `docs/` | Guides and reference |
| `.mise/tasks/` | The tasks listed by `mise tasks` |

## Documentation

- [Adding an app](docs/adding-an-app.md)
- [Secrets](docs/secrets.md)
- [Security](docs/security.md)
- [TLS](docs/tls.md)
- [Resource budget](docs/resources.md)
- [Platform components](platform/README.md)

## Development

Install [mise](https://mise.jdx.dev), then from the repo root:

```bash
mise install                       # install the pinned tools
mise tasks                         # list the available tasks
mise run validate                  # lint, render and schema-check everything
mise run scan                      # secret and misconfiguration scans
mise run local-up                  # create (or start) the local k3d cluster
mise run local-down                # delete it
mise run local-bootstrap           # sealing key and Argo CD on the local cluster
mise exec -- pre-commit install    # run the checks on every commit
```

CI runs `validate` and `scan` on every pull request.

## Versions

CLI tools are pinned exactly in `mise.toml`, the k3s version in `bootstrap/versions.env`, and Helm chart versions in the Argo CD Applications that deploy them. A new release is only adopted once it is at least 7 days old; see [Supply chain](docs/security.md#supply-chain) for how to update a tool and for the process for security fixes.
