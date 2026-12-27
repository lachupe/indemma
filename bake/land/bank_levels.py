import collections
import math

from bake.water import marsh
from bake.land.water_rules import BANK_DROP_MOST, BANK_UNDER, HELD_SHORT
from bake.shared.common import WATER_TERRAINS, f16_down
from bake.shared.grid import side_touch
from bake.shared.rect_index import RectIndex


def bank_floors(water, land):
    """{room of water: the lowest floor of the land rooms ({id: {rect, cx, cy, f}}) whose rects share a side with its rect}."""
    index = RectIndex(land)
    out = {}
    for i, r in water.items():
        fs = [land[j]["f"] for j in index.near(r["cx"], r["cy"], 1) if side_touch(r["rect"], land[j]["rect"])]
        if fs:
            out[i] = min(fs)
    return out


def land_beside(rooms_all, water):
    """The land rooms a bank is read from: plated rooms that are no room of water, no marsh (marsh.is_marshy), not realised ({id: {rect, cx, cy, f}})."""
    return {i: r for i, r in rooms_all.items() if i not in water and not r.get("realised") and r.get("terrain") not in WATER_TERRAINS + ("UNDERWATER",)
            and not marsh.is_marshy(r)}


def bank_levels(reaches, reach_of, links, banks, floor=None, held=None, course=()):
    """The banks (BANK_UNDER, BANK_DROP_MOST), in place on the reaches: a reach is let down to BANK_UNDER under the lowest land room
    beside its rooms (`banks` {room of water: floor}), and every reach downstream of it (on the `course` {(from, to)} of its rooms, or,
    with no course either way, joined by `links` and no higher than it was before the banks) is let down to it in turn, as hand_fall_levels() lets the reaches below a fall down: the water never rises downstream
    (FIX.316 WB-3: an upstream reach let down alone ended under the reach downstream of it). A reach holding a room of the hand's floors
    (`held`, its floor in `floor`) is never let down more than HELD_SHORT under that floor, by its bank or by a reach upstream: the hand's
    floors, no reach of water takes them down, as room_reaches() joins no reach under them (HS.706: Wet Grasslands 4296, a lone reach
    of shallows the statement kept at 2.96, went to 1.97 under its bank 3484 when the story raised 3484 by 0.5, the statement 0.69 short)."""
    least = [max((floor[i] - HELD_SHORT for i in r["rooms"] if i in (held or ()) and floor and i in floor), default=-math.inf) for r in reaches]
    nbrs = collections.defaultdict(set)
    for a, b in links:
        if a in reach_of and b in reach_of and reach_of[a] != reach_of[b]:
            nbrs[reach_of[a]].add(reach_of[b])
            nbrs[reach_of[b]].add(reach_of[a])
    orig = [r["level"] for r in reaches]
    fed = {(reach_of[a], reach_of[b]) for a, b in course if a in reach_of and b in reach_of}
    lowered = []
    for k, r in enumerate(reaches):
        b = min((banks[i] for i in r["rooms"] if i in banks), default=None)
        if b is not None and r["level"] > b - BANK_UNDER and r["level"] - (b - BANK_UNDER) <= BANK_DROP_MOST and b - BANK_UNDER >= least[k]:
            r["level"] = float(f16_down(b - BANK_UNDER))
            lowered.append(k)
    todo = sorted(lowered, key=lambda k: reaches[k]["level"], reverse=True)
    while todo:
        k = todo.pop()
        for n in sorted(nbrs[k]):
            downstream = (k, n) in fed or ((n, k) not in fed and orig[n] <= orig[k])
            if downstream and reaches[n]["level"] > reaches[k]["level"] and reaches[k]["level"] >= least[n]:
                reaches[n]["level"] = reaches[k]["level"]
                todo.append(n)
