# Adding an app

Step-by-step guide from "the app repo publishes an image to GHCR" to "the app is live". Everything for an app lives in its own folder under `apps/`, and a new folder is deployed automatically.

## What the app needs

- A public image on GHCR for `linux/arm64`, which is what the server runs.
- One HTTP port, and a health endpoint that answers `200` when the process is up.
- A non-root user, and no need to write to its own filesystem. The template runs the container with a read-only root filesystem; if the app writes somewhere, mount an `emptyDir` there.
- Every setting from environment variables.

## 1. Copy the template

```bash
name=myapp
cp -r apps/_template apps/$name
perl -pi -e "s/app-name/$name/g" $(find apps/$name -name '*.yaml')
```

This renames the namespace, Deployment, Service, route, image and hostnames. The Argo CD Application and the namespace take the folder's name, so the folder name is the app's name everywhere. Replace `apps/$name/README.md` with a short description of the app.

## 2. Adjust it to the app

In `apps/$name/base/`:

- The image is `ghcr.io/joekitsmith/$name`. If the image has another name, change it in `deployment.yaml` and in the `images:` block of both overlays, where the names must match.
- The port is `8080` in `service.yaml`, `deployment.yaml`, `httproute.yaml` and `networkpolicies.yaml`. Change all four if the app listens elsewhere.
- The probes use `/health`. Change the path in `deployment.yaml` if the app differs.
- The container runs as user `10001`. Change `runAsUser` and `runAsGroup` if the image uses another.
- Set resource requests and limits from what the app really uses.

In `apps/$name/overlays/local` and `apps/$name/overlays/pi`:

- Set `newTag` in `kustomization.yaml` to the release to deploy. Do not use `latest`.
- The hostnames are `$name.localhost` locally and `$name.joekitsmith.dev` on the server. Change them in the `HTTPRoute` patch if the app should live elsewhere.

`networkpolicies.yaml` denies all traffic in the namespace and then allows only DNS and Traefik reaching the app on its port. The app cannot make any outbound connection until you allow it. Allow each destination the app needs, and nothing more. For a service outside the cluster, allow its addresses and port:

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-example-api
spec:
  podSelector:
    matchLabels:
      app.kubernetes.io/name: myapp
  policyTypes: [Egress]
  egress:
    - to:
        - ipBlock:
            cidr: 203.0.113.0/24
      ports:
        - port: 443
          protocol: TCP
```

For another workload in the cluster, such as a database, match its pods with a `podSelector` in the `to` instead, and add a matching ingress policy on that workload. `apps/dyfal-donc/base/networkpolicies.yaml` has both.

Settings that differ per cluster can go in a `configMapGenerator` in each overlay, as in `apps/dyfal-donc`. Credentials are sealed per overlay; see [Secrets](secrets.md#app-credentials).

For limits per client address, or to remove a path prefix before the app sees it, `apps/dyfal-donc/base/rate-limits.yaml` and `strip-api.yaml` show Traefik Middlewares attached to a route rule.

## 3. Check it

```bash
mise run validate
mise run scan
```

Then add a row for the app to [resources.md](resources.md) once you have seen what it uses: `kubectl top pods -n $name` on the local cluster.

## 4. Try it on the local cluster

Push the branch, then point the local cluster at it:

```bash
TARGET_REVISION=<branch> mise run local-bootstrap
kubectl -n argocd get applications
curl -H "Host: $name.localhost" http://127.0.0.1/
```

The `apps` ApplicationSet creates an Application called `$name` from `apps/$name/overlays/local`. After merging, run `mise run local-bootstrap` once without `TARGET_REVISION` to return the cluster to `main`.

## 5. Go live on the server

Merging to `main` is enough for the cluster: the server's ApplicationSet picks up `apps/$name/overlays/pi`. For the public hostname, the Cloudflare tunnel also needs a route and a DNS record for it, which are managed in [terraform/cloudflare](../terraform/cloudflare/README.md) and applied by hand.

## Updating an app

Edit `newTag` in each overlay and merge. Read the app's release notes first: a release with a breaking change, or one that needs manual work, should say so at the top.
