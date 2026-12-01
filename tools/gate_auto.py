#!/usr/bin/env python3
"""Chooses a gate's tests from the diff (docs/tasks/agent-efficiency/PLAN.md, A; tools/quick_gate.sh --auto).

    tools/gate_auto.py --files-from=FILE [--write=DIR] [--map-budget=SECONDS]

FILE lists the changed files, one a line. The plan, by what changed:

- bake: an input or the code of the bake (bake/manifest.py: the overlays and data/world files it reads, the import
  graph of its steps, the Godot steps' scripts; never an output such as data/world/world.json): a trial bake into the
  scratch folder (tools/preview_bake.sh --stale --verify: world_bake.py --verify where a land bake stands), then the map tier
  (tests/run_all.sh --tier=map) against it, compared with main's stored result (tools/gate_results.py). The fast tier
  never loads the map, so it is not picked for these files.
- code: src/, tests/, shaders, scenes, other data: tools/pick_tests.py's picks (the fast tests the change reaches,
  the nearest map-tier tests within --map-budget) and no bake.
- tools: only scripts under tools/ or tests/*.py: nothing for Godot (quick_gate runs the Python modules it needs).
- docs: only text: nothing.

A script only the Godot steps reach is kind godot: with --probe, bake/release.sh --probe runs first and a trial bake is planned only when it exits 3 (an output changed); exit 1 fails the plan. A change of both kinds takes the larger plan: bake, plus the picks of the non-bake files. Prints the plan and why;
--write=DIR also writes DIR/plan.txt (the same text), DIR/tests.txt (names one a line) and DIR/bake (when a trial
bake is planned). Nothing here runs Godot or changes a tracked file.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
from bake import manifest  # noqa: E402

# (FEAT.137 P3: data/overlays/landmarks_hand.json is a bake input, bake/manifest.py INPUTS: its fall facts change the land)
TEXT_SUFFIXES = (".md", ".txt", ".png", ".jpg", ".jpeg", ".svg", ".uid", ".import", ".rst")
TOOL_SUFFIXES = (".py", ".sh")
MAP_BUDGET = 600


_TRIGGERS: set | None = None
_REACH: set | None = None


def kind_of(path: str) -> str:
    """bake: an input or the code of the bake as bake/manifest.py declares them (BAKE.2), never one of its outputs. godot: a script
    only the Godot steps reach (manifest.godot_reach(), BAKE.10 C3): it can change their outputs, which a probe judges
    (bake/release.sh --probe)."""
    global _TRIGGERS, _REACH
    if _TRIGGERS is None:
        _TRIGGERS = manifest.trigger_paths()
        _REACH = manifest.godot_reach()
    if manifest.is_bake(path, _TRIGGERS):
        return "bake"
    if manifest.is_godot(path, _REACH):
        return "godot"
    if path.endswith(TEXT_SUFFIXES) or path.startswith("docs/"):
        return "docs"
    if path.endswith(TOOL_SUFFIXES) and path.startswith(("bake/", "tools/", "tests/")):
        return "tools"
    return "code"


def pick(files: list[str], budget: int) -> list[str]:
    """tools/pick_tests.py's tests for these files that exist as tests/NAME.gd: the fast picks, then the map suggestions."""
    if not files:
        return []
    done = subprocess.run([sys.executable, str(ROOT / "tools/pick_tests.py"), "--files=" + ",".join(files),
                           f"--map-budget={budget}"], cwd=ROOT, capture_output=True, text=True)
    names: list[str] = []
    for line in done.stdout.splitlines():
        line = line.strip()
        if line.startswith("# suggested (map tier): "):
            names += [n for n in line.split(": ", 1)[1].split(",") if n]
        elif line and not line.startswith("#"):
            names.append(line)
    return [n for n in dict.fromkeys(names) if (ROOT / "tests" / f"{n}.gd").is_file()]


def run_probe() -> int:
    """bake/release.sh --probe (about a minute on the kept release): 0 unchanged, 3 an output changed, else a failure."""
    return subprocess.run([str(ROOT / "bake/release.sh"), "--probe"], cwd=ROOT).returncode


def plan(files: list[str], budget: int = MAP_BUDGET, picker=pick, prober=None) -> dict:
    """prober: a callable returning release.sh --probe's exit code, or None (not run: a godot-only change then plans the trial bake)."""
    kinds: dict[str, list[str]] = {}
    for path in files:
        kinds.setdefault(kind_of(path), []).append(path)
    why: list[str] = []
    failed = False
    bake = "bake" in kinds or "godot" in kinds
    if "godot" in kinds and "bake" not in kinds:
        first = kinds["godot"][0]
        what = f"godot: {len(kinds['godot'])} script(s) the Godot steps reach (e.g. {first})"
        if prober is None:
            why.append(f"{what}: a trial bake (the probe was not run)")
        else:
            code = prober()
            if code == 0:
                bake = False
                why.append(f"{what}: probe unchanged (release.sh --probe exit 0), no trial bake")
            elif code == 3:
                why.append(f"{what}: probe says an output changed (release.sh --probe exit 3): a trial bake")
            else:
                bake, failed = False, True
                why.append(f"{what}: FAILED, release.sh --probe exited {code}")
    tests: list[str] = []
    if bake and "bake" in kinds:
        first = kinds["bake"][0]
        why.append(f"bake: {len(kinds['bake'])} bake file(s) changed (e.g. {first}): a trial bake, then the map tier "
                   "against it, compared with main's stored result; the fast tier cannot see the map")
    if "code" in kinds:
        tests = picker(kinds["code"], budget)
        why.append(f"code: {len(kinds['code'])} file(s) (e.g. {kinds['code'][0]}): {len(tests)} test(s) picked by "
                   "tools/pick_tests.py (the fast tests reached, the nearest map tests within the budget)")
    if "tools" in kinds and not bake and "code" not in kinds:
        why.append(f"tools: {len(kinds['tools'])} script(s) only: no Godot test; the Python modules they need run anyway")
    if files and set(kinds) == {"docs"}:
        why.append(f"docs: {len(files)} text file(s) only: no test")
    if not files:
        why.append("nothing changed: no test")
    kind = "bake" if bake else "code" if "code" in kinds else "tools" if "tools" in kinds else "docs" if files else "none"
    return {"kind": kind, "bake": bake, "tests": tests, "why": why, "failed": failed}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--files-from", required=True)
    parser.add_argument("--write")
    parser.add_argument("--probe", action="store_true", help="run release.sh --probe for a godot-only change")
    parser.add_argument("--map-budget", type=int, default=MAP_BUDGET)
    args = parser.parse_args()
    files = [line.strip() for line in Path(args.files_from).read_text().splitlines() if line.strip()]
    chosen = plan(files, args.map_budget, prober=run_probe if args.probe else None)
    text = "\n".join(f"auto: {line}" for line in chosen["why"])
    text += f"\nauto: plan = {chosen['kind']}; tests: {', '.join(chosen['tests']) or 'none'}" \
            + ("; trial bake: yes" if chosen["bake"] else "")
    print(text)
    if args.write:
        out = Path(args.write)
        out.mkdir(parents=True, exist_ok=True)
        (out / "plan.txt").write_text(text + "\n")
        (out / "tests.txt").write_text("".join(f"{n}\n" for n in chosen["tests"]))
        (out / "plan.json").write_text(json.dumps({"kind": chosen["kind"], "tests": chosen["tests"], "bake": bool(chosen["bake"])}) + "\n")
        if chosen["bake"]:
            (out / "bake").write_text("1\n")
    return 1 if chosen["failed"] else 0


if __name__ == "__main__":
    sys.exit(main())
