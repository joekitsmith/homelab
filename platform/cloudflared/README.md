# platform/cloudflared

Cloudflare Tunnel connector for the server: two `cloudflared` replicas that carry requests from Cloudflare to Traefik. It is not listed in `clusters/local` or `clusters/pi`, because it needs a tunnel token that does not exist until the tunnel is created.

The tunnel's public hostnames route to `http://traefik.traefik.svc.cluster.local:80`. The pods are ready only while the tunnel is connected, so they stay out of rotation if the token is wrong or Cloudflare is unreachable.

Network policies in `manifests/` deny all traffic and allow only DNS, Traefik on port 8000, and outbound TCP and UDP on port 7844, which is what the tunnel uses to reach Cloudflare.

To enable it on the server, in one commit:

1. Seal the token as described in [docs/secrets.md](../../docs/secrets.md#tunnel-token).
2. Add `cloudflared-token.sealed.yaml` to the `resources` in `manifests/kustomization.yaml`.
3. Add `../../platform/cloudflared` to `clusters/pi/kustomization.yaml`.
