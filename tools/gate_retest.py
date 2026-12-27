#!/usr/bin/env python3
"""What is left of a landing's last whole gate: the tests that failed there and have not passed since. A landing reruns those alone."""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gate_results  # noqa: E402

WORLD = ("data/world", "data/store.json")
RERUN_EACH_TIME = {"gdlint", "ruff", "uid", "untracked-uid", "syntax", "home-path"}
POSTPONED = re.compile(r"([\w@.]+):([A-Z]+\.\d+)")
NEVER_POSTPONED = "scripts_compile_smoke"


def plain(name: str) -> str:
    return name.removeprefix("tests.").removesuffix(".py")


def counts(record: dict) -> bool:
    whole = record.get("full_gate") is True or record.get("phase") == "after"
    return bool(whole or record.get("named")) and not record.get("dirty") and record.get("kind") != "worker"


def finished(record: dict) -> bool:
    if record.get("named") or record.get("status") not in (0, 1):
        return False
    checks = {name for name in record.get("bad_checks") or [] if not name.startswith(("json:", "stopped-red:"))} - RERUN_EACH_TIME
    if "python" in checks and record.get("python_reds"):
        checks.remove("python")
    return not checks and not (record.get("checks_failed") and not record.get("bad_checks"))


def history(head: str) -> set[str]:
    return set(gate_results.git("rev-list", head, "^origin/main").split())


def same_world(sha: str, head: str) -> bool:
    return subprocess.run(["git", "diff", "--quiet", sha, head, "--", *WORLD], cwd=gate_results.ROOT, capture_output=True).returncode == 0


def stored(shas: set[str]) -> list[dict]:
    folder = gate_results.records()
    out: list[tuple[int, int, dict]] = []
    for path in (path for path in [*folder.glob("*.json"), *folder.glob("kept/*.json")] if path.stem[:40] in shas):
        try:
            record = json.loads(path.read_text())
            out.append((int(record.get("recorded") or 0), path.stat().st_mtime_ns, record))
        except (OSError, ValueError):
            continue
    return [row[2] for row in sorted(out, key=lambda row: row[:2])]


def failed(record: dict) -> set[str]:
    names = {plain(name) for key in ("reds", "not_run", "python_reds") for name in record.get(key) or []}
    return names - set(record.get("shared_reds") or [])


def left(head: str, branch: str = "") -> tuple[dict | None, set[str]]:
    branch = branch or gate_results.git("rev-parse", "--abbrev-ref", "HEAD")
    held = [record for record in stored(history(head)) if counts(record) and record.get("branch") == branch]
    held = [record for record in held if same_world(record["head"], head)]
    last = next((i for i in range(len(held) - 1, -1, -1) if finished(held[i])), None)
    if last is None:
        return None, set()
    whole = held[last]
    reds = failed(whole)
    for record in held[last + 1:]:
        reds -= {plain(name) for name in record.get("passed") or []}
        reds |= failed(record)
    return whole, reds


def postponed(text: str) -> dict[str, str]:
    out = {}
    for part in filter(None, text.split(",")):
        found = POSTPONED.fullmatch(part)
        if found is None:
            sys.exit(f"gate_retest: --postpone takes TEST:TICKET, not {part}")
        if plain(found[1]) == NEVER_POSTPONED:
            sys.exit(f"gate_retest: {NEVER_POSTPONED} is never postponed")
        out[plain(found[1])] = found[2]
    return out


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--head", default="HEAD")
    parser.add_argument("--branch", default="", help="whose gates count; the current branch when not given")
    parser.add_argument("--postpone", default="")
    parser.add_argument("--names", action="store_true", help="print the names alone, one per line")
    args = parser.parse_args()
    later = postponed(args.postpone)
    whole, reds = left(gate_results.resolve(args.head, "HEAD"), args.branch)
    if whole is None:
        print("gate_retest: no finished whole gate of this world in the history: every test runs", file=sys.stderr)
        return 3
    unknown = sorted(set(later) - reds)
    if unknown:
        sys.exit(f"gate_retest: not among the failed tests, so not postponed: {', '.join(unknown)}")
    again = sorted(reds - set(later))
    if args.names:
        print("\n".join(again))
        return 0
    print(f"the whole gate ran at {whole['head'][:10]}: {len(again)} failed test(s) left to pass: {' '.join(again) or 'none'}")
    for name, ticket in sorted(later.items()):
        print(f"POSTPONED: {name} is red and lands so, ticket {ticket}")
    return 1 if again else 0


if __name__ == "__main__":
    sys.exit(main())
