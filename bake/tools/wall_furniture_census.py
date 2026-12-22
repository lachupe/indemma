#!/usr/bin/env python3
from __future__ import annotations

import argparse
import collections
import gzip
import json
import os
import struct
import sys

from bake.room_tiles import kinds
from bake.shared import game_file
from bake.shared.grid import CELL_UNITS
from bake.shared.paths import ROOT
from bake.side_pieces import side_kits
from bake.tiles import pack

SIDES = ("west", "north", "east", "south")
NORMALS = ((-1.0, 0.0), (0.0, -1.0), (1.0, 0.0), (0.0, 1.0))
NEAR = 0.01
STONE_BIT = 4


def records_of(raw):
    body, at, out = pack.sections_of(raw)[pack.GEOMETRY], 4, {}
    for _ in range(struct.unpack_from("<I", body, 0)[0]):
        room, length = pack.RECORD_HEAD.unpack_from(body, at)
        at += pack.RECORD_HEAD.size
        out[room] = bytes(body[at:at + length])
        at += length
    return out


def plans_of(path):
    held = pack.read_rooms_file(path)
    in_tile = collections.defaultdict(list)
    for row in held.rooms:
        in_tile[row[1]].append((str(row[0]), row[2]))
    for at, rooms in sorted(in_tile.items()):
        offset, size = held.tiles[at][4], held.tiles[at][5]
        records = records_of(pack.zstd.decompress(held.body[offset:offset + size]))
        for room, index in rooms:
            slots = game_file.decode(records[index]) if index in records else []
            plan = slots[kinds.FAMILIES.index("props")] if len(slots) == len(kinds.FAMILIES) else b""
            if plan:
                yield room, game_file.decode(bytes(plan))


def hung(spec):
    looks = list(spec.get("pieces") or ()) + list((spec.get("appearances") or {}).values())
    return any(isinstance(look, dict) and "hang" in look for look in looks)


def hung_sizes(rules):
    out = set()
    for spec in rules.values():
        for read in (spec, dict(spec, **(spec.get("indoor") or {}))):
            if read.get("place") == "wall" and hung(read):
                out.add((round(float(read.get("footprint", 0.5)), 4), round(float(read.get("depth", 0.0)), 4)))
    return out


def faces_of(row):
    wide, deep, scale = row if row else (1.0, 1.0, 1.0)
    return [CELL_UNITS / 2.0 - side_kits.FACE_DEPTH * scale / (wide if side % 2 == 0 else deep) for side in range(4)]


def rooms_drawn(table):
    rows = {room: (float(row[2]), float(row[3]), float(row[5]) if len(row) > 5 else 1.0) for room, row in (table.get("world") or {}).items()}
    rows.update({room: (float(row[2]), float(row[3]), float(row[6])) for frame in (table.get("frames") or {}).values() for room, row in frame["rooms"].items()})
    return rows


def kit_sides(table):
    out = set()
    for e in table["edges"]:
        for face in "ab":
            if e.get(face) and e.get("kit_" + face):
                out.add((e[face], e.get("dir_" + face)))
    return out


def past_face(plan, faces, skip):
    for pose in plan.values():
        if not isinstance(pose, dict) or pose.get("place") != "wall":
            continue
        radius, slot = float(pose["radius"]), pose["slot"]
        if (round(radius, 4), round(float(pose.get("depth") or 0.0), 4)) in skip:
            continue
        side, at = int(slot["side"]), tuple(slot["position"])
        reach = at[0] * NORMALS[side][0] + at[2] * NORMALS[side][1] + radius
        yield side, reach - faces[side], bool(int(pose["surface"]) >> (STONE_BIT + side) & 1)


def main(argv=None):
    parser = argparse.ArgumentParser(description="The standing pieces of the baked prop plans (room_tiles.bin) that reach past the inner face of the wall on "
                                                 "their side: what the game moves or searches again at load. Reads baked files only; exit 1 where one is found.")
    parser.add_argument("--world", default=os.path.join(ROOT, "data", "world"))
    parser.add_argument("--rooms", default="", help="a list of rooms to print pose by pose")
    args = parser.parse_args(argv)
    with gzip.open(os.path.join(args.world, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        table = json.load(handle)
    with open(os.path.join(ROOT, "data", "props", "rules.json"), encoding="utf-8") as handle:
        skip = hung_sizes(json.load(handle)["kinds"])
    rows, walled, asked = rooms_drawn(table), kit_sides(table), set(filter(None, args.rooms.split(",")))
    bree = set(((table.get("frames") or {}).get("space:bree") or {"rooms": {}})["rooms"])
    count, rooms, worst = collections.Counter(), collections.defaultdict(set), 0.0
    for room, plan in plans_of(os.path.join(args.world, kinds.OUT)):
        for side, past, stone in past_face(plan, faces_of(rows.get(room)), skip):
            count["standing" if stone else "rough"] += 1
            if not stone:
                continue
            if room in asked:
                print("  %s %s  %.2f past the face" % (room, SIDES[side], past))
            if past <= NEAR:
                continue
            worst = max(worst, past)
            for name, held in (("all", True), ("walled", (room, SIDES[side]) in walled), ("bree", room in bree)):
                if held:
                    count[name] += 1
                    rooms[name].add(room)
    print("standing pieces at a wall of stone in the baked plans: %d (and %d at a hedge, rock or fence line, which keep that line's own distance)" % (count["standing"], count["rough"]))
    for name, label in (("all", "reach past the wall's face"), ("walled", "of them on a side with a kit wall"), ("bree", "of them in Bree")):
        print("  %s: %d in %d rooms" % (label, count[name], len(rooms[name])))
    print("  farthest: %.2f" % worst)
    return 1 if count["all"] else 0


if __name__ == "__main__":
    sys.exit(main())
