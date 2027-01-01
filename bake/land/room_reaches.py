import collections

import numpy as np

from bake.land.bank_levels import bank_levels
from bake.land.course_levels import run_down_course
from bake.land.lake_bodies import lake_bodies
from bake.land.sea_rules import sea_reaches
from bake.land.water_falls import exit_feeds, hand_fall_levels
from bake.land.water_rules import HELD_SHORT, SAME_LEVEL
from bake.shared.common import UnionFind, f16


def roomed_key(members):
    """The key of a reach holding rooms of water: "r" and its lowest room id."""
    return "r%s" % min(members, key=int)


def room_reaches(rooms, floor, links, hand, falls, banks=None, sea=None, drops=None, held=None, course=(), land=None):
    """The reaches of the rooms of water by their floors (one rule for the bake's floors, water_levels(), and the water stage, plan()): every
    lake body (lake_bodies()) one reach at its lowest floor; a river's rooms side by side whose floors all lie within SAME_LEVEL one reach at
    the lowest of them (closest pairs first), never across a fall (`falls`, (top, foot)) nor HELD_SHORT under a hand's floor (`held`, FIX.308);
    then the falls' levels (hand_fall_levels(), each foot `drops` under its top), the banks (BANK_UNDER), the water run down its
    `course` (run_down_course(), `land` the land rooms a walked way leads to) and the sea (`sea`: sea_reaches()).
    Returns (reaches [{level, rooms, kind ("shallow_lake" for a lake of shallows), course, flow, sea (the sea's water)}], reach_of)."""
    ids = sorted(rooms, key=int)
    reaches, reach_of = [], {}
    for m, kind in lake_bodies(rooms, floor, links, hand, held):
        reaches.append({"level": float(f16(min(floor[i] for i in m))), "rooms": m, "kind": "shallow_lake" if kind == "shallow" else "lake",
                        "course": None, "flow": np.zeros(2), "key": roomed_key(m)})
        for i in m:
            reach_of[i] = len(reaches) - 1
    river = [i for i in ids if i not in reach_of]
    river_set = set(river)
    union = UnionFind()
    lo, hi = {}, {}
    for i in river:
        union.find(i)
        lo[i] = hi[i] = floor[i]
    rlinks = [ab for ab in links if ab[0] in river_set and ab[1] in river_set]
    river_falls = [(t, f) for t, f in falls if t in river_set and f in river_set]
    members = {i: {i} for i in river}
    for a, b in sorted(rlinks, key=lambda ab: (abs(floor[ab[0]] - floor[ab[1]]), int(ab[0]), int(ab[1]))):
        ra, rb = union.find(a), union.find(b)
        if ra == rb:
            continue
        low, high = min(lo[ra], lo[rb]), max(hi[ra], hi[rb])
        if any((t in members[ra] and f in members[rb]) or (t in members[rb] and f in members[ra]) for t, f in river_falls):
            continue
        if high - low <= SAME_LEVEL and not any(floor[i] - low > HELD_SHORT for i in (members[ra] | members[rb]) & (held or set())):
            union.join(ra, rb)
            r = union.find(ra)
            lo[r], hi[r] = low, high
            members[r] = members[ra] | members[rb]
    groups = collections.defaultdict(list)
    for i in river:
        groups[union.find(i)].append(i)
    for root in sorted(groups, key=int):
        m = sorted(groups[root], key=int)
        kind = "shallow" if all(rooms[i]["terrain"] == "SHALLOW" for i in m) else "river"
        reaches.append({"level": float(f16(min(floor[i] for i in m))), "rooms": m, "kind": kind, "course": None, "flow": np.zeros(2),
                        "key": roomed_key(m)})
        for i in m:
            reach_of[i] = len(reaches) - 1
    hand_fall_levels(river_falls, reaches, reach_of, links, floor, drops, held=held, feeds=exit_feeds(rooms, reach_of), banks=banks)
    bank_levels(reaches, reach_of, links, banks or {}, floor, held, course)
    run_down_course(reaches, reach_of, rooms, course, banks or {}, land or {}, held)
    hand_fall_levels(river_falls, reaches, reach_of, links, floor, drops, rise=False, held=held)
    if sea:
        sea_reaches(reaches, reach_of, links, sea[0], sea[1])
    return reaches, reach_of
