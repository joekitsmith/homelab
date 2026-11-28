# Secrets

Secrets are committed only as [SealedSecrets](https://github.com/bitnami-labs/sealed-secrets): encrypted manifests that only the Sealed Secrets controller in a cluster can decrypt. Plain `Secret` manifests never go into git; files named `*.secret.yaml` and `*.unsealed.yaml` are ignored.

## Sealing key

Every cluster uses the same key pair, so a secret sealed once works on the local cluster and on the server. The key pair is created once, on your machine, and installed into each cluster before the controller starts.

```bash
bootstrap/sealing-key.sh generate                          # creates .secrets/sealed-secrets.{key,crt}
bootstrap/sealing-key.sh install --context k3d-homelab     # installs it into a cluster
```

`generate` refuses to overwrite an existing pair. Store both files in your password manager straight away. `install` prints the certificate fingerprint; the same value on every cluster means they share the key.

Keep a backup of the key pair. Without it, existing sealed secrets cannot be decrypted, and each secret has to be created and sealed again.

The controller is configured not to renew its key automatically, so the key pair stays the same on every cluster until you rotate it yourself.

## Sealing a secret

1. Write the secret as a normal Kubernetes `Secret` in a file called `<name>.secret.yaml`.
2. Seal it from the repo root:

   ```bash
   mise run seal path/to/app.secret.yaml
   ```

   This writes `path/to/app.sealed.yaml` next to it, using the certificate in `.secrets/`. Set `SEALING_CERT` to use a certificate somewhere else.
3. Commit the `*.sealed.yaml` file. The `*.secret.yaml` file stays local and is ignored by git.

A sealed secret is bound to its name and namespace, so changing either means sealing it again.

## Tunnel token

The Cloudflare Tunnel connector reads its token from a Secret called `cloudflared-token` in the `cloudflared` namespace. Once the tunnel exists, seal its token without putting it on the command line or in shell history:

```bash
read -rs TUNNEL_TOKEN
printf '%s' "$TUNNEL_TOKEN" | kubectl create secret generic cloudflared-token \
  --namespace cloudflared --from-file=token=/dev/stdin --dry-run=client -o yaml \
  > platform/cloudflared/manifests/cloudflared-token.secret.yaml
mise run seal platform/cloudflared/manifests/cloudflared-token.secret.yaml
unset TUNNEL_TOKEN
```

Then commit the `*.sealed.yaml` file and enable the connector as described in [platform/cloudflared](../platform/cloudflared/README.md).

## App credentials

Each app overlay holds its own sealed copy of the app's credentials, so the local cluster and the server use different values.

For dyfal-donc this is `database-credentials`, with the Postgres user, password and database name and the `DATABASE_URL` built from them. Generate the password and write the Secret without printing it, then seal it:

```bash
dir=apps/dyfal-donc/overlays/local
pw=$(openssl rand -hex 24)
cat > "$dir/database.secret.yaml" <<EOF
apiVersion: v1
kind: Secret
metadata:
  name: database-credentials
  namespace: dyfal-donc
stringData:
  POSTGRES_USER: dyfal
  POSTGRES_PASSWORD: ${pw}
  POSTGRES_DB: dyfal
  DATABASE_URL: postgresql+psycopg://dyfal:${pw}@postgres:5432/dyfal
EOF
unset pw
mise run seal "$dir/database.secret.yaml"
rm "$dir/database.secret.yaml"
```

Repeat with `overlays/pi` for the server. Postgres reads these values only when it first initialises its data directory, so sealing a new password for an existing database also needs `ALTER ROLE` run inside the pod.

## Rotation

1. Generate a new pair in a separate directory: `SECRETS_DIR=.secrets/new bootstrap/sealing-key.sh generate`.
2. Install it into every cluster and restart the controller, which reads its keys only at start-up. The old key stays for decrypting and the newest key is used for sealing.

   ```bash
   SECRETS_DIR=.secrets/new bootstrap/sealing-key.sh install --context <name>
   kubectl --context <name> -n kube-system rollout restart deploy/sealed-secrets
   ```

   To confirm the new key is in use, the certificate the controller serves should show the new fingerprint:

   ```bash
   kubeseal --context <name> --controller-name sealed-secrets --controller-namespace kube-system --fetch-cert | openssl x509 -noout -fingerprint -sha256
   ```
3. Seal every secret again from its `*.secret.yaml` with `SEALING_CERT=.secrets/new/sealed-secrets.crt`, and commit the results.
4. Once everything is re-sealed and deployed, remove the old key from each cluster and restart the controller. Key secrets are named `sealed-secrets-key-` followed by the first 8 characters of the certificate fingerprint:

   ```bash
   kubectl --context <name> -n kube-system get secrets -l sealedsecrets.bitnami.com/sealed-secrets-key
   kubectl --context <name> -n kube-system delete secret <old key secret>
   kubectl --context <name> -n kube-system rollout restart deploy/sealed-secrets
   ```

   Then move the new files into `.secrets/` and update the copy in your password manager.
