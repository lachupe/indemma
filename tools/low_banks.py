#!/usr/bin/env python3
import argparse
import collections
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.land.water_rules import BANK_UNDER, SAME_LEVEL  # noqa: E402
from bake.shared import paths, world_io  # noqa: E402
from bake.shared.grid import CELL_UNITS, FINE, side_touch  # noqa: E402
from bake.side_plan import open_sides  # noqa: E402

ROOT = paths.ROOT
BEHIND_FROM, BEHIND_TO = 4.0, 16.0
ALONG_LEAST = 4.0
UNDER_LEAST = SAME_LEVEL
SHALLOW = 1.0


def middle(plate):
    return plate.get("middle") or plate["c"]


def plate_rect(plate):
    w, h = (v / CELL_UNITS for v in plate.get("part") or (CELL_UNITS, CELL_UNITS))
    x, y = middle(plate)
    return (x - w / 2.0, y - h / 2.0, w, h)


def read(folder):
    world = world_io.WorldFolder(folder)
    meta, water, plates = world.load("world.json"), world.load("water.json"), world.load("surface.json")["plates"]
    fine = world_io.read_fine_grid(world, meta).astype(np.float32)
    wet = world_io.runs_mask(world_io.read_runs(world), fine.shape)
    return meta["box"], water, plates, fine, wet


def behind_crest(height, past, side, level):
    """Bool: the points with no crest at or over `level` plus BANK_UNDER between the water's side and them, straight out from it."""
    axis = 1 if side in ("west", "east") else 0
    out = -1 if side in ("west", "north") else 1
    crest = np.where(past >= 0.0, height, -np.inf)
    reached = np.maximum.accumulate(crest[:, ::out] if axis else crest[::out], axis=axis)
    return (reached[:, ::out] if axis else reached[::out]) < level + BANK_UNDER - 0.01


def low_sides(box, water, plates, fine, wet):
    """The closed sides of rooms of water with low land behind them that no bank holds off the water."""
    levels = {reach["id"]: reach["level"] for reach in water["reaches"]}
    rows, columns = fine.shape
    out = []
    for room, side in water["closed_sides"]:
        plate, level = plates.get(room), levels.get(water["rooms"].get(room))
        if not plate or level is None:
            continue
        rect = plate_rect(plate)
        i0, j0, i1, j1 = open_sides.side_bbox(rect, side, box, FINE, BEHIND_TO)
        i0, j0, i1, j1 = max(i0, 0), max(j0, 0), min(i1 + 1, columns), min(j1 + 1, rows)
        J, I = np.meshgrid(np.arange(j0, j1), np.arange(i0, i1), indexing="ij")
        past, lateral, _ = open_sides.side_distances(I, J, rect, side, box, FINE)
        band = (past >= BEHIND_FROM) & (past <= BEHIND_TO) & (lateral <= 0.0) & ~wet[j0:j1, i0:i1]
        depth = np.where(band, level - fine[j0:j1, i0:i1], -np.inf)
        low = (depth > UNDER_LEAST) & behind_crest(np.where(wet[j0:j1, i0:i1], -np.inf, fine[j0:j1, i0:i1]), past, side, level)
        along = J if side in ("west", "east") else I
        width = len(np.unique(along[low])) * CELL_UNITS / FINE
        if width >= ALONG_LEAST:
            out.append({"room": room, "side": side, "level": level, "under": float(depth[low].max()),
                        "median": float(np.median(depth[low])), "along": width})
    return out


def low_rooms(water, plates):
    levels = {reach["id"]: reach["level"] for reach in water["reaches"]}
    wet_rooms = {room: levels[reach] for room, reach in water["rooms"].items() if reach in levels and room in plates}
    cells = collections.defaultdict(list)
    for room in wet_rooms:
        x, y = middle(plates[room])
        cells[(int(np.floor(x + 0.5)), int(np.floor(y + 0.5)))].append(room)
    marsh = set(water.get("marsh") or {})
    out = []
    for room, plate in plates.items():
        if room in water["rooms"] or room in marsh or plate.get("class") == "water" or "c" not in plate:
            continue
        x, y = middle(plate)
        cx, cy = int(np.floor(x + 0.5)), int(np.floor(y + 0.5))
        near = [w for dx in (-1, 0, 1) for dy in (-1, 0, 1) for w in cells.get((cx + dx, cy + dy), [])]
        if not near:
            continue
        touching = [w for w in near if side_touch(plate_rect(plate), plate_rect(plates[w]))]
        worst = max(near, key=lambda w: wet_rooms[w])
        under = wet_rooms[worst] - plate["f"]
        if under > UNDER_LEAST:
            out.append({"room": room, "floor": plate["f"], "water": worst, "level": wet_rooms[worst], "under": under,
                        "shares_side": worst in touching, "any_shared": bool(touching), "class": plate.get("class", "")})
    return out


def depth_class(under):
    return "a %.1f-%.1f" % (UNDER_LEAST, SHALLOW) if under <= SHALLOW else ("b %.1f-3" % SHALLOW if under <= 3.0 else "c over 3")


def main(argv=None):
    parser = argparse.ArgumentParser(prog="low_banks.py")
    parser.add_argument("world", nargs="?", default=os.path.join(ROOT, "data", "world"))
    args = parser.parse_args(argv)
    box, water, plates, fine, wet = read(args.world)
    sides = sorted(low_sides(box, water, plates, fine, wet), key=lambda r: -r["under"])
    rooms = sorted(low_rooms(water, plates), key=lambda r: -r["under"])
    print("closed water sides %d, low banks %d, by depth %s" % (
        len(water["closed_sides"]), len(sides), dict(sorted(collections.Counter(depth_class(r["under"]) for r in sides).items()))))
    print("dry rooms under the water beside them %d, sharing a side with it %d, only near %d, by depth %s" % (
        len(rooms), sum(r["shares_side"] for r in rooms), sum(not r["shares_side"] for r in rooms),
        dict(sorted(collections.Counter(depth_class(r["under"]) for r in rooms).items()))))
    print("\nSIDE\troom\tside\tlevel\tdeepest\tmedian\talong")
    for r in sides:
        print("side\t%(room)s\t%(side)s\t%(level).2f\t%(under).2f\t%(median).2f\t%(along).0f" % r)
    print("\nROOM\troom\tfloor\twater\tlevel\tunder\tshares_side\tany_shared\tclass")
    for r in rooms:
        print("room\t%(room)s\t%(floor).2f\t%(water)s\t%(level).2f\t%(under).2f\t%(shares_side)d\t%(any_shared)d\t%(class)s" % r)
    return 0


if __name__ == "__main__":
    sys.exit(main())
