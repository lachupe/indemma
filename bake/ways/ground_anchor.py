"""A room's end of its ground way (GroundWays.anchor_for, WayRules.ground_support, WayShape.local_points, walked, ground_route): where it
stands in the room, which way it faces, whether this room draws it, what holds it up (a deck's side, the land's face) and the route
walked over it from this room."""
from __future__ import annotations

import math

from bake.shared import way_shape as ws
from bake.shared.way_shape import fposmod, snapped
from bake.shared import vec32 as v
from bake.ways import hill_lane
from bake.ways.ground_ends import CELL, rect
from bake.ways.way_records import Packed

KIND_OF = {"path": "slope", "steps": "stairs", "ladder": "ladder", "rope": "rope_ladder", "arrow": "slope", "model": "stairs",
           "ledge": "slope", "lane": "slope"}
DEGREES = 180.0 / math.pi
HALF = CELL / 2


def middle_of(laid, rid):
    return v.center(rect(laid, rid))


def local_points(laid, rid, points):
    middle = middle_of(laid, rid)
    base = v.v3(middle[0] * CELL, laid.stand_height(rid), -middle[1] * CELL)
    return [v.sub(p, base) for p in points]


def walked(way):
    section = list(way["profile"])
    legs = way.get("legs") or []
    if len(legs) != 2:
        return section
    route = list(legs[0]) + list(way["course"][1:-1]) + list(reversed(legs[1]))
    if section[int(way["face"][0])][1] > section[int(way["face"][1])][1]:
        route.reverse()
    return route


def ground_route(laid, rid, way):
    dims = laid.dims_of(rid)
    points = [(p[0] / dims[0], p[1], p[2] / dims[1]) for p in local_points(laid, rid, walked(way))]
    if str(way["lo"]) == rid:
        points.reverse()
    return Packed(points)


def anchor_for(laid, rid, way):
    mine = str(way["lo"]) == rid
    here, there = (way["a"], way["b"]) if mine else (way["b"], way["a"])
    middle, dims = middle_of(laid, rid), laid.dims_of(rid)
    east = (here[0] - middle[0] * CELL) / dims[0]
    north = (-here[2] - middle[1] * CELL) / dims[1]
    bearing = fposmod(math.atan2(there[0] - here[0], -(there[2] - here[2])) * DEGREES, 360.0)
    if "deck_ladder" in way:
        out = way["deck_ladder"]["out"]
        bearing = fposmod(math.atan2(-out[0], out[2]) * DEGREES, 360.0)
    piece = str(way["piece"])
    drawn = str(way["builder"]) == rid
    kept = {"lane_kept": lane_kept(laid, rid, way)} if piece == hill_lane.PIECE else {}
    return {**kept, "at": [snapped(east, 0.01), snapped(north, 0.01), snapped(here[1] - laid.stand_height(rid), 0.01)],
            "facing": snapped(bearing, 0.1), "size": [ws.number("width"), 2.0], "way": KIND_OF[piece], "ground_way": way,
            "to": str(way["hi"] if mine else way["lo"]), "drawn_here": drawn and piece != "arrow",
            "facing_way": "arrow" if piece == "arrow" or not drawn else "ground",
            "reach": snapped(max(abs(float(way["rise"])), 0.3), 0.01), "ground_route": ground_route(laid, rid, way)}


def lane_kept(laid, rid, way):
    (east, north), dims, kept = middle_of(laid, rid), laid.dims_of(rid), []
    margin = ws.number("way_kept")
    for corners in hill_lane.floors(way):
        xs, zs = [x - east * CELL for x, _ in corners], [z + north * CELL for _, z in corners]
        west, near = (min(xs) - margin) / dims[0], (min(zs) - margin) / dims[1]
        wide, deep = (max(xs) + margin) / dims[0] - west, (max(zs) + margin) / dims[1] - near
        if west < HALF and west + wide > -HALF and near < HALF and near + deep > -HALF:
            kept.append([snapped(value, 0.001) for value in (west, near, wide, deep)])
    return kept


def _plain(p):
    return [snapped(p[0], 0.01), snapped(-p[2], 0.01), snapped(p[1], 0.01)]


def ground_support(laid, rid, way):
    if not way:
        return {}
    middle = v.mul(middle_of(laid, rid), CELL)
    piece = str(way.get("piece", ""))
    a, b = way["a"], way["b"]
    if "deck_ladder" in way or piece == "rope":
        head = a if a[1] >= b[1] else b
        out = way["deck_ladder"]["out"] if "deck_ladder" in way else (0.0, 0.0, 0.0)
        found = {"kind": "deck", "at": [snapped(head[0] - middle[0], 0.01), snapped(-head[2] - middle[1], 0.01)],
                 "normal": [snapped(out[0], 0.01), snapped(-out[2], 0.01)]}
        if "deck_ladder" in way:
            ladder = way["deck_ladder"]
            found["pier"] = bool(ladder["pier"])
            found["line"] = [_plain(head), _plain(ladder.get("base", ladder["foot"]))]
            deck_middle = v.mul(middle_of(laid, str(ladder["deck"])), CELL)
            found["deck"] = [snapped(deck_middle[0], 0.01), snapped(deck_middle[1], 0.01)]
        return found
    if piece == "ladder":
        stages = way.get("stages") or []
        foot = a if a[1] <= b[1] else b
        top = b if foot == a else a
        if stages:
            foot, top = stages[0][0], stages[0][1]
        away = v.v2(foot[0] - top[0], -(foot[2] - top[2]))
        away = v.normalized(away) if v.length(away) > 0.01 else (0.0, 0.0)
        return {"kind": "face", "at": [snapped(foot[0] - middle[0], 0.01), snapped(-foot[2] - middle[1], 0.01)],
                "normal": [snapped(away[0], 0.01), snapped(away[1], 0.01)], "of": "land"}
    return {}
