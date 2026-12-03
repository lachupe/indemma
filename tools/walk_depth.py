"""How deep the figure stands in water where it walks (FIX.497): a room the client walks (any terrain but WATER, RAPIDS and UNDERWATER:
walker.room_water() wades a SHALLOW room, never swims it) is measured on the shipped land at its middle and at the four spots a body
stepping in stands on (walker.player_spot(): PLAYER_INSET from the middle toward each side, at the room's scale). The water there is the shipped sheet
(water_sheet.bin) over the drawn land (height_fine.bin). A room whose deepest spot is over WADE_MOST is a figure in water over its knees.

    python3 tools/walk_depth.py [world folder]       the count and the deepest rooms (a report)

tests/test_walk_depth_ratchet.py holds the count to a ceiling that may only fall (bake/wade.py walked_beds() takes it to the pier, 110713).
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake import paths as store_paths  # noqa: E402
from bake.wade import PLAYER_INSET  # noqa: E402,F401  (walker.gd's, one home)

ROOT = store_paths.ROOT

SWUM = ('WATER', 'RAPIDS', 'UNDERWATER')
from bake.grid import CELL_UNITS as CELL  # noqa: E402  (FIX.800: the one home; units a map cell)
WADE_MOST = 0.8             # units: SHALLOW's channel depth (bake/planes_faces.CHANNEL, 0.7) and a hair for the float16 land


def deep_rooms(world=None, map_path=None):
    """[(deepest water over the drawn land at the room's spots, room id, terrain, name)] of every walked room the land holds whose deepest
    spot is over WADE_MOST, deepest first."""
    from bake import closed_sides, pandora_match, paths
    from bake import water_verdict as wv
    world = world or os.path.join(ROOT, 'data', 'world')
    w = wv.load(world)
    land, box = np.asarray(w['land'], np.float32), w['box']
    sheet = np.asarray(wv.sheet_grid(w['labels'], w['doc']), np.float32)
    rooms = w['heights']['rooms']
    mm = pandora_match.load_mmapper(map_path or paths.map_path())
    out = []
    for rid, (east, north, sx, sz, _xs, _ys) in closed_sides.blocks_of(rooms, box).items():
        room = mm.get(int(rid)) or {}
        if room.get('terrain') in SWUM or (rooms[rid] or {}).get('under_water'):
            continue
        spots = [(east, north)] + [(east + dx * PLAYER_INSET * sx / CELL, north + dy * PLAYER_INSET * sz / CELL)
                                   for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        depths = []
        for e, n in spots:
            fx = int(round((e - box['west'] + 0.5) * 8 - 0.5))
            fy = int(round((box['north'] + 0.5 - n) * 8 - 0.5))
            if 0 <= fy < land.shape[0] and 0 <= fx < land.shape[1] and np.isfinite(sheet[fy, fx]):
                depths.append(float(sheet[fy, fx]) - float(land[fy, fx]))
        if depths and max(depths) > WADE_MOST:
            out.append((round(max(depths), 2), rid, room.get('terrain'), room.get('name')))
    return sorted(out, reverse=True)


def main(argv):
    rows = deep_rooms(argv[1] if len(argv) > 1 else None)
    print(json.dumps({'rooms_over_wading_depth': len(rows)}))
    for row in rows[:40]:
        print(*row)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
