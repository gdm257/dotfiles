# kind schema generation fixture

Replays `task kinds:generate` / `task kinds:check` against a small manifest tree, then asserts
the generated JSON Schemas and the drift/broken-manifest behavior.

Run from the repository root:

```sh
python fixtures/kind-schemas/check.py
```

Scenarios:

- `manifests/01-core.yaml` / `02-gamma.yaml`: group expansion and defaults propagation, an
  unreferenced group, array/bool/number inference, common metadata fields.
- `broken/missing-kind.yaml`: generation fails loudly.
- Real tree: `task kinds:check` is clean after generation.
