"""The verify limits a package changed, judged on TODAY's shipped world before its bake (the coordinator, 2026-11-29: s1129e and s1129i
failed their release verify only because a branch set a count_bands base from an older world; a dry run would have said so before a
50-minute bake).

Reads the counting rows of data/count_bands.json at OLD (the package's base, git) and as they stand now, takes the rows that are new or
changed, counts today's world folder with the release verify's own checks (bake/tools/verify.py verify_fine(), quiet; no bake, about two
minutes) and flags each changed row that today's world passes under the old row but not under the new one: "base X set below today's
world count Y". A row may claim the change on purpose with `"lowers": "why the package's code takes the count down"`: then it is a note.
A WARNING, never a refusal: the package's own code may well lower the count (the bake decides). Rows the fine verify does not count (the
cave shell, found, registry and miniature censuses) are named as not measured.

    python3 -m bake.tools.band_dry_run --old=REV [--world=data/world]     prints `warn:`/`note:` lines; exit 0 (2: usage)
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys

from bake.shared.common import PROJECT
from bake.shared import count_bands

RANK = {"ok": 0, "warn": 1, "fail": 2}
KEYS = ("base", "side", "warn", "fail")


def changed_rows(old, new):
    """{name: (old_row or None, new_row)} of the counting rows new or changed in base/side/warn/fail. Pure."""
    out = {}
    for name, row in new.items():
        before = old.get(name)
        if before is None or any(before.get(k) != row.get(k) for k in KEYS):
            out[name] = (before, row)
    return out


def findings(changed, counts):
    """[(kind, name, line)] for the changed rows against today's counts {name: value}; kind "warn", "note" or "unmeasured". Pure."""
    found = []
    for name, (before, row) in sorted(changed.items()):
        if name not in counts or counts[name] is None:
            found.append(("unmeasured", name, f"{name}: changed, not counted without a bake (the release verify counts it)"))
            continue
        value = counts[name]
        now = count_bands.judge(row, value)
        then = count_bands.judge(before, value) if before else "ok"
        if RANK[now] <= RANK[then]:
            continue
        side = row.get("side", "most")
        word = "below" if side == "most" else "above"
        line = (f"{name}: base {row['base']} set {word} today's world count {value} ({then} -> {now} on the shipped world; "
                f"s1129i class)")
        if row.get("lowers"):
            found.append(("note", name, line + f"; the branch says its code changes it: {row['lowers']}"))
        else:
            found.append(("warn", name, line))
    return found


def table_at(rev):
    text = subprocess.run(["git", "show", f"{rev}:data/count_bands.json"], cwd=PROJECT, capture_output=True, text=True)
    return json.loads(text.stdout).get("counting", {}) if text.returncode == 0 else {}


def world_counts(world, names):
    """{check: count} of the fine verify's counting records over a world folder; {} when the folder cannot be read."""
    from bake.tools.verify import verify_fine
    try:
        records = verify_fine(world, quiet=True)
    except (OSError, KeyError, ValueError) as error:
        print(f"warn: band dry run: {world} not readable ({error}); nothing counted")
        return {}
    return {r["check"]: r["count"] for r in records if r.get("check") in names and r.get("count") is not None}


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--old", required=True)
    parser.add_argument("--world", default=os.path.join(PROJECT, "data", "world"))
    args = parser.parse_args(argv)
    changed = changed_rows(table_at(args.old), count_bands.load()["counting"])
    if not changed:
        print("ok:   band dry run: no verify limit changed")
        return 0
    counts = world_counts(args.world, set(changed))
    lines = findings(changed, counts)
    for kind, _name, line in lines:
        print(("warn: " if kind == "warn" else "note: ") + "band dry run: " + line)
    if not any(kind == "warn" for kind, _n, _l in lines):
        print(f"ok:   band dry run: {len(changed)} changed limit(s), none below today's world")
    return 0


if __name__ == "__main__":
    sys.exit(main())
