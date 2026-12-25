import argparse
import json
import os

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.inputs.spaces import drawn_floors, off_land
from bake.land import landform_field
from bake.shared import world_io
from bake.side_pieces import gap_rule, side_pieces_file, side_rim, side_sparse, support
from bake.side_pieces import side_pieces as sp

REACH = 5.0
SHUT = 0.9
COURSE = {"wave": 1.0, "swell": 1.0, "phase": 0.0, "amp": 0.0}


def drawn(folder):
    head, rows = side_pieces_file.read(folder.path("side_pieces.bin"))
    at = side_pieces_file.placed(head, rows)
    solid = ~np.isin(np.array(head["meshes"])[rows["mesh"]], side_sparse.MESHES + ("crown", "limb"))
    keep = np.flatnonzero((at["frame"] == 0) & solid)
    keep = keep[np.argsort(at["x"][keep])]
    top = (rows["z"][keep] + rows["h"][keep]) / 100.0
    return at["x"][keep], at["y"][keep], top, rows["w"][keep] / 200.0 * gap_rule.HEAP_CREST["rock"]


def share(g, ground, sign, floor, pieces):
    X, Y, top, half = pieces
    x1, y1 = g.xy(g.L, 0.0)
    part = slice(X.searchsorted(min(g.px, x1) - REACH), X.searchsorted(max(g.px, x1) + REACH))
    u, v = g.uv(X[part], Y[part])
    tall = (np.abs(v) <= REACH) & (top[part] - floor >= gap_rule.CLOSE_H)
    us = side_rim.places(g)
    land, _ = side_rim.profile(g, ground, sign, floor, np.arange(-side_rim.DEEPEST, REACH + 0.01, 2.0 * side_rim.STEP))
    shut = land.max(axis=1) >= gap_rule.CLOSE_H
    for at, reach in zip(u[tall], half[part][tall], strict=True):
        shut |= np.abs(us - at) <= reach
    return float(shut.mean())


def census(map_path, overlays_dir, world_dir):
    folder = world_io.as_folder(world_dir)
    with open(os.path.join(world_dir, "heights.json"), encoding="utf-8") as handle:
        heights = json.load(handle)
    table = world_io.parse_edges(folder.read_bytes(world_io.EDGES))
    world = pw.load_world(map_path, drawn_floors(heights["rooms"], fixed=heights.get("fixed")), overlays_dir, table.get("world"), *landform_field.hill_and_dry(world_dir))
    world["off"] = off_land(heights["rooms"])
    ground, pieces, out = support.of_folder(folder), drawn(folder), {}
    for e in table["edges"]:
        if e.get("kind") not in ("closed", "void") or e.get("exit_a") or e.get("exit_b") or e.get("dir_a") not in pw.SIDES or e.get("a") not in world["rooms"]:
            continue
        room, side, sign = side_rim.upper(world, e)
        stretch = pw.stretch_of(world["rooms"], e)
        if room is None or room in world["off"] or stretch is None:
            continue
        g = sp.Geo(e["key"], *(sp.plan_to_world(c) for c in stretch), pw.SIDES[e["dir_a"]], -side_rim.DEEPEST, side_rim.LOOK_OUT, COURSE)
        floor = float(world["rooms"][room]["floor"])
        if sp.inside_box(ground, *g.xy(g.L / 2.0, 0.0)) and side_rim.falls(g, ground, sign, floor):
            out[(room, side)] = share(g, ground, sign, floor, pieces)
    return out


def report(name, shares):
    values = np.array(list(shares.values()) or [0.0])
    return "%s: %d closed sides fall away from their room; %d read closed (%.1f %%), %d under half" % (
        name, len(shares), int((values >= SHUT).sum()), 100.0 * float((values >= SHUT).mean()), int((values < 0.5).sum()))


def main(argv=None):
    parser = argparse.ArgumentParser(description="The closed sides whose land falls away, and how many read closed at eye height over the room's floor.")
    parser.add_argument("worlds", nargs="+", help="world folders, the older first")
    parser.add_argument("--map", default="data/map")
    parser.add_argument("--overlays", default="data/overlays")
    parser.add_argument("--room", action="append", default=[], help="a room whose falling sides are printed one by one")
    args = parser.parse_args(argv)
    for world_dir in args.worlds:
        shares = census(args.map, args.overlays, world_dir)
        print(report(world_dir, shares))
        for (room, side), closed in sorted(shares.items()):
            if room in args.room:
                print("  %s %s %.0f %%" % (room, side, 100.0 * closed))


if __name__ == "__main__":
    main()
