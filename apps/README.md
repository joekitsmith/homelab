# apps

One folder per application. Each has a `base/` and `overlays/{local,pi}/`, and ships its own `HTTPRoute`. A new folder here is deployed automatically: the `apps` ApplicationSet in each `clusters/` folder creates one Argo CD Application per `apps/<name>/overlays/<cluster>` directory, named `<name>` and deployed to the namespace `<name>`. `_template/` is skipped.

`_template/` is the copy-me skeleton for a new app; see `docs/adding-an-app.md`.
