"""The ground a great hall of a cave gives the things in it: the closed line of its rock on the plan (data/cave_shell_pilot.json `isles` row
`outline`, corners [east, north, radius] from the south-west corner of its rooms), which bake/cave_shell/isles.py digs the hall by, and the
same line about the middle of each of its rooms where the hand (data/overlays/layout_hand.json) lays them. Units, x east and y north."""
from __future__ import annotations

import os
from typing import NamedTuple

import numpy as np

from bake.shared import code_ran, mapxml, overlay_defaults, paths
from bake.shared.grid import CELL_UNITS as CELL
from bake.shared.keys import room_key

ON_EDGE = 1e-3
ARC_STEP = 1.0
PILOT = "data/cave_shell_pilot.json"


class Ground(NamedTuple):
    line: tuple
    isles: tuple


def rounded(name, corners):
    """The closed line [(x, y)] round `corners` [(x, y, radius)], each corner an arc of its radius."""
    held = []
    for i, (x, y, radius) in enumerate(corners):
        here = np.array((x, y))
        back, on = np.array(corners[i - 1][:2]) - here, np.array(corners[(i + 1) % len(corners)][:2]) - here
        u, v = back / np.hypot(*back), on / np.hypot(*on)
        half = float(np.arccos(np.clip(u @ v, -1.0, 1.0))) / 2.0
        tangent = radius / np.tan(half)
        middle = here + (u + v) / np.linalg.norm(u + v) * (radius / np.sin(half))
        held.append((here, u, v, float(tangent), middle, radius))
    line = []
    for i, (here, u, v, tangent, middle, radius) in enumerate(held):
        after = held[(i + 1) % len(held)]
        if tangent + after[3] > np.hypot(*(after[0] - here)) + ON_EDGE:
            raise ValueError("isles %s: the corners %d and %d of its outline are rounded past each other" % (name, i, (i + 1) % len(held)))
        a, b = here + u * tangent - middle, here + v * tangent - middle
        start = np.arctan2(a[1], a[0])
        turn = (np.arctan2(b[1], b[0]) - start + np.pi) % (2.0 * np.pi) - np.pi
        for angle in start + turn * np.linspace(0.0, 1.0, max(2, int(np.ceil(abs(turn) * radius / ARC_STEP)) + 1)):
            line.append((float(middle[0] + radius * np.cos(angle)), float(middle[1] + radius * np.sin(angle))))
    return tuple(line)


def laid(name, row, box):
    """The line of hall `name` told by `row`, its rooms and isles filling the rectangle `box`."""
    return rounded(name, [(box[0] + float(east), box[1] + float(north), float(radius)) for east, north, radius in row["outline"]])


def within(line, x, y):
    """Units each of the plan points lies inside the closed line `line` [(x, y)], negative outside it."""
    a, b = np.array(line).T[:, :, None], np.roll(np.array(line), -1, axis=0).T[:, :, None]
    p, way = np.array((x, y))[:, None, :], b - a
    along = np.clip(((p - a) * way).sum(axis=0) / np.maximum((way * way).sum(axis=0), ON_EDGE * ON_EDGE), 0.0, 1.0)
    off = np.sqrt((((p - a) - along * way) ** 2).sum(axis=0)).min(axis=0)
    spans = (a[1] > p[1]) != (b[1] > p[1])
    crossed = spans & (p[0] < a[0] + (p[1] - a[1]) * way[0] / np.where(way[1] == 0.0, 1.0, way[1]))
    return np.where(crossed.sum(axis=0) % 2 == 1, off, -off)


def stands(ground, east, north):
    """Whether a thing at [east, north] stands on the hall's own floor: inside its rock, in none of its isles."""
    if any(west < east < right and south < north < top for west, south, right, top in ground.isles):
        return False
    return bool(within(ground.line, [east], [north])[0] > 0.0)


def grounds(told, rects):
    """{room id: its hall's Ground about the room's own middle} for the halls `told` whose every room and isle has its rectangle in `rects`."""
    out = {}
    for name, row in told.items():
        rooms, isles = [str(k) for k in row["rooms"]], [str(k) for k in row["isles"]]
        if any(k not in rects for k in rooms + isles):
            continue
        every = np.array([rects[k] for k in rooms + isles])
        line = laid(name, row, (*every[:, :2].min(axis=0), *every[:, 2:].max(axis=0)))
        for key in rooms:
            x0, y0, x1, y1 = rects[key]
            x, y = (x0 + x1) / 2.0, (y0 + y1) / 2.0
            out[key] = Ground(tuple((px - x, py - y) for px, py in line),
                              tuple((a - x, b - y, c - x, d - y) for a, b, c, d in (rects[k] for k in isles)))
    return out


@code_ran.memo()
def of_hand(project, map_path):
    """{overlay room key: Ground} of the halls as the hand lays them over the map at `map_path`."""
    told = paths.read_json(os.path.join(project, PILOT)).get("isles", {})
    if not told:
        return {}
    layout = paths.read_json(os.path.join(project, overlay_defaults.HAND))["rooms"]
    wanted = {str(k) for row in told.values() for k in (*row["rooms"], *row["isles"])}
    named = {str(r.id): room_key(r.id, r.server) for r in mapxml.rooms_of(map_path) if str(r.id) in wanted}
    rects = {}
    for key, name in named.items():
        entry = layout.get(name, {})
        if "at" in entry.get("local", {}):
            (x, y, _storey), (wide, deep) = entry["local"]["at"], entry.get("size", {}).get("cells", (1.0, 1.0))
            rects[key] = ((x - wide / 2.0) * CELL, (y - deep / 2.0) * CELL, (x + wide / 2.0) * CELL, (y + deep / 2.0) * CELL)
    return {named[key]: ground for key, ground in grounds(told, rects).items()}
