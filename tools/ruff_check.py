#!/usr/bin/env python3
"""ruff against a baseline: the gate fails only on findings the tree did not have when the baseline was taken.

    tools/ruff_check.py check [--files-from=LIST] [FILE.py ...]   lint these scripts (default: all tracked), compare
    tools/ruff_check.py baseline                                  lint all tracked scripts, write the baseline
    tools/ruff_check.py prune                                     lower the baseline to today's counts (never raises one)
    tools/ruff_check.py format [--files-from=LIST] [FILE.py ...]  ruff format --check: report only, never fails

The rules are in ruff.toml (repository root). The baseline, tools/ruff_baseline.json, holds per script and rule the
number of findings of 2026-12-21, and "syntax-error" for a script ruff cannot parse. The comparison is
tools/lint_baseline.py's, shared with gdlint: a count above the baseline, or a script or rule it does not name, fails;
long lines (E501) only warn. `baseline` exists for the first take and a ruff upgrade; like any ratchet it rises only by
the user's word (AGENTS.md, Verify).

ruff is found as $RUFF, else <storage>/tools/dev-venv/bin/ruff (tools/requirements-dev.txt), else on PATH. Not
installed: `check` says so and exits 0 (the gate warns). Exit codes of check: 0 nothing new, 1 new findings (listed).
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import lint_baseline  # noqa: E402
from gdlint_check import tool  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
BASELINE = ROOT / "tools" / "ruff_baseline.json"
WARN_ONLY = frozenset({"E501"})
SYNTAX_ERROR = "syntax-error"
ABOUT = "ruff findings allowed per script and rule (tools/ruff_check.py); counts only fall: prune"
TAKEN = "2026-12-21, ruff 0.17.8"


def tracked_scripts() -> list[str]:
    out = subprocess.run(["git", "ls-files", "*.py"], cwd=ROOT, capture_output=True, text=True, check=True).stdout
    return [line for line in out.splitlines() if line]


def wanted(args: argparse.Namespace) -> list[str]:
    files = list(args.files)
    if args.files_from:
        files += Path(args.files_from).read_text(encoding="utf-8").split()
    if not files and not args.files_from:
        return tracked_scripts()
    return sorted({f for f in files if f.endswith(".py") and (ROOT / f).is_file()})


def findings(ruff: str, files: list[str]) -> list[dict]:
    done = subprocess.run([ruff, "check", "--force-exclude", "--no-fix", "--exit-zero", "--output-format=json", *files],
                          cwd=ROOT, capture_output=True, text=True)
    if done.returncode != 0:
        raise SystemExit(f"ruff: FAILED to run (exit {done.returncode}): {done.stderr.strip()[:400]}")
    return json.loads(done.stdout or "[]")


def relative(filename: str) -> str:
    path = Path(filename)
    return path.resolve().relative_to(ROOT.resolve()).as_posix() if path.is_absolute() else path.as_posix()


def lint(ruff: str, files: list[str]) -> lint_baseline.Counts:
    counts: lint_baseline.Counts = {}
    for hit in findings(ruff, files):
        rules = counts.setdefault(relative(hit["filename"]), {})
        rule = hit.get("code") or SYNTAX_ERROR
        rules[rule] = rules.get(rule, 0) + 1
    return counts


def details(ruff: str, path: str, rule: str) -> list[str]:
    lines = []
    for hit in findings(ruff, [path]):
        if (hit.get("code") or SYNTAX_ERROR) == rule:
            lines.append(f"{path}:{hit['location']['row']}: {hit['message']}")
    return lines[:6]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=["check", "baseline", "prune", "format"])
    parser.add_argument("--files-from")
    parser.add_argument("files", nargs="*")
    args = parser.parse_args()

    ruff = tool("ruff")
    if not ruff:
        print("ruff: WARN: not installed (tools/requirements-dev.txt, docs/manual/profiling.md \"ruff\"): skipped")
        return 0

    if args.command == "format":
        files = wanted(args)
        if not files:
            print("ruff format: no Python script changed")
            return 0
        done = subprocess.run([ruff, "format", "--force-exclude", "--check", *files], cwd=ROOT, capture_output=True, text=True)
        would = [line for line in (done.stdout + done.stderr).splitlines() if line.startswith("Would reformat")]
        print(f"ruff format: {len(would)} of {len(files)} changed scripts differ from ruff's layout (report only, nothing changed)")
        return 0

    if args.command in ("baseline", "prune"):
        if args.files or args.files_from:
            parser.error(f"{args.command} lints the whole tree; no files")
        now = lint(ruff, tracked_scripts())
        if args.command == "baseline":
            lint_baseline.write(BASELINE, ABOUT, TAKEN, now)
            print(f"ruff: baseline written: {lint_baseline.total(now)} findings in {len(now)} scripts ({BASELINE.relative_to(ROOT)})")
            return 0
        old = lint_baseline.load(BASELINE)
        pruned = lint_baseline.prune(old, now)
        lint_baseline.write(BASELINE, ABOUT, lint_baseline.taken(BASELINE), pruned)
        print(f"ruff: baseline pruned {lint_baseline.total(old)} -> {lint_baseline.total(pruned)}")
        return 0

    files = wanted(args)
    if not files:
        print("ruff: no Python script changed")
        return 0
    new, warned, known = lint_baseline.compare(lint(ruff, files), lint_baseline.load(BASELINE), WARN_ONLY)
    for path, rule, count, allowed in warned:
        print(f"ruff: WARN: {path}: {rule} {count} (baseline {allowed}; long lines never fail)")
    if not new:
        print(f"ruff: {len(files)} scripts, nothing new ({known} findings in the baseline)")
        return 0
    print(f"ruff: FAILED: {len(new)} new kinds of finding in {len({n[0] for n in new})} scripts (rules: ruff.toml):")
    for path, rule, count, allowed in new[:20]:
        print(f"ruff:   {path}: {rule} {count} (baseline {allowed})")
        for line in details(ruff, path, rule):
            print(f"ruff:     {line}")
    if len(new) > 20:
        print(f"ruff:   ... and {len(new) - 20} more")
    return 1


if __name__ == "__main__":
    sys.exit(main())
