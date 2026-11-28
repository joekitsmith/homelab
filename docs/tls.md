# TLS

Traefik currently serves plain HTTP on the shared Gateway's `web` listener. On the server, Cloudflare terminates HTTPS and the tunnel carries requests to Traefik, so no certificate is needed in the cluster.

To serve HTTPS from Traefik itself:

1. Seal the certificate and key as a `kubernetes.io/tls` Secret in the `traefik` namespace; see [secrets.md](secrets.md).
2. Add a listener to `gateway.listeners` in `platform/traefik/values.yaml`:

   ```yaml
   websecure:
     port: 8443
     protocol: HTTPS
     namespacePolicy:
       from: All
     certificateRefs:
       - name: <secret name>
   ```

3. Attach routes to that listener with `sectionName: websecure` in their `parentRefs`.

The chart's `websecure` entrypoint listens on port 8443 and is exposed as 443 on the Service.
