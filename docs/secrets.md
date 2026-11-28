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

## Rotation

1. Generate a new pair in a separate directory: `SECRETS_DIR=.secrets/new bootstrap/sealing-key.sh generate`.
2. Install it into every cluster with `SECRETS_DIR=.secrets/new bootstrap/sealing-key.sh install --context <name>`, then restart the controller. The controller keeps old keys for decrypting and seals with the newest.
3. Seal every secret again from its `*.secret.yaml` with `SEALING_CERT=.secrets/new/sealed-secrets.crt`, and commit the results.
4. Once everything is re-sealed and deployed, delete the old key secret from each cluster, move the new files into `.secrets/`, and update the copy in your password manager.
