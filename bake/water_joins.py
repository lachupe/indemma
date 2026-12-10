"""The water stage's two joining rules, in the bake library (ARCH.11 S4: moved from bake/water_bake.py, which imports them back):
real_fall() (whether a step between two reaches is a named fall) and water_links() (the rooms of water side by side, and the joins under
the bridges). The planes stage (bake/planes_faces.py) and the water stage both ask them."""
from __future__ import annotations

import collections
import math
import re

import numpy as np

from bake import water_verdict
from bake.shared.grid import side_touch
from bake.surface_plates import RectIndex

def gap_touch(ra, rb):
    """Two rooms of water joined by a way, a little apart along a side (WATER_GAP): one water (FIX.271). The one owner of the rule: the water
    stage's water_links() and the planes stage's channel (planes_faces.carve_and_fill()) both ask it."""
    return side_touch(ra, rb, water_verdict.WATER_GAP)


FALL_NAMES = re.compile(r"\b(water)?falls?\b|\bcascades?\b|\bcataracts?\b", re.I)


def real_fall(upper, lower, rooms, hand_pairs=()):
    """Whether the step from a reach of the rooms `upper` to one of the rooms `lower` (ids; `rooms` their records) is a real fall, which parts
    the water's sheet there (water_model.is_fall() reads water.json `named`; water_verdict.sheet_beds()): a hand's fall between two of the rooms
    (`hand_pairs`, frozensets of two ids), a room whose name says falls, cascade or cataract (FALL_NAMES, "a real fall only where named",
    review 2026-10-18 E28), or two reaches of water no exit joins (their rooms in no one water body, surface_io.water_bodies(): FIX.267). Every
    other step is the river running down its bed, one sheet sloping over it. The surface's reaches (documents()), the planes tiles'
    (planes_faces.carve_and_fill()) and the steps between the tiles (planes_faces_stage.join_tiles()) all ask this."""
    upper, lower = [str(q) for q in upper], [str(q) for q in lower]
    if any(frozenset((a, b)) in hand_pairs for a in upper for b in lower):
        return True
    if any(FALL_NAMES.search(str((rooms.get(q) or {}).get("name", ""))) for q in upper + lower):
        return True
    above = {(rooms.get(q) or {}).get("water_body") for q in upper} - {None}
    below = {(rooms.get(q) or {}).get("water_body") for q in lower} - {None}
    return bool(above) and bool(below) and not (above & below)


def water_links(rooms, bridges):
    """The rooms of water side by side ({id: {rect, cx, cy}}) and the joins under the bridges ({id: {rect, cx, cy}}): (links, bridge_links
    {link: bridge}, bridge_nodes {bridge: [rooms]}). Under a bridge the river runs on: rooms of water on opposite sides of a bridge's cell
    (else on two of its sides) are joined through it (184 Old Sturdy Bridge between 284 and 285, the river's own room under the deck placed off
    the grid), a room of water BRIDGE_GAP off the bridge's side still beside it (FIX.271: A Bridge over the Tributary 875, its rooms of water
    104453 and 104347 each 5 units off its cell; the user: "the river actually does connect under the bridge ... So we just need a river
    connection under the bridge"); with no water across the deck the river's line runs under its middle to the rooms of water beside it (or
    on its diagonals). `links` is a list sorted by the two rooms' ids (as numbers): its order never follows the hash seed (FEAT.517 water:
    a set's order set each river room's meander side, so two runs of one map differed over the whole map)."""
    index = RectIndex(rooms)
    links = set()
    for i in sorted(rooms, key=int):
        r = rooms[i]
        for j in index.near(r["cx"], r["cy"], 1):
            if j != i and side_touch(r["rect"], rooms[j]["rect"]):
                links.add(tuple(sorted((i, j), key=int)))
        # rooms of water joined by a way that lie a little apart (WATER_GAP) are one water too (FIX.271, the user at the Lhun by Iron
        # Bridge 238: "Strange steps in the water": 104396 and 104397, two units apart, were two reaches meeting at levels 1.3 apart)
        for direction, targets, _flags in r.get("exits") or ():
            if direction not in ("north", "east", "south", "west"):
                continue
            for j in targets:
                j = str(j)
                if j != i and j in rooms and gap_touch(r["rect"], rooms[j]["rect"]):
                    links.add(tuple(sorted((i, j), key=int)))
    bridge_nodes = {}
    bridge_links = {}
    for bid in sorted(bridges, key=int):
        br = bridges[bid]
        sides = collections.defaultdict(list)
        for j in index.near(br["cx"], br["cy"], 1):
            if side_touch(br["rect"], rooms[j]["rect"], water_verdict.BRIDGE_GAP):
                dx, dy = rooms[j]["cx"] - br["cx"], rooms[j]["cy"] - br["cy"]
                sides[("e" if dx > 0 else "w") if abs(dx) >= abs(dy) else ("n" if dy > 0 else "s")].append(j)
        pairs = [(sides[u], sides[v]) for u, v in (("w", "e"), ("s", "n")) if sides.get(u) and sides.get(v)]
        if not pairs:
            near = [j for js_ in sides.values() for j in js_] or [j for j in index.near(br["cx"], br["cy"], 1)
                                                                 if abs(abs(rooms[j]["cx"] - br["cx"]) - 1) < 0.3 and abs(abs(rooms[j]["cy"] - br["cy"]) - 1) < 0.3]
            if near:
                bridge_nodes[bid] = sorted(set(near), key=int)
        for us, vs in pairs:
            a = min(us, key=lambda q: math.hypot(rooms[q]["cx"] - br["cx"], rooms[q]["cy"] - br["cy"]))
            b = min(vs, key=lambda q: math.hypot(rooms[q]["cx"] - br["cx"], rooms[q]["cy"] - br["cy"]))
            if a != b:
                links.add(tuple(sorted((a, b), key=int)))
                bridge_links[tuple(sorted((a, b), key=int))] = bid
    return sorted(links, key=lambda ab: (int(ab[0]), int(ab[1]))), bridge_links, bridge_nodes


def fall_links(falls, levels):
    """The falls ({top, foot}, bake/land/water_falls.py: the hand's readings and the registry's facts) between two rooms of water of `levels`
    ({room: level}) as links (top, foot): the planes stage runs a channel along each, top to foot, as along a compass exit, so that the two
    waters meet at a lip (a step real_fall() names) where their only way is up or down (the Bruinen's 15666 to 15667, the Glanduin's 12354
    to 12353, the Dimrill Stair's 16476 to 16477). Along it, and along a compass exit's channel between a fall's rooms, the level is the top's
    to the middle and the foot's past it; lip_banks() raises the land beside the top's water at the lip."""
    return [(str(f["top"]), str(f["foot"])) for f in falls if str(f["top"]) in levels and str(f["foot"]) in levels]


## How far (points) from a fall's foot water the land beside its top's water is raised over the top (lip_banks()).
LIP_REACH = 4


def _grow(mask, points):
    """`mask` grown by `points` points to its 8 neighbours each time."""
    out = mask.copy()
    for _ in range(points):
        p = np.pad(out, 1)
        out = out | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:] | p[:-2, :-2] | p[:-2, 2:] | p[2:, :-2] | p[2:, 2:]
    return out


def lip_banks(land, label, levels, keep, pairs, over):
    """The land beside a fall's lip (FEAT.137 P3): every dry point (not in `keep`) 8-adjacent to the top's water and within LIP_REACH points of
    the foot's, but not beside the foot's water itself (the face, which the step draws), stands `over` over the top's level: the water above
    a fall never lies over its bank at the lip (R2: the Glanduin's 12353 and the Bruinen's 15667 had their banks there 1.9 and 4.1 under it).
    `label` the reach of each point (index + 1 into `levels`, `levels`[0] unused), `pairs` [(top index, foot index)] (None: not in the
    window). Returns the land, raised only."""
    for kt, kf in pairs:
        if kt is None or kf is None:
            continue
        top, foot = label == kt + 1, label == kf + 1
        if not top.any() or not foot.any():
            continue
        ring = _grow(top, 1) & ~_grow(foot, 1) & _grow(foot, LIP_REACH) & ~keep
        land = np.where(ring, np.maximum(land, float(levels[kt + 1]) + over), land)
    return land
