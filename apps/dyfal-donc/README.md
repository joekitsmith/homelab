# apps/dyfal-donc

Kustomize manifests for the dyfal-donc Welsh course app: `base/` holds the shared resources, and `overlays/local` and `overlays/pi` hold the settings and credentials for the local cluster and the server.

## Postgres

A single `postgres` StatefulSet with one replica and a persistent volume (2Gi locally, 10Gi on the server). It is a single instance and is not backed up. Moving to a new Postgres major version (for example 17 to 18) is a manual dump and restore.

The database name, user and password are in the `database-credentials` Secret, which also carries the `DATABASE_URL` the API reads. Each overlay has its own sealed copy; see [docs/secrets.md](../../docs/secrets.md).
