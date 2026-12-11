#!/usr/bin/env python3
"""gdlint against a baseline: the gate fails only on findings the tree did not have when the baseline was taken.

    tools/gdlint_check.py check [--files-from=LIST] [FILE.gd ...]   lint these scripts (default: all tracked), compare
    tools/gdlint_check.py baseline                                  lint all tracked scripts, write the baseline (see below)
    tools/gdlint_check.py prune                                     lower the baseline to today's counts (never raises one)
    tools/gdlint_check.py format [--files-from=LIST] [FILE.gd ...]  gdformat --check: report only, never fails

The rules are in gdlintrc (repository root). The baseline, tools/gdlint_baseline.json, holds per script and rule the
number of findings of 2026-11-27, and "parse-error" for scripts gdtoolkit's parser does not read (it lags Godot's
grammar: `get`/`set` as names, some `is` forms). A count above the baseline, or a finding in a script or rule the
baseline does not name, is new and fails; fewer is fine (`prune` writes the lower count, so it cannot come back). Counts,
not line numbers: an edit that shifts lines does not make old findings new. `baseline` exists for the first take and a
gdtoolkit upgrade; like any ratchet it rises only by the user's word (AGENTS.md, Verify).

gdlint is found as $GDLINT, else <storage>/tools/dev-venv/bin/gdlint (tools/requirements-dev.txt: docs/manual/tests-and-gates.md,
"gdlint"), else on PATH. Not installed: `check` says so and exits 0 (the gate warns); exit 2 for usage.
Exit codes of check: 0 nothing new, 1 new findings (listed), 0 with a WARN line when gdlint is missing.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BASELINE = ROOT / "tools" / "gdlint_baseline.json"
# Size findings (a long file, a long line) only warn, never fail (the user, 2026-12-03: "I already sad once to remove such
# limits. Make it a warning"): a size is not a bug.
WARN_ONLY = frozenset({"max-file-lines", "max-line-length"})
FINDING = re.compile(r"^(?P<path>\S+\.gd):(?P<line>\d+): Error: (?P<message>.*) \((?P<rule>[a-z-]+)\)$")
PARSE_FAILED = re.compile(r"^(?P<path>\S+\.gd):$")
PARSE_ERROR = "parse-error"
BATCH = 40


def tool(name: str) -> str | None:
    override = os.environ.get(name.upper())
    if override:
        return override
    try:
        sys.path.insert(0, str(ROOT))
        from bake.shared.paths import storage  # the machine's storage folder, beside the checkouts

        candidate = Path(storage()) / "tools" / "dev-venv" / "bin" / name
        if candidate.is_file():
            return str(candidate)
    except Exception:  # a checkout without the storage layout: PATH below
        pass
    return shutil.which(name)


def tracked_scripts() -> list[str]:
    out = subprocess.run(["git", "ls-files", "*.gd"], cwd=ROOT, capture_output=True, text=True, check=True).stdout
    return [line for line in out.splitlines() if line and not line.startswith("native/")]


def wanted(args: argparse.Namespace) -> list[str]:
    files = list(args.files)
    if args.files_from:
        files += Path(args.files_from).read_text(encoding="utf-8").split()
    if not files and not args.files_from:
        return tracked_scripts()
    return sorted({f for f in files if f.endswith(".gd") and (ROOT / f).is_file() and not f.startswith("native/")})


def lint(gdlint: str, files: list[str]) -> dict[str, dict[str, int]]:
    """{script: {rule: count}}; a script the parser refused counts once under parse-error."""
    def one(batch: list[str]) -> str:
        done = subprocess.run([gdlint, *batch], cwd=ROOT, capture_output=True, text=True)
        return done.stdout + "\n" + done.stderr

    batches = [files[i:i + BATCH] for i in range(0, len(files), BATCH)]
    jobs = max(1, min(4, int(os.environ.get("PYTHON_JOBS", "4") or 4)))
    counts: dict[str, dict[str, int]] = {}
    with ThreadPoolExecutor(max_workers=jobs) as pool:
        for text in pool.map(one, batches):
            for line in text.splitlines():
                hit = FINDING.match(line)
                if hit:
                    rules = counts.setdefault(hit["path"], {})
                    rules[hit["rule"]] = rules.get(hit["rule"], 0) + 1
                    continue
                failed = PARSE_FAILED.match(line)
                if failed:
                    counts.setdefault(failed["path"], {})[PARSE_ERROR] = 1
    return counts


def load_baseline() -> dict[str, dict[str, int]]:
    if not BASELINE.is_file():
        return {}
    return json.loads(BASELINE.read_text(encoding="utf-8")).get("scripts", {})


def write_baseline(scripts: dict[str, dict[str, int]], note: str) -> None:
    body = {
        "about": "gdlint findings allowed per script and rule (tools/gdlint_check.py); counts only fall: prune",
        "taken": note,
        "scripts": {path: dict(sorted(rules.items())) for path, rules in sorted(scripts.items()) if rules},
    }
    BASELINE.write_text(json.dumps(body, indent=1, sort_keys=False) + "\n", encoding="utf-8")


def prune(old: dict[str, dict[str, int]], now: dict[str, dict[str, int]]) -> dict[str, dict[str, int]]:
    """The baseline lowered to today's counts: never a higher count, never a new script or rule."""
    lowered = {path: {rule: min(count, now.get(path, {}).get(rule, 0)) for rule, count in rules.items()}
               for path, rules in old.items()}
    return {path: kept for path, rules in lowered.items() if (kept := {r: c for r, c in rules.items() if c})}


def details(gdlint: str, path: str, rule: str) -> list[str]:
    done = subprocess.run([gdlint, path], cwd=ROOT, capture_output=True, text=True)
    lines = (done.stdout + "\n" + done.stderr).splitlines()
    if rule == PARSE_ERROR:
        return [line for line in lines if line.startswith("Unexpected")][:2]
    return [line for line in lines if line.endswith(f"({rule})")][:6]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=["check", "baseline", "prune", "format"])
    parser.add_argument("--files-from")
    parser.add_argument("files", nargs="*")
    args = parser.parse_args()

    if args.command == "format":
        gdformat = tool("gdformat")
        files = wanted(args)
        if not gdformat:
            print("gdformat: not installed (tools/requirements-dev.txt): skipped")
            return 0
        if not files:
            print("gdformat: no script changed")
            return 0
        done = subprocess.run([gdformat, "--check", *files], cwd=ROOT, capture_output=True, text=True)
        would = [line.split("would reformat ", 1)[1] for line in (done.stdout + done.stderr).splitlines() if "would reformat " in line]
        print(f"gdformat: {len(would)} of {len(files)} changed scripts differ from gdformat's layout (report only, nothing changed)")
        return 0

    gdlint = tool("gdlint")
    if not gdlint:
        print("gdlint: WARN: not installed (tools/requirements-dev.txt, docs/manual/tests-and-gates.md \"gdlint\"): skipped")
        return 0

    if args.command in ("baseline", "prune"):
        if args.files or args.files_from:
            parser.error(f"{args.command} lints the whole tree; no files")
        now = lint(gdlint, tracked_scripts())
        if args.command == "baseline":
            write_baseline(now, "2026-11-27, gdtoolkit 4.5.0")
            total = sum(sum(r.values()) for r in now.values())
            print(f"gdlint: baseline written: {total} findings in {len(now)} scripts ({BASELINE.relative_to(ROOT)})")
            return 0
        old = load_baseline()
        pruned = prune(old, now)
        before = sum(sum(r.values()) for r in old.values())
        after = sum(sum(r.values()) for r in pruned.values())
        taken = json.loads(BASELINE.read_text(encoding="utf-8")).get("taken", "") if BASELINE.is_file() else ""
        write_baseline(pruned, taken)
        print(f"gdlint: baseline pruned {before} -> {after}")
        return 0

    files = wanted(args)
    if not files:
        print("gdlint: no script changed")
        return 0
    now = lint(gdlint, files)
    base = load_baseline()
    new: list[tuple[str, str, int, int]] = []
    for path, rules in sorted(now.items()):
        for rule, count in sorted(rules.items()):
            allowed = base.get(path, {}).get(rule, 0)
            if count > allowed and rule in WARN_ONLY:
                print(f"gdlint: WARN: {path}: {rule} {count} (baseline {allowed}; size findings never fail)")
            elif count > allowed:
                new.append((path, rule, count, allowed))
    known = sum(min(c, base.get(p, {}).get(r, 0)) for p, rules in now.items() for r, c in rules.items())
    if not new:
        print(f"gdlint: {len(files)} scripts, nothing new ({known} findings in the baseline)")
        return 0
    print(f"gdlint: FAILED: {len(new)} new kinds of finding in {len({n[0] for n in new})} scripts (rules: gdlintrc):")
    for path, rule, count, allowed in new[:20]:
        print(f"gdlint:   {path}: {rule} {count} (baseline {allowed})")
        for line in details(gdlint, path, rule):
            print(f"gdlint:     {line}")
    if len(new) > 20:
        print(f"gdlint:   ... and {len(new) - 20} more")
    return 1


if __name__ == "__main__":
    sys.exit(main())
