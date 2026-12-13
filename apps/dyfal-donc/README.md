# apps/dyfal-donc

Kustomize manifests for the dyfal-donc Welsh course app: `base/` holds the shared resources, and `overlays/local` and `overlays/pi` hold the settings, image tags and credentials for the local cluster and the server.

## Workloads

| Workload | Image | Port | Liveness | Readiness |
|---|---|---|---|---|
| `api` | `ghcr.io/joekitsmith/dyfal-donc-api` | 8000 | `/health` | `/ready` |
| `tts` | `ghcr.io/joekitsmith/dyfal-donc-tts` | 8001 | `/health` | `/health` |
| `web` | `ghcr.io/joekitsmith/dyfal-donc-web` | 3000 | `/health` | `/health` |
| `postgres` | `postgres` | 5432 | `pg_isready` | `pg_isready` |

`api` creates any missing tables in an init container before it starts. It becomes not ready while Postgres is unreachable and recovers by itself. `tts` takes a few seconds to load its voices, so it has a startup probe.

The app images run as user 10001 with a read-only root filesystem. The passkey and cookie settings are in `api-settings`, generated per overlay: they name the exact host the app is served from, and changing `WEBAUTHN_RP_ID` later makes existing passkeys unusable.

## Routing

The `dyfal-donc` HTTPRoute attaches to the shared Gateway. `/` goes to `web` and `/api` goes to `api`, with the `/api` prefix removed first by the `strip-api` Middleware. Each overlay sets the hostname: `dyfal-donc.localhost` on the local cluster and `dyfal-donc.joekitsmith.dev` on the server. The route adds no response headers: `web` and `api` set their own.

## Rate limits

Each limit is a Traefik `Middleware` attached to the route's rule. It answers `429` with a `Retry-After` header once the rate and burst are used up. The limiter groups requests by the `CF-Connecting-IP` header.

| Route | Rate | Burst | Middleware |
|---|---|---|---|
| `/api/auth/guest` | 10 per minute | 10 | `limit-auth-guest` |
| `/api/auth/recovery/` | 10 per minute | 5 | `limit-auth-recovery` |
| `/api/auth/` | 5 per second | 20 | `limit-auth` |
| `/api/me/problem-reports` | 5 per minute | 3 | `limit-problem-reports` |
| `/api/exercises/` | 20 per second | 40 | `limit-speech` |
| `/api/items/` | 20 per second | 40 | `limit-speech` |

- A route with its own row is not counted against `/api/auth/`.
- A request without the header, such as any request to the local cluster, shares one allowance per route with every other request without it.

## Network policies

All traffic in the namespace is denied unless a policy allows it. What is allowed:

| From | To |
|---|---|
| Traefik | `web` on 3000 and `api` on 8000 |
| `api` | `postgres` on 5432 and `tts` on 8001 |
| every pod | DNS |

No pod has access to the internet, the Kubernetes API or other namespaces.

## Image tags

Each overlay pins the three app images to a release tag in its `images:` block. Edit the tag by hand to deploy a new release, and read the release notes first: a release with a breaking change, or one that needs manual work on the database, says so at the top. Do not deploy `latest`.

## Postgres

A single `postgres` StatefulSet with one replica and a persistent volume (2Gi locally, 10Gi on the server). It is a single instance and is not backed up. Moving to a new Postgres major version (for example 17 to 18) is a manual dump and restore.

The database name, user and password are in the `database-credentials` Secret, which also carries the `DATABASE_URL` the API reads. Each overlay has its own sealed copy; see [docs/secrets.md](../../docs/secrets.md).
