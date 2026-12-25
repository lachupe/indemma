#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import paths as store_paths  # noqa: E402

ALLOWED = ("118667", "118668", "118675")
KEEP = ("fate", "placed", "asked", "slot", "scale", "prop", "kind")


def dump(out: str) -> int:
    cmd = [os.path.join(ROOT, "tools", "godot_slot.sh"), os.path.join(ROOT, "run.sh"), "--headless", "--script", "tools/bridge_props_dump.gd", "--",
           "--map=" + store_paths.map_path(), "--out=" + os.path.abspath(out)]
    return subprocess.run(cmd, cwd=ROOT, check=False).returncode


def load(path: str) -> dict:
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)["rooms"]


def rows_by_id(room: dict) -> dict:
    return {str(row["id"]): {name: row.get(name) for name in KEEP} for row in room.get("rows", [])}


def compare(before: dict, after: dict, allowed: tuple[str, ...]) -> tuple[list[str], int]:
    lines, outside = [], 0
    for room in sorted(set(before) | set(after), key=lambda text: (len(text), text)):
        if room not in before or room not in after:
            lines.append("%s: bridge room only %s" % (room, "after" if room in after else "before"))
            outside += room not in allowed
            continue
        old, new = rows_by_id(before[room]), rows_by_id(after[room])
        notes = ["  lost %s %s" % (key, old[key]) for key in sorted(set(old) - set(new))]
        notes += ["  new %s %s" % (key, new[key]) for key in sorted(set(new) - set(old))]
        notes += ["  changed %s: %s -> %s" % (key, old[key], new[key]) for key in sorted(set(old) & set(new)) if old[key] != new[key]]
        if notes:
            lines.append("%s (%s)%s" % (room, after[room].get("key", ""), "" if room in allowed else "  OUTSIDE THE ALLOWED ROOMS"))
            lines.extend(notes)
            outside += room not in allowed
    return lines, outside


def main() -> int:
    ask = argparse.ArgumentParser(description="dump OUT.json: Godot headless builds every room whose baked bridge flag is set and writes its props. compare BEFORE AFTER: room by room, exit 1 if a room outside --allow changed.")
    ask.add_argument("verb", choices=("dump", "compare"))
    ask.add_argument("paths", nargs="+")
    ask.add_argument("--allow", default=",".join(ALLOWED))
    args = ask.parse_args()
    if args.verb == "dump":
        return dump(args.paths[0])
    before, after = load(args.paths[0]), load(args.paths[1])
    lines, outside = compare(before, after, tuple(part for part in args.allow.split(",") if part))
    print("bridge_props: %d bridge rooms before, %d after, %d changed outside the allowed rooms" % (len(before), len(after), outside))
    print("\n".join(lines))
    return 1 if outside else 0


if __name__ == "__main__":
    sys.exit(main())
