#!/usr/bin/env python3
"""The landing kind of a handed-over branch: full bake (maybe), needs bake, runtime code only or docs only.

The one place that decides it (FEAT.666); the status board, its brief, handover_check and the coordinator read it here.

  tools/landing_kind.py [BRANCH|SHA ...] [--base=origin/main] [--json]
"""

from __future__ import annotations

import argparse
import datetime
import fnmatch
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT / "tools"))

FULL, BAKE, RUNTIME, DOCS = "full bake", "needs bake", "runtime", "docs"
ORDER = (FULL, BAKE, RUNTIME, DOCS)
LABELS = {FULL: "full bake (maybe)", BAKE: "needs bake", RUNTIME: "runtime code only", DOCS: "docs only"}
BAKING = (FULL, BAKE)
PIPELINE = ("bake/release.sh", "bake/shared/call_cache.py", "bake/needs.py", "bake/recipe.py", "bake/shared/manifest.py")
LANDING_TOOLS = ("tools/land*.sh", "tools/lib/land_turns.sh", "tools/lib/conflict_resolvers.sh", "tools/lib/path_lists.sh", "tools/godot_slot.sh")
TEXT = re.compile(r"(\.md$|^docs/)")
LINK = "120000"
CUTOFFS = (13, 22)


def git(root: Path, *args: str) -> str:
    done = subprocess.run(["git", *args], cwd=root, capture_output=True, text=True)
    return done.stdout.strip() if done.returncode == 0 else ""


def changed_rows(raw: str) -> list[tuple[str, bool]]:
    rows = []
    for line in raw.splitlines():
        if "\t" not in line:
            continue
        modes, path = line.split("\t", 1)
        words = modes.split()
        old, new = (words[0].lstrip(":"), words[1]) if len(words) > 1 else ("", "")
        rows.append((path, new == LINK or (new == "000000" and old == LINK)))
    return rows


def is_text(path: str, link: bool = False) -> bool:
    return link or bool(TEXT.search(path))


def is_landing_tool(path: str) -> bool:
    return any(fnmatch.fnmatch(path, pattern) for pattern in LANDING_TOOLS)


def rules(root: Path = ROOT) -> set[str]:
    import pick_tests
    return pick_tests.rule_code_files(root)


TRIGGERS: dict[str, tuple] = {}


def kept_lists(root: Path, head: str):
    store = Path(git(root, "rev-parse", "--path-format=absolute", "--git-common-dir") or root) / "landing-kind" / f"{head}.json"
    try:
        saved = json.loads(store.read_text())
        return store, (set(saved["triggers"]), set(saved["reach"]))
    except (OSError, ValueError, KeyError):
        return store, None


def bake_kinds(root: Path = ROOT):
    from bake import bake_inputs
    head = git(root, "rev-parse", "HEAD")
    if head and not git(root, "status", "--porcelain", "--untracked-files=no"):
        if head not in TRIGGERS:
            store, TRIGGERS[head] = kept_lists(root, head)
            if TRIGGERS[head] is None:
                TRIGGERS[head] = (bake_inputs.trigger_paths(), bake_inputs.godot_reach())
                try:
                    store.parent.mkdir(parents=True, exist_ok=True)
                    store.write_text(json.dumps({"triggers": sorted(TRIGGERS[head][0]), "reach": sorted(TRIGGERS[head][1])}))
                except OSError:
                    pass
        triggers, reach = TRIGGERS[head]
    else:
        triggers, reach = bake_inputs.trigger_paths(), bake_inputs.godot_reach()

    def kind(path: str) -> str:
        return bake_inputs.kind_of_path(path, triggers, reach)
    return kind


def decide(rows: list[tuple[str, bool]], needs_bake: str = "", branch: str = "", bake_kind=None,
           rule_files: set[str] | frozenset = frozenset()) -> dict:
    bake_kind = bake_kind or (lambda path: "not")
    paths = [path for path, _ in rows]
    code = [path for path, link in rows if not is_text(path, link)]
    alone = [path for path in paths if is_landing_tool(path)]
    pipeline = [path for path in paths if path in PIPELINE or path in rule_files]
    if any(path.startswith("bake/") for path in code) and not any(bake_kind(path) == "bake" and not path.startswith("bake/") for path in code):
        pipeline.append("bake code alone, no table or file it reads (a speed change: the output must stay the same)")
    baked = [path for path in code if bake_kind(path) in ("bake", "godot") or path.startswith("bake/")]
    if pipeline:
        kind, why = FULL, f"bake pipeline or found's rules (rides once reviewed, ADR 0524): {', '.join(pipeline[:3])}"
    elif needs_bake or baked:
        kind, why = BAKE, f"NEEDS BAKE ({needs_bake})" if needs_bake else f"bake input: {', '.join(baked[:3])}"
    elif code:
        kind, why = RUNTIME, f"code, no bake input: {', '.join(code[:3])}"
    else:
        kind, why = DOCS, "text only"
    if alone:
        why += f"; landing tool, lands alone (R3): {', '.join(alone[:3])}"
    return {"kind": kind, "label": LABELS[kind], "why": why, "alone": bool(alone), "bake": kind in BAKING}


def gate_needs(root: Path, sha: str) -> str:
    import gate_results
    try:
        record = json.loads(gate_results.record_path(sha, root).read_text())
    except (OSError, ValueError):
        return ""
    if record.get("needs_bake") or record.get("bake_reds"):
        return str(record.get("needs_bake") or "data/world")
    return ""


KNOWN: dict[tuple[str, str], dict] = {}


def of_branch(root: Path, sha: str, branch: str = "", base: str = "origin/main") -> dict:
    tip = git(root, "rev-parse", "--verify", "-q", f"{sha}^{{commit}}")
    key = (tip, git(root, "rev-parse", "--verify", "-q", base))
    if not tip:
        return {"kind": "", "label": "unknown", "why": f"{sha} is not here", "alone": False, "bake": False}
    if key not in KNOWN:
        start = git(root, "merge-base", key[1] or base, tip)
        diff = subprocess.run(["git", "diff", "--raw", "--no-renames", start, tip], cwd=root, capture_output=True, text=True) if start else None
        if diff is None or diff.returncode != 0:
            return {"kind": "", "label": "unknown", "why": f"no diff of {sha} against {base}", "alone": False, "bake": False}
        KNOWN[key] = decide(changed_rows(diff.stdout.strip()), gate_needs(root, tip), branch, bake_kinds(root), rules(root))
    return KNOWN[key]


def worst(kinds: list[str]) -> str:
    return next((kind for kind in ORDER if kind in kinds), "")


def window(now: datetime.datetime) -> dict:
    local = now.astimezone()
    for days in (0, 1):
        day = local.date() + datetime.timedelta(days=days)
        for hour in CUTOFFS:
            cut = datetime.datetime.combine(day, datetime.time(hour), local.tzinfo)
            if cut > local:
                return {"at": cut.isoformat(), "label": f"{hour:02d}:00 {'today' if days == 0 else 'tomorrow'}"}
    return {"at": "", "label": ""}


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("refs", nargs="*", default=["HEAD"])
    parser.add_argument("--base", default="origin/main")
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args(argv)
    cut = window(datetime.datetime.now(datetime.timezone.utc))
    found = {}
    for ref in args.refs:
        name = ref if ref != "HEAD" else git(ROOT, "rev-parse", "--abbrev-ref", "HEAD")
        sha = git(ROOT, "rev-parse", "--verify", "-q", ref) or git(ROOT, "rev-parse", "--verify", "-q", f"origin/{ref}")
        found[ref] = {**of_branch(ROOT, sha or ref, name, args.base), "window": cut["label"]}
    if args.json:
        print(json.dumps(found, indent=1))
        return 0
    for ref, one in found.items():
        when = f"; bake window {one['window']}" if one["bake"] else ""
        alone = "; lands alone (R3)" if one["alone"] else ""
        print(f"{ref}: {one['label']}{alone}{when} ({one['why']})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
