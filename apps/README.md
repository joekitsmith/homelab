# apps

One folder per application. Each has a `base/` and `overlays/{local,pi}/`, and ships its own `HTTPRoute`. A new folder here is deployed automatically by the ApplicationSets in `clusters/`.

`_template/` is the copy-me skeleton for a new app; see `docs/adding-an-app.md`.
