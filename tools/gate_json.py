#!/usr/bin/env python3
"""JSON between the gate scripts (AGT.7, FEAT.135): fields, not sentences to grep.

  tools/gate_json.py summary DIR --total N --cached N --wall S --waited S --incomplete 0|1 --line TEXT
      DIR/results.txt (name code seconds [flag ...]) -> DIR/summary.json: passed, failed [names], skipped [names], noslot [names], total,
      cached, wall, waited, incomplete, line (the sentence run_all.sh prints), logs. tests/run_all.sh calls it.
  tools/gate_json.py gate DIR --status N --wall S [--kind K] [--tests-line TEXT] [--changed N] [--dirty]
      -> DIR/gate.json beside gate.line: status (0 passed, 1 failed, 5 not ready, 75 no slot), verdict, line, logs, wall, kind, changed,
      tests {passed, total, cached}, head and the tree fingerprint (gate_results.tree_key: what a map-tier run reads).
      tools/quick_gate.sh calls it; tools/remote_gate.sh reads it.
  tools/gate_json.py get FILE KEY [KEY ...]     dotted keys (tests.passed), one value a line; lists joined by spaces; nothing
      and exit 1 for a missing key or file.
"""
import argparse
import contextlib
import json
import re
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True   # the gate runs in the tree it tests: no __pycache__ beside the tools
HERE = Path(__file__).resolve().parent


def num(text):
    value = float(text)
    return int(value) if value == int(value) else value


def read_results(path: Path) -> list[list[str]]:
    try:
        return [line.split() for line in path.read_text().splitlines() if line.split()]
    except OSError:
        return []


def summary(args) -> dict:
    rows = read_results(Path(args.dir) / "results.txt")
    flag = lambda row: row[3] if len(row) > 3 else ""
    return {
        "passed": sum(1 for r in rows if len(r) > 1 and r[1] == "0" and flag(r) != "SKIPPED"),
        "skipped": [r[0] for r in rows if flag(r) == "SKIPPED"],
        "failed": [r[0] for r in rows if len(r) > 1 and r[1] != "0" and flag(r) != "NOSLOT"],
        "noslot": [r[0] for r in rows if flag(r) == "NOSLOT"],
        "total": args.total, "cached": args.cached, "wall": args.wall, "waited": args.waited,
        "incomplete": bool(args.incomplete), "line": args.line, "logs": str(Path(args.dir)),
    }


def git(*words: str) -> str:
    try:
        return subprocess.run(["git", *words], capture_output=True, text=True, check=True, cwd=HERE).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return ""


def gate(args) -> dict:
    out = Path(args.dir)
    sys.path.insert(0, str(HERE))
    head = git("rev-parse", "HEAD")
    import gate_results
    try:
        tree = gate_results.tree_key(head) if head else ""
    except Exception:  # a gate must not fail for its fingerprint
        tree = ""
    tests = {"passed": 0, "total": 0, "cached": 0}
    found = re.match(r"(\d+) of (\d+) passed.*?\((\d+) of them CACHED", args.tests_line or "")
    if found:
        tests = dict(zip(("passed", "total", "cached"), map(int, found.groups())))
    rec = None
    with contextlib.suppress(OSError, ValueError):
        rec = json.loads((out / "record.json").read_text())
    if isinstance(rec, dict):
        sandbox_skipped = list(rec.get("sandbox_skipped") or [])
        needs_machine = str(rec.get("needs_machine") or "")
        verdict = gate_results.gate_verdict({**rec, "status": args.status})
    else:
        sandbox_skipped = []
        needs_machine = ""
        verdict = gate_results.gate_verdict({"status": args.status})
    line = ""
    try:
        line = (out / "gate.line").read_text().strip()
    except OSError:
        pass
    return {"status": args.status, "verdict": verdict, "line": line, "logs": str(out), "wall": args.wall, "kind": args.kind,
            "changed": args.changed, "tests": tests, "head": head, "dirty": bool(args.dirty), "fingerprint": tree,
            "sandbox_skipped": sandbox_skipped, "needs_machine": needs_machine}


def get(args) -> int:
    try:
        data = json.loads(Path(args.file).read_text())
    except (OSError, ValueError):
        return 1
    code = 0
    for key in args.keys:
        value = data
        for part in key.split("."):
            value = value.get(part) if isinstance(value, dict) else None
        if value is None:
            code = 1
            continue
        print(" ".join(map(str, value)) if isinstance(value, list) else value)
    return code


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="command", required=True)
    s = sub.add_parser("summary")
    s.add_argument("dir")
    s.add_argument("--total", type=int, default=0)
    s.add_argument("--cached", type=int, default=0)
    s.add_argument("--wall", type=num, default=0)
    s.add_argument("--waited", type=num, default=0)
    s.add_argument("--incomplete", type=int, default=0)
    s.add_argument("--line", default="")
    g = sub.add_parser("gate")
    g.add_argument("dir")
    g.add_argument("--status", type=int, required=True)
    g.add_argument("--wall", type=num, default=0)
    g.add_argument("--kind", default="manual")
    g.add_argument("--tests-line", default="")
    g.add_argument("--changed", type=int, default=0)
    g.add_argument("--dirty", action="store_true")
    q = sub.add_parser("get")
    q.add_argument("file")
    q.add_argument("keys", nargs="+")
    args = parser.parse_args()
    if args.command == "get":
        return get(args)
    data = summary(args) if args.command == "summary" else gate(args)
    name = "summary.json" if args.command == "summary" else "gate.json"
    (Path(args.dir) / name).write_text(json.dumps(data, indent=1) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
