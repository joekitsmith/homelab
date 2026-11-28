# platform/traefik

Helm values for Traefik, which routes requests to apps through the Gateway API. The chart creates one shared `Gateway`, `traefik-gateway` in the `traefik` namespace, with an HTTP listener that accepts routes from every namespace. Each app ships its own `HTTPRoute` that names it as a parent:

```yaml
parentRefs:
  - name: traefik-gateway
    namespace: traefik
```

The Ingress provider is off. For HTTPS from Traefik itself, see [docs/tls.md](../../docs/tls.md).
