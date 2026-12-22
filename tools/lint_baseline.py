"""The ratcheting baseline both lint checks share (tools/gdlint_check.py, tools/ruff_check.py).

A baseline holds, per file and rule, how many findings the tree had when it was taken. A count above it, or a file or
rule it does not name, is new; fewer is fine. Counts, not line numbers: an edit that shifts lines makes nothing new.
`prune` lowers the counts to today's and never raises one; a fresh take needs the user's word (AGENTS.md, Verify).
"""
from __future__ import annotations

import json
from pathlib import Path

Counts = dict[str, dict[str, int]]


def load(path: Path) -> Counts:
    if not path.is_file():
        return {}
    return json.loads(path.read_text(encoding="utf-8")).get("scripts", {})


def taken(path: Path) -> str:
    if not path.is_file():
        return ""
    return json.loads(path.read_text(encoding="utf-8")).get("taken", "")


def write(path: Path, about: str, note: str, scripts: Counts) -> None:
    body = {
        "about": about,
        "taken": note,
        "scripts": {name: dict(sorted(rules.items())) for name, rules in sorted(scripts.items()) if rules},
    }
    path.write_text(json.dumps(body, indent=1, sort_keys=False) + "\n", encoding="utf-8")


def prune(old: Counts, now: Counts) -> Counts:
    lowered = {name: {rule: min(count, now.get(name, {}).get(rule, 0)) for rule, count in rules.items()}
               for name, rules in old.items()}
    return {name: kept for name, rules in lowered.items() if (kept := {r: c for r, c in rules.items() if c})}


def total(counts: Counts) -> int:
    return sum(sum(rules.values()) for rules in counts.values())


def compare(now: Counts, base: Counts, warn_only: frozenset[str]) -> tuple[list[tuple[str, str, int, int]],
                                                                         list[tuple[str, str, int, int]], int]:
    new: list[tuple[str, str, int, int]] = []
    warned: list[tuple[str, str, int, int]] = []
    for name, rules in sorted(now.items()):
        for rule, count in sorted(rules.items()):
            allowed = base.get(name, {}).get(rule, 0)
            if count > allowed:
                (warned if rule in warn_only else new).append((name, rule, count, allowed))
    known = sum(min(c, base.get(n, {}).get(r, 0)) for n, rules in now.items() for r, c in rules.items())
    return new, warned, known
