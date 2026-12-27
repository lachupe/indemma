from __future__ import annotations

from bake.coarse_plan import plan_world as pw
from bake.shared import grid, relief_height
from bake.side_plan import side_stand

SIDES = ("west", "north", "east", "south")


def height_at(room, relief, side, point):
    if len(relief) <= relief_height.LIFT_AT:
        return float(room["floor"])
    x0, y0, x1, y1 = pw.drawn_rect(room)
    if side in ("north", "south"):
        along = (point[0] - (x0 + x1) / 2.0) / (x1 - x0)
    else:
        along = ((y0 + y1) / 2.0 - point[1]) / (y1 - y0)
    return float(room["floor"]) + relief_height.side_lift(relief, relief_height.LIFT_AT, SIDES.index(side), along * grid.CELL_UNITS)


def crossing(world, e):
    rooms, reliefs = world["rooms"], world.get("reliefs")
    stretch = None if reliefs is None else pw.stretch_of(rooms, e)
    if not stretch:
        return None
    (px, py), (qx, qy) = stretch
    middle = ((px + qx) / 2.0, (py + qy) / 2.0)
    met = [height_at(rooms[e[f]], reliefs.get(e[f]) or (), e["dir_" + f], middle) for f in ("a", "b") if e.get(f) in rooms and e.get("dir_" + f) in SIDES]
    if not met or max(met) - min(met) > side_stand.FLOOR_AGREE + 1e-3:
        return None
    return {"height": max(met), "joined": len(met) == 2}
