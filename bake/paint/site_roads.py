"""The roads that run into a site drawn beside its rooms (a gem's bed, `away`): which they are and where each ends, for the paint and the cover."""
from __future__ import annotations

import math

import numpy as np

from bake.inputs import ditch_spec
from bake.shared import exit_rule
from bake.shared.ctx import pt_of
from bake.shared.grid import FINE
from bake.sockets import socket_bed, socket_fit

CELL = socket_fit.CELL


def proven(socket, row, room, entry, side):
    """Whether the site says where its opening for `room` lies: a gate of its enclosure, the exit entry's own `at`, or a door measured on its model."""
    if any(str(g["room"]) == room for g in (row.get("enclosure") or {}).get("gates") or ()):
        return True
    at = entry.get("at")
    return (isinstance(at, (int, float)) and not isinstance(at, bool)) or socket_bed.measured_at(socket, side) is not None


def face_of(row, side):
    """How far from its middle, in units along `side` of its own frame, a laid site's outer line stands: its enclosure's line, else its model's edge."""
    lines = (row.get("enclosure") or {}).get("lines") or {}
    face = lines.get(side, float(row["size"][0 if side in ("east", "west") else 1]) / 2.0)
    return float(face) * float(row.get("scale") or 1.0)


def outer_lip(row, side, across, half_width):
    """How far from a laid site's middle its ditch's outer lip lies on `side`, where a road of `half_width` units comes in `across` units along that side:
    where the drawn land starts down, one point of the fine grid out from the last point the ditch digs (socket_fit.ring_lines() is the inner lip). None
    where no ditch runs before the road."""
    left, top = int(math.floor(row["centre"][0])), int(math.floor(row["centre"][1]))
    reach = int(math.ceil(math.hypot(*(float(v) for v in row["half"])) / CELL)) + 1
    points = (2 * reach + 2) * FINE
    ex, ey = socket_fit.own_axes(row, *np.mgrid[0:points, 0:points], left - reach, top + reach + 1, FINE)
    held = socket_fit.held_part(row, ex, ey, *(float(v) - socket_fit.BED_HOLD_MARGIN for v in row["half"]))
    along = ey if side in ("east", "west") else ex
    dug = held & socket_fit.ditch_part(row, ex, ey) & (np.abs(along - across) <= half_width)
    dug &= socket_fit.open_along(side, ex, ey) > 0.0
    if not dug.any():
        return None
    turn = math.radians(float(row.get("turn") or 0.0))
    return float(socket_fit.open_along(side, ex, ey)[dug].max()) + CELL / FINE * (abs(math.cos(turn)) + abs(math.sin(turn)))


def entrance(row, approach, half_width):
    """The point (cells) where a road of `half_width` units ends at a laid site: in the opening of its outer line, or, where its ditch runs whole
    under a bridge, with its round end half over the ditch's outer lip: still wider than the bridge there, and short of the first point that is dug."""
    side, (nx, ny), (x, y) = approach["side"], approach["out"], approach["at"]
    turn = math.radians(float(row.get("turn") or 0.0))
    dx, dy = (x - row["centre"][0]) * CELL, (y - row["centre"][1]) * CELL
    across = (-math.sin(turn) * dx + math.cos(turn) * dy) if side in ("east", "west") else (math.cos(turn) * dx + math.sin(turn) * dy)
    lip = outer_lip(row, side, across, half_width)
    half = float(row["half"][0 if side in ("east", "west") else 1])
    out = lip + half_width / 2.0 - half if lip is not None else -max(half - face_of(row, side), 0.0)
    return x + nx * out / CELL, y + ny * out / CELL


def roads_into(sockets, rows, rooms, half_of):
    """{frozenset({bed, room}): {"bed", "room", "way", "at", "out", "cell", "town"}} of every ROAD exit (or one the site's row says is a road,
    its exit entry's `road`) that is not HIDDEN from a room of the land (`rooms`) into a laid site beside it whose entrance is proven. `half_of` {"road", "trail"}: a way's half width."""
    laid = {row["id"]: row for row in rows if row.get("laid") and row.get("bed")}
    out = {}
    for socket in sockets:
        row = laid.get(socket["id"])
        if row is None:
            continue
        for entry in socket.get("exits") or ():
            rid, direction = str(entry["room"]), entry["direction"]
            room = rooms.get(rid)
            approach = next((a for a in row["approaches"] if a["room"] == rid and not a["climb"]), None)
            if room is None or approach is None or direction not in ditch_spec.BEARING or socket_fit.stays_wall(socket.get("hidden"), rid, direction):
                continue
            marked = entry.get("road") is True or any(d == direction and "ROAD" in flags for d, _targets, flags in room["exits"])
            if not marked or not any(d == direction and exit_rule.is_exit(flags) for d, _targets, flags in room["exits"]):
                continue
            if not proven(socket, row, rid, entry, approach["side"]):
                continue
            way = "road" if room["terrain"] == "ROAD" or entry.get("road") is True else "trail"
            at = entrance(row, approach, half_of[way])
            out[frozenset((row["bed"], rid))] = {"bed": row["bed"], "room": rid, "way": way,
                                                 "at": [round(v, 4) for v in at], "out": list(approach["out"]), "cell": [int(round(v)) for v in row["centre"]],
                                                 "town": bool(row.get("settlement"))}
    return out


def worn(roads):
    """world.json `surface.paint.site_roads`: what the cover reads of roads_into()'s `roads` (road_surfaces.way_cells())."""
    return [{key: road[key] for key in ("room", "cell", "town")} for road in sorted(roads.values(), key=lambda road: (int(road["room"]), int(road["bed"])))]


def ended(line, road):
    """A walk's centre line (global points, the room first) cut where it comes to the site's entrance, and ended there."""
    end = np.array(pt_of(*road["at"]), np.float64)
    out = np.array([road["out"][0], -road["out"][1]], np.float64)
    before = (line - end) @ out > 1e-6
    stop = int(np.argmin(before)) if not before.all() else len(line)
    return np.concatenate([line[:max(stop, 1)], end[None]])
