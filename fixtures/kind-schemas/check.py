"""Kind schema generation checks. Run from the repository root; never installs."""
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TASK = shutil.which("task")
assert TASK, "task is required"
CASES = ROOT / "fixtures" / "kind-schemas" / "manifests"
BROKEN = ROOT / "fixtures" / "kind-schemas" / "broken"
BROKEN_PLATFORM = ROOT / "fixtures" / "kind-schemas" / "broken-platform"
SCHEMA = "https://json-schema.org/draft/2020-12/schema"
COMMON_FIELDS = ("name", "labels", "annotations", "platforms")

failures = []


def check(condition, message, output=""):
    if condition:
        return
    failures.append(message)
    print("FAIL:", message)
    if output:
        print(output)


def run(*args):
    return subprocess.run(
        [TASK, *args],
        cwd=ROOT,
        capture_output=True,
        text=True,
        encoding="utf-8",
    )


def generate(manifests, out):
    return run(
        "kinds:generate",
        f"MANIFESTS={Path(manifests).as_posix()}",
        f"KINDS_DIR={Path(out).as_posix()}",
    )


def validate(manifests, out):
    return run(
        "kinds:check",
        f"MANIFESTS={Path(manifests).as_posix()}",
        f"KINDS_DIR={Path(out).as_posix()}",
    )


def load(path):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def props(schema):
    return schema.get("properties", {})


def main():
    tmp = Path(tempfile.mkdtemp(prefix="kind-schemas-"))
    try:
        out = tmp / "kinds"
        result = generate(CASES, out)
        check(result.returncode == 0, "generate exits 0", result.stdout + result.stderr)
        files = {path.stem for path in out.glob("*.json")}
        check(files == {"alpha", "beta", "gamma", "delta"}, f"generated kinds {sorted(files)}")

        alpha_path = out / "alpha.json"
        check(alpha_path.exists(), "alpha.json exists")
        if alpha_path.exists():
            alpha = load(alpha_path)
            check(alpha.get("$schema") == SCHEMA, "alpha $schema")
            check(alpha.get("title") == "alpha", "alpha title")
            check(alpha.get("required") == ["kind"], "alpha required is only kind")
            check(alpha.get("additionalProperties") is True, "alpha is open")
            check(props(alpha).get("kind") == {"const": "alpha"}, "alpha kind const")
            for field in COMMON_FIELDS:
                check(field in props(alpha), f"alpha common field {field}")
            check(props(alpha).get("tier") == {"type": "string"}, "alpha group default tier")
            check(props(alpha).get("count") == {"type": "integer"}, "alpha count integer")
            check(props(alpha).get("mode") == {"type": "string"}, "alpha mode string")

        beta = load(out / "beta.json") if (out / "beta.json").exists() else {}
        tokens = props(beta).get("tokens", {})
        check(tokens.get("type") == "array", "beta tokens array")
        check(tokens.get("items") == {"type": "string"}, "beta tokens items string")
        check(props(beta).get("enabled") == {"type": "boolean"}, "beta enabled boolean")

        gamma = load(out / "gamma.json") if (out / "gamma.json").exists() else {}
        n_type = props(gamma).get("n", {}).get("type")
        check(set(n_type or []) == {"integer", "number"}, f"gamma n integer+number, got {n_type}")
        check(
            props(gamma).get("platforms") == {"type": ["string", "array"], "items": {"type": "string"}},
            "gamma platforms common shape",
        )

        delta = load(out / "delta.json") if (out / "delta.json").exists() else {}
        check("labels" in props(delta) and "annotations" in props(delta), "delta common metadata")
        check(
            props(delta).get("labels") == {"type": "array", "items": {"type": "string", "pattern": "^[^=]+="}},
            "delta labels shape",
        )
        check(
            props(delta).get("annotations") == {"type": "array", "items": {"type": "string"}},
            "delta annotations shape",
        )

        clean = validate(CASES, out)
        check(clean.returncode == 0, "check exits 0 when in sync", clean.stdout + clean.stderr)

        alpha["title"] = "drifted"
        alpha_path.write_text(json.dumps(alpha, indent=2) + "\n", encoding="utf-8")
        drift = validate(CASES, out)
        check(drift.returncode != 0, "check fails on drift")
        check("alpha" in (drift.stdout + drift.stderr), "drift names alpha")

        (out / "beta.json").unlink()
        missing = validate(CASES, out)
        check(missing.returncode != 0, "check fails on a missing schema")
        check("missing" in (missing.stdout + missing.stderr), "missing check names the file")

        generate(CASES, out)
        stale = out / "stale.json"
        stale.write_text("{}\n", encoding="utf-8")
        readme = out / "README.md"
        readme.write_text("keep\n", encoding="utf-8")
        rerun = generate(CASES, out)
        check(rerun.returncode == 0, "regenerate after drift exits 0", rerun.stdout + rerun.stderr)
        check(not stale.exists(), "generate removes stale schema files")
        check(readme.exists(), "generate keeps non-json files")

        broken = generate(BROKEN, tmp / "broken-kinds")
        check(broken.returncode != 0, "generate fails on a broken manifest")
        check(
            "missing-kind" in (broken.stdout + broken.stderr),
            "broken manifest error names the file",
            broken.stdout + broken.stderr,
        )

        bad_platform = generate(BROKEN_PLATFORM, tmp / "bad-platform-kinds")
        check(bad_platform.returncode != 0, "generate fails on an invalid platform")
        check(
            "invalid platform" in (bad_platform.stdout + bad_platform.stderr),
            "invalid platform error names the value",
            bad_platform.stdout + bad_platform.stderr,
        )

        mixed = tmp / "mixed-kind"
        mixed.mkdir()
        (mixed / "a.yaml").write_text("items:\n  - { kind: My_Kind, name: mixed }\n", encoding="utf-8")
        mixed_result = generate(mixed, tmp / "mixed-kinds")
        check(mixed_result.returncode == 0, "mixed-case kind is allowed", mixed_result.stdout + mixed_result.stderr)
        check((tmp / "mixed-kinds" / "My_Kind.json").exists(), "mixed-case kind schema file")

        unsafe = tmp / "unsafe-kind"
        unsafe.mkdir()
        (unsafe / "a.yaml").write_text("items:\n  - { kind: 'a/b', name: unsafe }\n", encoding="utf-8")
        unsafe_result = generate(unsafe, tmp / "unsafe-kinds")
        check(unsafe_result.returncode != 0, "unsafe kind fails")
        check("unsafe kind" in (unsafe_result.stdout + unsafe_result.stderr), "unsafe kind error")

        real = run("kinds:check")
        check(real.returncode == 0, "real tree kinds:check exits 0", real.stdout + real.stderr)
        for path in sorted((ROOT / "kinds").glob("*.json")):
            schema = load(path)
            check(schema.get("$schema") == SCHEMA, f"{path.name} $schema")
            check(schema.get("title") == path.stem, f"{path.name} title")
            check(schema.get("required") == ["kind"], f"{path.name} required")
            check(schema.get("additionalProperties") is True, f"{path.name} open")
            check(props(schema).get("kind") == {"const": path.stem}, f"{path.name} kind const")
            for field in COMMON_FIELDS:
                check(field in props(schema), f"{path.name} common {field}")

        before = {path.name: path.read_bytes() for path in (ROOT / "kinds").glob("*") if path.is_file()}
        real_generate = run("kinds:generate")
        check(real_generate.returncode == 0, "real tree kinds:generate exits 0", real_generate.stdout + real_generate.stderr)
        after = {path.name: path.read_bytes() for path in (ROOT / "kinds").glob("*") if path.is_file()}
        changed = sorted(name for name in set(before) | set(after) if before.get(name) != after.get(name))
        check(not changed, f"real tree kinds/ unchanged after generate: {changed}")
        manifest_kinds = set()
        for path in sorted((ROOT / "manifests").glob("*.yaml")):
            for line in path.read_text(encoding="utf-8").splitlines():
                if line.lstrip().startswith("#"):
                    continue
                manifest_kinds.update(re.findall(r"\bkind:\s*([a-z0-9][a-z0-9-]*)", line))
        file_kinds = {path.stem for path in (ROOT / "kinds").glob("*.json")}
        check(manifest_kinds == file_kinds, f"manifest kinds match schema files: {sorted(manifest_kinds ^ file_kinds)}")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    if failures:
        print(f"FAILED: {len(failures)}")
        return 1
    print("OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
