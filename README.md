# homelab
k3s + Argo CD on a Raspberry Pi, serving joekitsmith.dev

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
