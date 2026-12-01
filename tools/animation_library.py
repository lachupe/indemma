#!/usr/bin/env python3
"""Checks data/animations/library.json against the inventory and writes data/animations/coverage.json.

    tools/animation_library.py [--check]

Every pool entry must name a clip of data/animations/inventory.json ('{s}' expanded to M and F); --check only
validates (exit 1 on an unknown clip). coverage.json gives, per category, pool and phase: how many clips a player
and a mob may draw from, the shortest and longest playing time in seconds (after from/to/speed), how many have
moving fingers, and the gaps -- a phase a player has no clip for, a pool of only one clip, a stated gap.
docs/current/animation-library.md explains the library.
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

LIBRARY = Path("data/animations/library.json")
INVENTORY = Path("data/animations/inventory.json")
COVERAGE = Path("data/animations/coverage.json")
# Clips built at load rather than read from a file (PoseLibrary's held poses).
BUILT = {"grips:Pose_Sit", "grips:Pose_Rest", "grips:Pose_Lie", "grips:Pose_Kneel", "grips:Pose_Ride"}
# Keys of a category that are not pools.
META = {"title", "kind", "trigger", "note", "gap", "races", "sexes", "mob_kinds", "kinds"}


def entries(pool: list) -> list[dict]:
    """A pool as entries {clip, from, to, speed, weight, who, note}, each '{s}' id expanded to its two takes."""
    found: list[dict] = []
    for item in pool:
        entry = {"clip": item} if isinstance(item, str) else dict(item)
        if "{s}" in entry["clip"]:
            for sex in ("M", "F"):
                found.append({**entry, "clip": entry["clip"].replace("{s}", sex), "sex": sex})
        else:
            found.append(entry)
    return found


def playing_time(entry: dict, clip: dict | None) -> float | None:
    if clip is None:
        return None
    start = float(entry.get("from", 0.0))
    end = float(entry.get("to", -1.0))
    if end < 0:
        end = clip["length"]
    return round(max(0.0, end - start) / float(entry.get("speed", 1.0)), 2)


def walk(category: str, node: dict, where: str, clips: dict, out: dict, unknown: list) -> None:
    """Every pool under `node` (a style's or a race's {phase: [entries]})."""
    for key, value in node.items():
        if key in META:
            continue
        if isinstance(value, list):
            phase = key
            rows = entries(value)
            times: list[float] = []
            player = mob = fingers = 0
            for entry in rows:
                clip_id = entry["clip"]
                clip = clips.get(clip_id)
                if clip is None and clip_id not in BUILT:
                    unknown.append(f"{category}/{where}/{phase}: {clip_id}")
                    continue
                who = entry.get("who", "")
                player += who != "mob"
                mob += who != "player"
                fingers += bool(clip and clip["fingers"])
                time = playing_time(entry, clip)
                if time is not None:
                    times.append(time)
            distinct = len({e["clip"].replace(" F ", " ").replace(":F ", ":").replace(":M ", ":") for e in rows
                            if e.get("who") != "mob"})
            out[f"{where}/{phase}"] = {
                "player": player, "mob": mob, "distinct_for_players": distinct, "fingers": fingers,
                "seconds": [min(times), max(times)] if times else None,
            }
        elif isinstance(value, dict):
            walk(category, value, f"{where}/{key}" if where else key, clips, out, unknown)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    library = json.loads(LIBRARY.read_text())
    clips = {c["id"]: c for c in json.loads(INVENTORY.read_text())["clips"]}
    unknown: list[str] = []
    coverage: dict = {}
    gaps: list[str] = []
    for name, category in library["categories"].items():
        pools: dict = {}
        walk(name, {k: v for k, v in category.items() if k not in META}, "", clips, pools, unknown)
        for race, override in category.get("races", {}).items():
            walk(name, override, f"race:{race}", clips, pools, unknown)
        for sex, override in category.get("sexes", {}).items():
            walk(name, override, f"sex:{sex}", clips, pools, unknown)
        for kind, pool in category.get("mob_kinds", {}).items():
            walk(name, {kind: pool}, "mob_kind", clips, pools, unknown)
        coverage[name] = {"title": category["title"], "kind": category["kind"], "pools": pools}
        for where, pool in pools.items():
            if where.startswith(("race:", "sex:", "mob_kind")):
                continue
            if pool["player"] == 0:
                gaps.append(f"{name} {where}: no clip for players" + (" (mobs only)" if pool["mob"] else ""))
            elif pool["distinct_for_players"] == 1 and not where.endswith(("/loop", "/idle", "/move")):
                gaps.append(f"{name} {where}: one clip only")
        for node in [category] + [v for v in category.values() if isinstance(v, dict)]:
            if isinstance(node.get("gap"), str):
                gaps.append(f"{name}: {node['gap']}")
    if unknown:
        print("animation_library: unknown clips:\n  " + "\n  ".join(unknown), file=sys.stderr)
        return 1
    if args.check:
        print(f"animation_library: {len(library['categories'])} categories, every clip known")
        return 0
    out = {
        "schema": 1,
        "_comment": "Made by tools/animation_library.py from library.json and inventory.json; do not edit. seconds: "
                    "the shortest and longest playing time of the pool at speed 1 after from/to.",
        "categories": coverage,
        "gaps": sorted(set(gaps)),
    }
    text = json.dumps(out, indent="\t", ensure_ascii=False)
    COVERAGE.write_text(text + "\n")
    print(f"animation_library: {len(coverage)} categories, {len(out['gaps'])} gaps -> {COVERAGE}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
