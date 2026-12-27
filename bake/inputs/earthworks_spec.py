"""The `earthworks` a hand states on a space (data/overlays/layout_hand.json `spaces`): the bake's one reader of them. The town's
own land digs them (bake/side_pieces/frame_earthworks.py) and its picture from outside takes its dike's sides from the same line
(bake/sockets/socket_bed.py). A line is cells of the space's frame, x east and y north, a cell's middle at its number."""
from __future__ import annotations

import json
import os
from itertools import pairwise

from bake.inputs import ditch_spec
from bake.shared import hand_layer_files, keys, mapxml

OPEN = 0
SIDE_SHARE = 0.25
SIDES = ("west", "south", "east", "north")


def read(overlays_dir=hand_layer_files.OVERLAYS):
    """{space: its earthworks} of the hand's layout, {} without the file."""
    path = os.path.join(overlays_dir, hand_layer_files.LAYERS["layout"][0])
    try:
        with open(path, encoding="utf-8") as handle:
            spaces = json.load(handle).get("spaces") or {}
    except FileNotFoundError:
        return {}
    return {str(space): entry["earthworks"] for space, entry in spaces.items() if isinstance(entry, dict) and entry.get("earthworks")}


def dikes(overlays_dir=hand_layer_files.OVERLAYS):
    """read() of the towns whose work is a fosse alone. One that states a `bank` too (Caras Galadhon) is one wall and ditch together, and the
    town's land raises no bank."""
    return {space: works for space, works in read(overlays_dir).items() if works.get("fosse") and not works.get("bank")}


def on_map(map_path, overlays_dir=hand_layer_files.OVERLAYS):
    """dikes() with every span as its room's id on the map; a span no room answers to is refused (ValueError)."""
    stated = dikes(overlays_dir)
    if not stated:
        return {}
    id_of = keys.room_index({room.id: {"server": room.server} for room in mapxml.rooms_of(map_path)})
    lost = sorted("%s %s" % (space, key) for space, works in stated.items() for key in works.get("spans", ()) if key not in id_of)
    if lost:
        raise ValueError("earthworks span no room of the map: %s" % ", ".join(lost))
    return {space: dict(works, spans=[id_of[key] for key in works.get("spans", ())]) for space, works in stated.items()}


def dike_sides(works):
    """The sides of the town its fosse closes: those its stretches face, the town being inside the line, over SIDE_SHARE of the town's own
    length on that side."""
    line = [(float(x), float(y)) for x, y in (works.get("fosse") or {}).get("line") or []]
    if len(line) < 3:
        return []
    round_way = 1.0 if sum(ax * by - bx * ay for (ax, ay), (bx, by) in zip(line, line[1:] + line[:1], strict=False)) > 0.0 else -1.0
    wide, deep = (max(p[k] for p in line) - min(p[k] for p in line) for k in (0, 1))
    faced = dict.fromkeys(SIDES, 0.0)
    for (ax, ay), (bx, by) in pairwise(line):
        east, north = (by - ay) * round_way, (ax - bx) * round_way
        if abs(east) > abs(north):
            faced["east" if east > 0.0 else "west"] += abs(east) / deep
        elif north:
            faced["north" if north > 0.0 else "south"] += abs(north) / wide
    return [side for side in SIDES if faced[side] >= SIDE_SHARE]


def outside_ditch(row, works):
    """A hand gem row's `ditch` as the bake digs it before the town's picture: its own `side`, else the sides of the dike `works` ({space: its
    earthworks}) states for the row's space, turned into the gem's frame. None where neither names one."""
    ditch = dict(row["ditch"])
    if not ditch_spec.ditch_sides(ditch):
        turn = row.get("turn") or 0.0
        if not isinstance(turn, (int, float)):
            return None
        own = {round(bearing) % 360: side for side, bearing in ditch_spec.BEARING.items()}
        sides = [own.get(round(ditch_spec.BEARING[side] - turn) % 360) for side in dike_sides(works.get(str(row.get("space"))) or {})]
        if not sides or None in sides:
            return None
        ditch["side"] = sides
    return ditch
