"""Generate per-Kind JSON Schemas from the Items that currently use each Kind."""
import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TASK = shutil.which("task")
ENGINE_KEYS = {"kind", "group", "platforms"}
COMMON_FIELDS = {"kind", "name", "labels", "annotations", "platforms"}
SCHEMA = "https://json-schema.org/draft/2020-12/schema"
TYPE_ORDER = ["string", "integer", "number", "boolean", "array", "object", "null"]


def fail(message):
    print(f"kinds: {message}", file=sys.stderr)
    raise SystemExit(1)


def render_all(manifests_dir):
    if TASK is None:
        fail("task is required to parse manifests")
    result = subprocess.run(
        [
            TASK,
            "--silent",
            "--taskfile",
            str(ROOT / "taskfile.d" / "kinds-dump.yaml"),
            "--dir",
            str(ROOT),
            "dump",
            f"MANIFESTS_DIR={manifests_dir.as_posix()}",
        ],
        cwd=ROOT,
        capture_output=True,
        text=True,
        encoding="utf-8",
    )
    if result.returncode != 0:
        fail(result.stderr.strip() or result.stdout.strip() or "manifest render failed")
    rendered = {}
    for line in result.stdout.splitlines():
        if not line:
            continue
        path, _, payload = line.partition("\t")
        if not payload:
            fail(f"cannot render {path}")
        try:
            data = json.loads(payload)
        except json.JSONDecodeError as error:
            fail(f"cannot parse {path}: {error}")
        # fromYaml returns nil for empty manifests; the engine treats that as empty.
        if data is None:
            data = {}
        rendered[path] = data
    if not rendered:
        fail(f"no manifest found in {manifests_dir}")
    return rendered


def validate_platforms(manifest, number, value):
    if isinstance(value, str):
        values = [value]
    elif isinstance(value, list):
        for entry in value:
            if not isinstance(entry, str):
                fail(f"{manifest}: item #{number} invalid platform '{entry}'")
        values = value
    else:
        fail(f"{manifest}: item #{number} invalid platform '{value}'")
    for platform in values:
        parts = platform.split("/")
        if (
            parts[0] not in ("windows", "linux", "darwin")
            or len(parts) > 2
            or (len(parts) == 2 and parts[1] == "")
        ):
            fail(f"{manifest}: item #{number} invalid platform '{platform}'")


# Mirrors manifest:dispatch expansion and validation; schemas must match engine output.
def walk(manifest, data):
    if not isinstance(data, dict):
        fail(f"{manifest}: manifest is not a map")
    unknown = sorted(set(data) - {"items", "groups"})
    if unknown:
        fail(f"{manifest}: item #1 unknown top-level key '{unknown[0]}'")
    groups = data.get("groups") or {}
    items = data.get("items") or []
    if not isinstance(groups, dict):
        fail(f"{manifest}: groups is not a map")
    if not isinstance(items, list):
        fail(f"{manifest}: items is not a list")
    number = 0
    for raw in items:
        if not isinstance(raw, dict):
            fail(f"{manifest}: item #{number + 1} not a map")
        if "group" in raw:
            name = raw["group"]
            if name not in groups:
                fail(f"{manifest}: item #{number + 1} unknown group '{name}'")
            members = groups[name] or []
            if not isinstance(members, list):
                fail(f"{manifest}: group '{name}' is not a list")
            if "platforms" in raw:
                validate_platforms(manifest, number + 1, raw["platforms"])
            defaults = {key: value for key, value in raw.items() if key not in ENGINE_KEYS}
            for member in members:
                number += 1
                if not isinstance(member, dict):
                    fail(f"{manifest}: item #{number} not a map")
                if "group" in member:
                    fail(f"{manifest}: item #{number} nested group '{member['group']}'")
                if not isinstance(member.get("kind"), str):
                    fail(f"{manifest}: item #{number} missing or non-scalar kind")
                if "platforms" in member:
                    validate_platforms(manifest, number, member["platforms"])
                item = dict(member)
                for key, value in defaults.items():
                    item.setdefault(key, value)
                yield item
        else:
            number += 1
            if not isinstance(raw.get("kind"), str):
                fail(f"{manifest}: item #{number} missing or non-scalar kind")
            if "platforms" in raw:
                validate_platforms(manifest, number, raw["platforms"])
            yield raw


def type_name(value):
    if isinstance(value, bool):
        return "boolean"
    if isinstance(value, int):
        return "integer"
    if isinstance(value, float):
        return "number"
    if isinstance(value, str):
        return "string"
    if isinstance(value, list):
        return "array"
    if isinstance(value, dict):
        return "object"
    if value is None:
        return "null"
    fail(f"unsupported value type {type(value).__name__}")


def type_expr(types):
    ordered = [name for name in TYPE_ORDER if name in types]
    return ordered[0] if len(ordered) == 1 else ordered


def type_schema(types):
    schema = {"type": type_expr(types)}
    if "object" in types:
        schema["additionalProperties"] = True
    return schema


def field_schema(record):
    schema = type_schema(record["types"])
    if "array" in record["types"]:
        schema["items"] = type_schema(record["items"]) if record["items"] else {}
    return schema


def collect(manifests):
    kinds = {}
    for manifest, data in manifests.items():
        for item in walk(manifest, data):
            kind = item["kind"]
            if not kind or kind in {".", ".."} or any(ch in '<>:"/\\|?*' for ch in kind):
                fail(f"{manifest}: unsafe kind '{kind}' for a schema filename")
            fields = kinds.setdefault(kind, {})
            for key, value in item.items():
                if key in COMMON_FIELDS:
                    continue
                record = fields.setdefault(key, {"types": set(), "items": set()})
                record["types"].add(type_name(value))
                if isinstance(value, list):
                    for element in value:
                        record["items"].add(type_name(element))
    if not kinds:
        fail("no kind found in manifests")
    return kinds


def common_properties(kind):
    return {
        "kind": {"const": kind},
        "name": {"type": "string"},
        "labels": {"type": "array", "items": {"type": "string", "pattern": "^[^=]+="}},
        "annotations": {"type": "array", "items": {"type": "string"}},
        "platforms": {"type": ["string", "array"], "items": {"type": "string"}},
    }


def schema_for(kind, fields):
    properties = common_properties(kind)
    for name, record in fields.items():
        properties[name] = field_schema(record)
    return {
        "$schema": SCHEMA,
        "title": kind,
        "type": "object",
        "required": ["kind"],
        "properties": properties,
        "additionalProperties": True,
    }


def dump(schema):
    return json.dumps(schema, indent=2, sort_keys=True, ensure_ascii=False) + "\n"


def stale_paths(out, expected):
    if not out.exists():
        return []
    return [path for path in sorted(out.glob("*.json")) if path.stem not in expected]


def payloads(schemas):
    return {kind: dump(schema).encode("utf-8") for kind, schema in schemas.items()}


def generate(schemas, out):
    out.mkdir(parents=True, exist_ok=True)
    expected = payloads(schemas)
    written = unchanged = 0
    for kind, payload in expected.items():
        path = out / f"{kind}.json"
        if path.exists() and path.read_bytes() == payload:
            unchanged += 1
        else:
            path.write_bytes(payload)
            written += 1
    removed = 0
    for path in stale_paths(out, expected):
        path.unlink()
        removed += 1
    print(f"kinds:generate: {written} written, {unchanged} unchanged, {removed} removed")
    return 0


def check(schemas, out):
    expected = payloads(schemas)
    problems = []
    for kind, payload in expected.items():
        path = out / f"{kind}.json"
        if not path.exists():
            problems.append(f"missing {path}")
        elif path.read_bytes() != payload:
            problems.append(f"out of date {path}")
    for path in stale_paths(out, expected):
        problems.append(f"stale {path}")
    for problem in problems:
        print(f"kinds:check: {problem}", file=sys.stderr)
    if problems:
        print(f"kinds:check: {len(problems)} problem(s); run task kinds:generate", file=sys.stderr)
        return 1
    print(f"kinds:check: {len(schemas)} kind(s) in sync")
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=["generate", "check"])
    parser.add_argument("--manifests", default="manifests")
    parser.add_argument("--out", default="kinds")
    args = parser.parse_args()
    manifests = Path(args.manifests)
    if not manifests.is_absolute():
        manifests = ROOT / manifests
    out = Path(args.out)
    if not out.is_absolute():
        out = ROOT / out
    if not manifests.is_dir():
        fail(f"manifests directory not found: {manifests}")
    rendered = render_all(manifests)
    schemas = {
        kind: schema_for(kind, fields) for kind, fields in collect(rendered).items()
    }
    return generate(schemas, out) if args.command == "generate" else check(schemas, out)


if __name__ == "__main__":
    sys.exit(main())
