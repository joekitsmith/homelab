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

## Image tags

Each overlay pins the three app images to a release tag in its `images:` block. Edit the tag by hand to deploy a new release, and read the release notes first: a release with a breaking change, or one that needs manual work on the database, says so at the top. Do not deploy `latest`.

## Postgres

A single `postgres` StatefulSet with one replica and a persistent volume (2Gi locally, 10Gi on the server). It is a single instance and is not backed up. Moving to a new Postgres major version (for example 17 to 18) is a manual dump and restore.

The database name, user and password are in the `database-credentials` Secret, which also carries the `DATABASE_URL` the API reads. Each overlay has its own sealed copy; see [docs/secrets.md](../../docs/secrets.md).
