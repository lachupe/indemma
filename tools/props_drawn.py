#!/usr/bin/env python3
from __future__ import annotations

import argparse
import collections
import gzip
import json
import os
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402

ROOT = store_paths.ROOT
UNKNOWN_PREFIX = "not laid, and build()"
VALID_FATES = ("drawn", "partial", "dropped")


def default_dump() -> str:
    return os.path.abspath(os.path.join(ROOT, "..", "storage", "props-placed", "props_placed.json.gz"))


def load_dump(path: str) -> dict:
    opener = gzip.open if path.endswith(".gz") else open
    with opener(path, "rt", encoding="utf-8") as handle:
        return json.load(handle)


def fate_of(row: dict) -> str:
    declared = str(row.get("fate") or "")
    if declared in VALID_FATES:
        return declared
    asked = max(int(row.get("asked", 1)), 1)
    placed = int(row.get("placed", 0))
    if placed >= asked:
        return "drawn"
    return "dropped" if placed <= 0 else "partial"


def is_silent_drop(row: dict) -> bool:
    asked = max(int(row.get("asked", 1)), 1)
    placed = int(row.get("placed", 0))
    if placed >= asked:
        return False
    why = str(row.get("why_not") or "").strip()
    return not why or why.startswith(UNKNOWN_PREFIX)


def silent_drops(table: dict) -> list[dict]:
    room_ids = table.get("room_ids") or {}
    out = []
    for key, rows in sorted((table.get("rooms") or {}).items()):
        for row in rows:
            if is_silent_drop(row):
                out.append({
                    "key": key,
                    "room_id": str(room_ids.get(key, "")),
                    "id": str(row.get("id", "")),
                    "prop": str(row.get("prop", "")),
                    "asked": int(row.get("asked", 1)),
                    "placed": int(row.get("placed", 0)),
                    "fate": fate_of(row),
                    "why_not": str(row.get("why_not", "")),
                })
    return out


def summarize(table: dict) -> dict:
    rooms = table.get("rooms") or {}
    counts = collections.Counter()
    reasons = collections.Counter()
    items = 0
    silent = 0
    for rows in rooms.values():
        for row in rows:
            items += 1
            fate = fate_of(row)
            counts[fate] += 1
            if is_silent_drop(row):
                silent += 1
            if fate != "drawn":
                reasons[str(row.get("why_not") or "(no reason)")] += 1
    return {
        "rooms": len(rooms),
        "items": items,
        "drawn": counts["drawn"],
        "partial": counts["partial"],
        "dropped": counts["dropped"],
        "silent": silent,
        "reasons": dict(reasons.most_common()),
    }


def room_rows(table: dict, target: str) -> list[dict]:
    rooms = table.get("rooms") or {}
    if target in rooms:
        return list(rooms[target])
    for key, rid in (table.get("room_ids") or {}).items():
        if str(rid) == str(target):
            return list(rooms.get(key, []))
    return []


def dump_rooms(rooms: list[str], map_path: str | None = None, out_path: str | None = None) -> dict:
    resolved_map = map_path or store_paths.map_path()
    with tempfile.TemporaryDirectory() as stage:
        target = out_path or os.path.join(stage, "props_placed.json.gz")
        cmd = [
            os.path.join(ROOT, "tools", "godot_slot.sh"),
            os.path.join(ROOT, "run.sh"),
            "--headless",
            "--script",
            "tools/props_placed_dump.gd",
            "--",
            "--map=" + resolved_map,
            "--out=" + target,
        ]
        for rid in rooms:
            cmd.append("--room=" + str(rid))
        subprocess.run(cmd, cwd=ROOT, check=True)
        return load_dump(target)


def format_report(table: dict, rooms: list[str] | None = None) -> str:
    summary = summarize(table)
    lines = [
        "props_drawn: %d rooms, %d items (drawn %d, partial %d, dropped %d, silent %d)" % (
            summary["rooms"], summary["items"], summary["drawn"], summary["partial"], summary["dropped"], summary["silent"]
        )
    ]
    for reason, count in summary["reasons"].items():
        lines.append("  %4d  %s" % (count, reason))
    if rooms:
        for target in rooms:
            rows = room_rows(table, target)
            lines.append("room %s (%d items):" % (target, len(rows)))
            for row in rows:
                fate = fate_of(row)
                why = (" -- " + str(row.get("why_not"))) if row.get("why_not") else ""
                lines.append("  %-7s %s (%d/%d, %s)%s" % (
                    fate, row.get("prop", row.get("id", "")), int(row.get("placed", 0)),
                    max(int(row.get("asked", 1)), 1), row.get("slot", "none"), why
                ))
    return "\n".join(lines)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dump", default=None)
    parser.add_argument("--room", action="append", default=[])
    parser.add_argument("--map", default=None)
    parser.add_argument("--out", default=None)
    parser.add_argument("--json", action="store_true")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args(argv)
    if args.dump:
        table = load_dump(args.dump)
    elif args.room:
        table = dump_rooms(args.room, map_path=args.map, out_path=args.out)
    else:
        table = load_dump(default_dump())
    faults = silent_drops(table)
    if args.json:
        payload = {"summary": summarize(table), "silent_drops": faults}
        if args.room:
            payload["rooms"] = {r: room_rows(table, r) for r in args.room}
        print(json.dumps(payload, indent=2, sort_keys=True))
    else:
        print(format_report(table, args.room or None))
        for fault in faults:
            print("SILENT DROP: %s (%s) %s %d/%d: %s" % (
                fault["key"], fault["room_id"], fault["prop"], fault["placed"], fault["asked"], fault["why_not"]
            ))
    return 1 if (args.check and faults) else 0


if __name__ == "__main__":
    sys.exit(main())
