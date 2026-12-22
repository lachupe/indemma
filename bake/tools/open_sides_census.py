#!/usr/bin/env python3
from __future__ import annotations

import argparse
import gzip
import json
import math
import os
import sys

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.shared import found_layer, mapxml, side_key
from bake.shared.paths import ROOT
from bake.side_pieces import gap_rule, side_census, side_compose, side_pieces, side_pieces_file
from bake.tools import place_walls_census

HALF_BAND = 2.0


def frame_of(places, key):
    faces = side_key.sides_of(key)
    (p, q), low, high = place_walls_census.side_line(places(faces[0][0]), faces[0][1]), 0.0, math.inf
    along = 0 if faces[0][1] in ("north", "south") else 1
    if len(faces) > 1:
        r, t = place_walls_census.side_line(places(faces[1][0]), faces[1][1])
        low, high = max(p[along], r[along]), min(q[along], t[along])
        p, q = [(low, p[1]), (high, p[1])] if along == 0 else [(p[0], low), (p[0], high)]
    return side_pieces.Geo(key, p, q, pw.SIDES[faces[0][1]], -HALF_BAND, HALF_BAND, side_compose.run_course(key, 1, 2.0 * HALF_BAND))


def stones_of(head, rec, key):
    at = side_pieces_file.placed(head, rec)
    kits = (head.get("kits") or {}).get("meshes") or {}
    out = []
    for i in np.nonzero(rec["edge"] == head["edges"].index(key))[0].tolist():
        mesh = head["meshes"][rec["mesh"][i]]
        out.append({"mesh": mesh, "role": head["roles"][rec["role"][i] & 0x7F], "x": float(at["x"][i]), "y": float(at["y"][i]), "z": float(rec["z"][i]) / 100.0,
                    "yaw": float(rec["yaw"][i]) / 65535.0 * math.tau, "wide": float(rec["w"][i]) / 100.0, "h": float(rec["h"][i]) / 100.0,
                    "deep": float((kits.get(mesh) or {}).get("depth", 1.0))})
    return out


def piece_of(g, stone):
    half = stone["wide"] / 2.0
    u, v = g.uv(stone["x"], stone["y"])
    p = side_pieces.Piece(g, stone["mesh"], stone["role"], u, v, half, half, stone["h"], stone["yaw"], (0, 0, 0), 0.0, 0.0, "", wr=half)
    p.x, p.y, p.z, p.deep = stone["x"], stone["y"], stone["z"], stone["deep"]
    p.u, p.v, _ = side_census.body(g, p)
    return p


def width_of(places, scales, head, rec, key):
    g, k = frame_of(places, key), min([scales(room) or 1.0 for room, _ in side_key.sides_of(key)])
    width = side_census.crossing_widest(side_pieces, g, [piece_of(g, stone) for stone in stones_of(head, rec, key)], k, [], [])
    return math.floor(width / k * 100.0) / 100.0


def main(argv=None):
    parser = argparse.ArgumentParser(description="The sides side_pieces.bin lists as open (`open_sides`), and whether this code finds each closed by its own pieces "
                                                 "alone. The width is the bake's: only the bake knows the land and the ways across. Bakes nothing.")
    parser.add_argument("--world", default=os.path.join(ROOT, "data", "world"))
    parser.add_argument("--map", default="")
    args = parser.parse_args(argv)
    with gzip.open(os.path.join(args.world, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        table = json.load(handle)
    found = found_layer.load(found_layer.PATH)
    cells = {room.id: (room.x, room.y) for room in mapxml.rooms_of(args.map or mapxml.default_map())}
    places, scales = place_walls_census.rects_of(table, found, cells), place_walls_census.scales_of(table, found)
    head, rec = side_pieces_file.read(os.path.join(args.world, "side_pieces.bin"))
    listed = head.get("open_sides") or {}
    now = {key: width_of(places, scales, head, rec, key) for key in sorted(listed)}
    print("open sides the bake lists: %d; not closed by their own pieces: %d" % (len(listed), sum(width >= gap_rule.GAP_MOST for width in now.values())))
    for key, width in now.items():
        verdict = "not closed by its own pieces" if width >= gap_rule.GAP_MOST else "closed by its own pieces, %.2f the widest gap left" % width
        print("  %s  %.2f in the bake; %s" % (key, listed[key], verdict))
    return 0


if __name__ == "__main__":
    sys.exit(main())
