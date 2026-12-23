#!/usr/bin/env python3
from __future__ import annotations

import argparse
import collections
import gzip
import json
import os
import sys

import numpy as np

from bake.shared import side_key
from bake.shared.grid import LEVEL_HEIGHT
from bake.shared.paths import ROOT
from bake.side_pieces import side_pieces_file

STANDS_FROM = 0.1
CLOSED = 0.03
WALLS = ("kit_wall", "kit_plain")


def read(world, name):
    with gzip.open(os.path.join(world, name), "rt", encoding="utf-8") as handle:
        return json.load(handle)


def walled(facts, row):
    return bool(facts.get("encloses") and facts.get("built")) and row[8] == "roofed"


def wall_tops(head, rec):
    at = side_pieces_file.placed(head, rec)
    wall = np.isin(rec["role"] & 0x7F, [i for i, role in enumerate(head["roles"]) if role in WALLS])
    tops = collections.defaultdict(list)
    rooms = [side_key.rooms_of(key) for key in head["edges"]]
    for i in np.nonzero(wall)[0].tolist():
        base = int(at["storey"][i]) * LEVEL_HEIGHT + float(rec["z"][i]) / 100.0
        for room in rooms[rec["edge"][i]]:
            tops[room].append((base, base + float(rec["h"][i]) / 100.0))
    return tops


def floor_of(row):
    return row[4] * LEVEL_HEIGHT + float(row[5])


def overlap(a, b):
    return min(a[0] + a[2], b[0] + b[2]) - max(a[0], b[0]) > 0.01 and min(a[1] + a[3], b[1] + b[3]) - max(a[1], b[1]) > 0.01


def slots(frames, rooms, tops):
    found = {}
    for name, frame in sorted(frames.items()):
        rows = {room: row for room, row in frame["rooms"].items() if walled(rooms.get(room) or {}, row)}
        for room, row in rows.items():
            for other, below in rows.items():
                if other == room or below[4] not in (row[4], row[4] - 1) or floor_of(below) >= floor_of(row) or not overlap(row, below):
                    continue
                stood = [top for base, top in tops.get(other, ()) if base <= floor_of(below) + STANDS_FROM and top > floor_of(below)]
                if not stood:
                    continue
                gap = floor_of(row) - max(stood)
                if CLOSED < gap < LEVEL_HEIGHT and gap < found.get((name, room), (LEVEL_HEIGHT, ""))[0]:
                    found[(name, room)] = (gap, other)
    return found


def main(argv=None):
    parser = argparse.ArgumentParser(description="Built, roofed rooms over a built, roofed room with air between the walls laid below and the floor above: the places "
                                                 "RoomPlinths.terrace_gap() has to close. Reads the baked files only; tests/buildings_smoke.gd counts those left open.")
    parser.add_argument("--world", default=os.path.join(ROOT, "data", "world"))
    parser.add_argument("--list", action="store_true")
    args = parser.parse_args(argv)
    head, rec = side_pieces_file.read(os.path.join(args.world, "side_pieces.bin"))
    found = slots(read(args.world, "edges.json.gz")["frames"], read(args.world, "rooms.json.gz")["rooms"], wall_tops(head, rec))
    print("rooms over an open slot: %d" % len(found))
    print("  by width: " + ", ".join("%.2f: %d" % pair for pair in sorted(collections.Counter(round(gap, 2) for gap, _ in found.values()).items())))
    print("  by place: " + ", ".join("%s %d" % pair for pair in collections.Counter(name for name, _ in found).most_common(12)))
    for (name, room), (gap, other) in sorted(found.items()) if args.list else ():
        print("  %s over %s  %.2f  %s" % (room, other, gap, name))
    return 0


if __name__ == "__main__":
    sys.exit(main())
