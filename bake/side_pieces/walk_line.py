from __future__ import annotations

from bake.coarse_plan import plan_world as pw
from bake.shared import grid, relief_height
from bake.side_pieces import frame_hill
from bake.side_plan import side_stand

SIDES = ("west", "north", "east", "south")


def height_at(room, relief, side, point):
    if len(relief) <= relief_height.LIFT_AT:
        return float(room["floor"])
    x0, y0, x1, y1 = pw.drawn_rect(room)
    along = (point[0] - (x0 + x1) / 2.0) / (x1 - x0) if side in ("north", "south") else ((y0 + y1) / 2.0 - point[1]) / (y1 - y0)
    return float(room["floor"]) + relief_height.side_lift(relief, relief_height.LIFT_AT, SIDES.index(side), along * grid.CELL_UNITS)


def floor_at(world, rid, side, point):
    slope = world.get("slope")
    if slope and slope[0].holds(rid):
        return frame_hill.floor_at(slope[0], rid, point, slope[1])
    return height_at(world["rooms"][rid], world["reliefs"].get(rid) or (), side, point)


def crossing(world, e):
    rooms, reliefs = world["rooms"], world.get("reliefs")
    stretch = None if reliefs is None else pw.stretch_of(rooms, e)
    if not stretch:
        return None
    (px, py), (qx, qy) = stretch
    middle = ((px + qx) / 2.0, (py + qy) / 2.0)
    met = [floor_at(world, e[f], e["dir_" + f], middle) for f in ("a", "b") if e.get(f) in rooms and e.get("dir_" + f) in SIDES]
    if not met or max(met) - min(met) > side_stand.FLOOR_AGREE + 1e-3:
        return None
    return {"height": max(met), "joined": len(met) == 2}
