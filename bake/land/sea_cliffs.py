"""The sea cliffs (FIX.597, FIX.617 item 5; the user, 2026-10-04: "Yes, cliff face to the water"; ADR 0003: the land itself is the cliff).

A room whose side the layers call a sea cliff (side_kinds sea_edge with `cliff`, bake/side_plan/side_hand.py sea_cliffs()) is drawn by the client's
SeaCliffs face from its floor down into the water. Two bake rules make that face a cliff, not a pale line on a beach (the solve had the Grey
Havens' cliff path 255/256 1.6 over the gulf, and the lake's inset left a strip of sand under the side):
- rows(): the story's solve (bake/land/story.py story_enforce()) stands the cliff's room at least SEA_CLIFF_LEAST (SEA_CLIFF_LOW where its words
  say a low cliff) over the room of water across that side, and over the sea's level;
- feet(), foot_water(): the water stage (bake/water/water_bake.py water_reaches()) runs the water of the room across to within CLIFF_FOOT units
  (CLIFF_FOOT_NOISE more by a noise, never on the cell's line) of its side under the cliff, where the face juts out over it and goes on under."""
from __future__ import annotations

import collections
import re

import numpy as np

from bake.land.water_rules import WATER_GAP
from bake.water.rect_faces import faces_across
from bake.shared.common import WATERY
from bake.shared import vocab

SEA_CLIFF_LEAST = 5.0
SEA_CLIFF_LOW = 3.0
SEA_CLIFF_LOW_WORDS = re.compile(r"\blow (?:sea )?cliffs?\b", re.I)
OFFSETS = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
OPPOSITE = vocab.opposite(4)    # directions.json, no copy here
CLIFF_FOOT = 1.0
CLIFF_FOOT_NOISE = 1.5


def _order(cliff):
    return (int(cliff[0]) if str(cliff[0]).isdigit() else 0, cliff[1])


def rows(cliffs, rooms, base, sea_level):
    """The story's solve's inequalities (cliff room, water across, need) of every sea cliff `cliffs` ({(room id, side name)}) whose room and
    the room of water across its side (storey 0, the next cell) stand in `base`: the need is the cliff's height over the water, and more
    where the water stands under the sea's level (the water stage stands the sea's rooms at it)."""
    at = collections.defaultdict(list)
    for i, r in rooms.items():
        if r["z"] == 0 and r["terrain"] in WATERY and i in base:
            at[(r["x"], r["y"])].append(i)
    out = []
    for rid, side in sorted(cliffs, key=_order):
        room = rooms.get(rid)
        if room is None or rid not in base or room["z"] != 0 or side not in OFFSETS:
            continue
        dx, dy = OFFSETS[side]
        least = SEA_CLIFF_LOW if SEA_CLIFF_LOW_WORDS.search(room.get("desc") or "") else SEA_CLIFF_LEAST
        out.extend((rid, j, least + max(0.0, sea_level - base[j])) for j in at.get((room["x"] + dx, room["y"] + dy), ()))
    return out


def story_rows(solve, rooms, base):
    """rows() of the solve's `sea_cliffs` ((cliffs, sea level), world_bake.py), kept in solve["sea_cliff_rows"] for the report."""
    cliffs, sea_level = solve.get("sea_cliffs") or ((), 0.0)
    solve["sea_cliff_rows"] = rows(cliffs, rooms, base, sea_level)
    return solve["sea_cliff_rows"]


def feet(C, rooms, reach_of, box, fine):
    """The sides of the rooms of water (`rooms`, plated, in `reach_of`) at a sea cliff's foot (C.sea_cliffs: {(cliff room, side)}):
    [{room, side, reach, rect, cliff, bbox}], the room of water's own side that faces the cliff, in the cliffs' order."""
    from bake.side_plan import open_sides as OS
    out = []
    for rid, side in sorted(getattr(C, "sea_cliffs", None) or (), key=_order):
        cliff = C.rooms.get(rid)
        if cliff is None or "rect" not in cliff or side not in OPPOSITE:
            continue
        for wid in sorted(rooms, key=int):
            if wid in reach_of and faces_across(tuple(cliff["rect"]), side, tuple(rooms[wid]["rect"]), WATER_GAP):
                rect = tuple(rooms[wid]["rect"])
                out.append({"room": wid, "side": OPPOSITE[side], "reach": reach_of[wid], "rect": rect, "cliff": rid,
                            "bbox": OS.side_bbox(rect, OPPOSITE[side], box, fine, 2.0)})
    return out


def foot_water(zones, win, box, fine, sdw, kw, corew, stats):
    """The water of each foot of `zones` (feet()) in the window `win` (y0, y1, x0, x1): the room's water from its middle to CLIFF_FOOT (and the
    noise) short of the side, within its own rect. Returns (sdw, kw, corew), the water's signed distance, reach and core, changed."""
    from bake.side_plan import open_sides as OS
    from bake.mountain.field import value_noise
    y0, y1, x0, x1 = win
    here = [z for z in zones if z["bbox"][2] >= x0 and z["bbox"][0] < x1 and z["bbox"][3] >= y0 and z["bbox"][1] < y1]
    if not here:
        return sdw, kw, corew
    J, I = np.meshgrid(np.arange(y0, y1), np.arange(x0, x1), indexing="ij")
    short = -(CLIFF_FOOT + CLIFF_FOOT_NOISE * value_noise(I / 3.7 + 41.9, J / 3.7 + 13.3)).astype(np.float32)
    for z in here:
        fz = OS.zone_field(I, J, z["rect"], z["side"], box, fine, short).astype(np.float32)
        take = fz < np.minimum(sdw, 0.0)
        sdw, kw = np.where(take, fz, sdw), np.where(take, z["reach"], kw)
        corew = corew | (take & (fz < -1.0))
        stats["cliff_foot_points"] += int(take.sum())
    return sdw, kw, corew
