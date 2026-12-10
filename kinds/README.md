# Kind JSON Schemas

`kinds/<kind>.json` are JSON Schemas for Manifest Items, one file per Kind in use. They are
generated from `manifests/`; do not edit them by hand.

```sh
task kinds:generate   # write kinds/*.json from manifests
task kinds:check      # fail when kinds/*.json drift from manifests
```

Every schema contains these common fields:

| field | shape |
|---|---|
| `kind` | `const`, the only required field |
| `name` | string |
| `labels` | array of `key=value` strings |
| `annotations` | array of free-form strings |
| `platforms` | string or string array (engine-reserved) |

Kind-specific fields and their types come from the Items that currently use the Kind. Nested
objects are not expanded, and `additionalProperties: true` keeps the open declaration-field
model: Receivers remain the authority for field requiredness and value domains.
