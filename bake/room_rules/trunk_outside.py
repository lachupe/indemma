from __future__ import annotations

import math

from bake.cave_shell import tone
from bake.room_rules import model_pool
from bake.shared.grid import CELL_UNITS as CELL
from bake.shared.grid import LEVEL_HEIGHT as STOREY
from bake.shared.paths import ROOT

LYING_LOOK = "fallen_trunk"
STANDING_LOOK = "trunk"
HOLLOW = 3.0
LEVEL = ("north", "east", "south", "west")


def touch(a, b, lying):
    if lying:
        return a[2] == b[2] and max(abs(a[0] - b[0]), abs(a[1] - b[1])) <= 1
    return (a[0], a[1]) == (b[0], b[1]) and abs(a[2] - b[2]) <= 1


def run_of(trunk, rid, cells):
    run, todo = {rid}, [rid]
    while todo:
        k = todo.pop()
        for m in trunk.members:
            if m not in run and touch(cells[k], cells[m], trunk.lying):
                run.add(m)
                todo.append(m)
    return tuple(sorted(run))


def drawer_of(run, cells):
    mid = [sum(cells[m][i] for m in run) / len(run) for i in range(3)]
    return min(run, key=lambda m: sum((cells[m][i] - mid[i]) ** 2 for i in range(3)))


def lying_yaw(root, row):
    sign = float((row.get("entrance") or {}).get("root", -1.0))
    return math.atan2(sign * root[1], sign * root[0])


def opening_yaw(way):
    return math.atan2(way[0], -way[1])


def way_out(run, exits_of):
    for member in run:
        for direction in LEVEL:
            if any(t not in run for t in exits_of(member).get(direction, ())):
                return tone.PLAN[direction]
    return (0.0, -1.0)


def lying_place(trunk, run, cells, cell, row):
    ax = trunk.axis
    pts = [(cells[m][0], cells[m][1]) for m in run]
    along = [x * ax[0] + y * ax[1] for x, y in pts]
    mx, my = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
    shift = (min(along) + max(along)) / 2.0 - sum(along) / len(along)
    centre = (mx + ax[0] * shift, my + ax[1] * shift)
    length = (max(along) - min(along) + 1.0) * cell
    stretch = length / float(row["width"])
    body = float((row.get("entrance") or {}).get("body") or row["height"])
    girth = max(HOLLOW / body, stretch)
    size = [length, float(row["height"]) * girth, float(row["depth"]) * girth]
    return centre, size, lying_yaw(trunk.root or ax, row)


def standing_place(run, cells, row, exits_of):
    storeys = max(cells[m][2] for m in run) - min(cells[m][2] for m in run) + 1
    grow = max(1.0, storeys * STOREY / float(row["height"]))
    size = [float(row["width"]) * grow, float(row["height"]) * grow, float(row["depth"]) * grow]
    return (cells[run[0]][0], cells[run[0]][1]), size, opening_yaw(way_out(run, exits_of))


def outside(trunk, rid, cell_of, exits_of, scale_of=lambda rid: 1.0, recs=None, root=ROOT):
    if trunk is None or rid not in trunk.members or (trunk.lying and not trunk.axis):
        return {}
    cells = {m: tuple(cell_of(m)) for m in trunk.members}
    run = run_of(trunk, rid, cells)
    drawer = drawer_of(run, cells)
    recs = model_pool.records() if recs is None else recs
    piece = model_pool.pool_pick(model_pool.pieces_of(LYING_LOOK if trunk.lying else STANDING_LOOK, recs, root), drawer)
    if not piece:
        return {}
    row = recs[piece]
    cell = CELL * scale_of(drawer)
    if trunk.lying:
        centre, size, yaw = lying_place(trunk, run, cells, cell, row)
    else:
        centre, size, yaw = standing_place(run, cells, row, exits_of)
    here = cells[drawer]
    low = min(cells[m][2] for m in run)
    at = [(centre[0] - here[0]) * cell, (low - here[2]) * STOREY, -(centre[1] - here[1]) * cell]
    return {"piece": piece, "drawer": drawer, "rooms": list(run), "at": [round(v, 3) + 0.0 for v in at], "yaw": round(yaw, 4),
            "size": [round(v, 3) for v in size]}
