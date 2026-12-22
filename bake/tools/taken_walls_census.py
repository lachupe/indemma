#!/usr/bin/env python3
from __future__ import annotations

import argparse
import collections
import gzip
import json
import os
import sys

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.shared import side_key
from bake.shared.grid import CELL_UNITS as CELL
from bake.shared.paths import ROOT
from bake.side_pieces import side_compose, side_kits, side_pieces_file, side_stretches
from bake.side_pieces.frame_rect import lattice_rect

WALL = "kit_wall"
OFF_LINE = 0.1
ONE_FLOOR = 1.0
NO_COURSE = side_stretches.WAY_ROLES | (side_stretches.KIT_ROLES - {WALL})


def frame_rooms(table):
    return {room: (name, row) for name, frame in (table.get("frames") or {}).items() for room, row in frame["rooms"].items()}


def side_line(row, side):
    p, q = sorted(pw.corners_of({"rect": lattice_rect(row)}, side))
    across = 1 if side in ("north", "south") else 0
    return across, p[across], p[1 - across], q[1 - across]


def kit_closed(table):
    return [e for e in table["edges"] if e.get("kind") == "closed" and (e.get("kit_a") or e.get("kit_b"))]


def door_place(row, side, width):
    _, _, low, high = side_line(row, side)
    reach = (width / 2.0 + side_compose.ENTRANCE_RUN_LEAST) * min(float(row[6]), 1.0) / CELL
    middle = (low + high) / 2.0
    return middle - reach, middle + reach


def line_at(place):
    return int(round(place / OFF_LINE))


def way_stones_by_line(head, rec):
    at = side_pieces_file.placed(head, rec)
    keys, roles = head["edges"], head["roles"]
    ways = np.array([key in (head.get("entrances") or {}) and bool(side_key.sides_of(key)) for key in keys], bool)
    course = np.array([role not in NO_COURSE for role in roles], bool)
    out = collections.defaultdict(list)
    for i in np.nonzero(ways[rec["edge"]] & course[rec["role"] & 0x7F])[0].tolist():
        key = keys[rec["edge"][i]]
        across = 1 if side_key.sides_of(key)[0][1] in ("north", "south") else 0
        place = float(at["y"][i] if across else at["x"][i]) / CELL + 0.5
        along = float(at["x"][i] if across else at["y"][i]) / CELL + 0.5
        half = float(rec["w"][i]) / 200.0 / CELL
        stone = (key, along - half, along + half, float(rec["z"][i]) / 100.0, roles[rec["role"][i] & 0x7F] == WALL)
        out[(head["frames"][at["frame"][i]], int(at["storey"][i]), across, line_at(place))].append(stone)
    return out


def ranked(rooms, key, kit, roofed=False):
    faces = side_key.sides_of(key)
    edge = {"key": key, "a": faces[0][0], "b": faces[1][0] if len(faces) > 1 else ""}
    scales = {room: {"scale": min(float(rooms[room][1][6]), 1.0)} for room, _ in faces if room in rooms}
    return side_stretches.plan_rank(edge, scales, {"blocker": side_kits.KIT if kit else ""}, lambda rec: kit, kit and roofed)


def taken(table, head, rec):
    rooms, stones = frame_rooms(table), way_stones_by_line(head, rec)
    entrances, found = head.get("entrances") or {}, collections.defaultdict(list)
    roofed = {(e.get(face), e.get("dir_" + face)) for e in table["edges"] for face in "ab" if (e.get("kit_" + face) or {}).get("roofed")}
    for e in table["edges"]:
        if e.get("kind") != "closed" or e["a"] not in rooms:
            continue
        frame, row = rooms[e["a"]]
        across, place, low, high = side_line(row, e["dir_a"])
        for near in (-1, 0, 1):
            for key, a, b, base, wall in stones.get((frame, int(row[4]), across, line_at(place) + near), ()):
                shared = (max(a, low), min(b, high))
                if key == e["key"] or not low < (a + b) / 2.0 < high or abs(base - float(row[5])) > ONE_FLOOR:
                    continue
                door_room, door_side = side_key.sides_of(key)[0]
                if door_room not in rooms or side_stretches.holds_way(door_place(rooms[door_room][1], door_side, float(entrances[key][1])), low, high):
                    continue
                if entrances[key][2] == "model":
                    continue
                kits = [e.get("kit_" + face) or {} for face in "ab"]
                if ranked(rooms, e["key"], any(kits), any(kit.get("roofed") for kit in kits)) > ranked(rooms, key, wall, (door_room, door_side) in roofed):
                    found[(e["key"], key)].append(shared)
    return {pair: sum(b - a for a, b in side_stretches.merged(spans)) * CELL for pair, spans in found.items()}


def unanswered(table, head, rec):
    laid = {head["edges"][i] for i in np.unique(rec["edge"])}
    stated = set(head.get("held") or ()) | set(head.get("land") or ()) | set(head.get("interface") or ())
    answered = laid | stated
    return sorted(e["key"] for e in kit_closed(table) if e["key"] not in answered)


def main(argv=None):
    parser = argparse.ArgumentParser(description="Closed sides whose stretch a door standing elsewhere on the line laid, though the side ranks before it, and closed kit sides with "
                                                 "neither a piece nor a stated reason. Reads two files, bakes nothing; exit 1 where either is found.")
    parser.add_argument("--world", default=os.path.join(ROOT, "data", "world"), help="the folder of edges.json.gz")
    parser.add_argument("--pieces", default="", help="a side_pieces.bin of a trial (default: the world's)")
    args = parser.parse_args(argv)
    with gzip.open(os.path.join(args.world, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        table = json.load(handle)
    head, rec = side_pieces_file.read(args.pieces or os.path.join(args.world, "side_pieces.bin"))
    walls, silent = taken(table, head, rec), unanswered(table, head, rec)
    print("closed kit sides: %d" % len(kit_closed(table)))
    print("closed sides whose stretch a door elsewhere on the line took: %d" % len(walls))
    for (key, owner), units in sorted(walls.items()):
        print("  %s  %.1f units by %s" % (key, units, owner))
    print("no piece and no stated reason: %d" % len(silent))
    for key in silent:
        print("  " + key)
    return 1 if walls or silent else 0


if __name__ == "__main__":
    sys.exit(main())
