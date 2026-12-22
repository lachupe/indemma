from __future__ import annotations

import argparse
import gzip
import json
import sys
from collections import Counter, defaultdict
from pathlib import Path

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake.ways import way_records

from tools.house_lab import bree_crowns, parts


def inspect_plans(doc, plots, sides, rooms):
    owners = {}
    issues = []
    skipped = []
    counts = Counter()
    for anchor, plan in doc["crowns"].items():
        members = plan["rooms"]
        if anchor not in members:
            issues.append(f"{anchor}: missing anchor")
        if not plan.get("finish"):
            issues.append(f"{anchor}: missing finish")
        for i, room in enumerate(members):
            if room in owners:
                issues.append(f"{anchor}: {room} also belongs to {owners[room]}")
            owners[room] = anchor
            if room not in plots or plots[room][8] != "roofed":
                issues.append(f"{anchor}: {room} lacks a roofed plot")
            elif plots[room][2:4] != plan["size"]:
                issues.append(f"{anchor}: {room} covers {plots[room][2:4]} cells, its plan {plan['size']}: export the plans again")
            elif anchor in plots:
                offset = [plots[room][j] - plots[anchor][j] for j in (0, 1)]
                if i >= len(plan["offsets"]) or plan["offsets"][i] != offset or plots[room][4:6] != plots[anchor][4:6]:
                    issues.append(f"{anchor}: {room} moved off the planned footprint or floor")
        pieces = {p["key"]: p for p in plan["placements"]}
        for piece in plan["placements"]:
            if piece.get("ground") or piece["part"] in ("door_leaf", "threshold", "plinth"):
                issues.append(f"{anchor}: duplicate ground piece {piece['key']}")
            if piece["part"] not in ("wall", "wall_half") or piece["shape"] == "anchor":
                continue
            foot = piece["origin"][1] - piece["size"][1] / 2
            rail = pieces.get(piece["key"] + "/rail")
            if rail:
                top = rail["origin"][1] + rail["size"][1] / 2
                if abs(top - foot) > 0.001:
                    issues.append(f"{anchor}: {piece['key']} rail joint {foot - top:g} m")
                foot = rail["origin"][1] - rail["size"][1] / 2
            storey = piece["key"].partition("/")[0]
            seat = plan["wall_top"] + (int(storey[1:]) - 1) * float(parts.LEVEL)
            if abs(foot - seat) > 0.001:
                issues.append(f"{anchor}: {piece['key']} wall foot {foot:g} m, expected {seat:g} m")
    approaches = {face["far"] for row in sides.values() for face in row["faces"].values()
                  if face["room"] in owners and face.get("exit") and face.get("far") in plots}
    indexed = defaultdict(list)
    for key, row in sides.items():
        faces = row["faces"].values()
        if not any(face["room"] in owners for face in faces):
            if "closed" not in row["states"] or not any(face["room"] in approaches for face in faces):
                continue
            counts["approach_doors"] += 1
        counts["ways"] += 1
        for face in faces:
            if face.get("exit") and face["room"] in owners:
                indexed[face["room"], face["dir"]].append((key, face))
        if row["drawer"] != "way_object" or any(face["room"] not in plots for face in faces):
            skipped.append(f"{key}: {row['drawer']} or remote endpoint")
            continue
        if any(face.get("secret") for face in faces):
            skipped.append(f"{key}: check both discovery states in play")
            continue
        leaf = row.get("leaf", {}).get("kind", "none")
        if ("closed" in row["states"]) != (leaf not in ("", "none")):
            issues.append(f"{key}: {leaf} leaf disagrees with states {row['states']}")
        centres = []
        for face in faces:
            window = face.get("window", {})
            at = window.get("at", [])
            if len(at) != 2 or min(window.get("height", 0), window.get("width", 0)) <= 0:
                issues.append(f"{key}: {face['room']}:{face['dir']} missing opening")
                continue
            plot = plots[face["room"]]
            centres.append(tuple(round((plot[i] + plot[i + 2] / 2) * float(parts.CELL) + at[i] * plot[i + 2], 4)
                                 for i in range(2)))
        if len({face.get("frame") for face in faces}) > 1:
            counts["instance_ways"] += 1
            skipped.append(f"{key}: verify the transition between frames in play")
        elif any(abs(x - centres[0][0]) > 0.01 or abs(y - centres[0][1]) > 0.01 for x, y in centres[1:]):
            issues.append(f"{key}: opening centres {centres} m disagree")
    for room, owner in owners.items():
        if room not in rooms:
            issues.append(f"{owner}: {room} absent from room records")
            continue
        for direction, way in rooms[room]["exits"].items():
            if direction not in ("west", "north", "east", "south") or not way.get("target"):
                continue
            counts["exit_faces"] += 1
            matches = indexed[room, direction]
            if len(matches) != 1:
                issues.append(f"{owner}: {room}:{direction} has {len(matches)} opening records")
            elif str(matches[0][1].get("far")) != str(way["target"]):
                issues.append(f"{owner}: {room}:{direction} misses {way['target']}")
    counts["plans"] = len(doc["crowns"])
    counts["rooms"] = len(owners)
    return dict(counts), sorted(issues), sorted(skipped)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--world", type=Path, default=bree_crowns.EDGES_PATH.parent)
    world = parser.parse_args().world
    with gzip.open(world / "edges.json.gz", "rt", encoding="utf-8") as handle:
        edges = json.load(handle)
    with gzip.open(world / "rooms.json.gz", "rt", encoding="utf-8") as handle:
        rooms = json.load(handle)["rooms"]
    doc = json.loads(bree_crowns.OUT_PATH.read_text(encoding="utf-8"))
    plots = bree_crowns.plan_plots(edges["frames"])
    sides = way_records.read_sides(way_records.path_in(world))
    counts, issues, skipped = inspect_plans(doc, plots, sides, rooms)
    print(json.dumps({"counts": counts, "issues": issues, "unmeasured": skipped,
                      "scope": "Plan and opening records only. Verify placed support, wall spans, clearance and return in the scene."}, indent=2))
    return bool(issues)


if __name__ == "__main__":
    raise SystemExit(main())
