import collections

from bake.land.water_rules import BANK_UNDER, SEA_SHORE_GAP
from bake.shared.common import f16, f16_up
from bake.shared.rect_index import RectIndex


def sea_reaches(reaches, reach_of, links, sea_rooms, sea_level):
    """The sea's water (FIX.271; the user at River Lhun 104394, 2026-10-25: "It does not look like water. It still has this 'there is a western
    bank of earthwall' on the west"): a reach holding a room of the sea (`sea_rooms`) stands at the sea's level whatever its floors say (the
    gulf's 28 rooms were one lake at their lowest floor, -1.85, under the sea at 0 beyond their open sides, held off it by a slope of land),
    and so does every reach of water joined to one (`links`) that lies under the sea's level, on up the river while it stays under it (a tidal
    river: no water joined to the sea lies under the sea). Marks them `sea`, in place; returns their indexes."""
    level = float(f16(sea_level))
    nbrs = collections.defaultdict(set)
    for a, b in links:
        if a in reach_of and b in reach_of and reach_of[a] != reach_of[b]:
            nbrs[reach_of[a]].add(reach_of[b])
            nbrs[reach_of[b]].add(reach_of[a])
    seen = {reach_of[i] for i in sea_rooms if i in reach_of}
    todo = sorted(seen)
    while todo:
        k = todo.pop()
        for q in sorted(nbrs[k]):
            if q not in seen and reaches[q]["level"] < level:
                seen.add(q)
                todo.append(q)
    for k in seen:
        reaches[k]["level"] = level
        reaches[k]["sea"] = True
    return sorted(seen)


def sea_shore_floors(water, land, sea_water, sea_level, held=()):
    """The shore of the sea's water (FIX.271): every land room ({id: {rect, cx, cy, f}}, land_beside()) within SEA_SHORE_GAP of a room of water
    (`water` {id: {rect, cx, cy}}) in `sea_water` stands at least BANK_UNDER over the sea's level, as every bank stands over its water (the Grey
    Havens' trails at -0.4 to 0 and the island's 104368 at -1.4 beside the gulf lay under the sea); a room in `held` (the hand's floors) is
    never moved. Returns {land room: its floor}, the rooms raised only."""
    least = float(f16_up(sea_level + BANK_UNDER))
    index = RectIndex(land)
    out = {}
    for i in sorted(sea_water, key=int):
        r = water.get(i)
        if r is None:
            continue
        w0, s0, ww, hh = r["rect"]
        for j in index.near(r["cx"], r["cy"], 2):
            if j in held or j in out or land[j]["f"] >= least:
                continue
            w1, s1, w2, h2 = land[j]["rect"]
            if max(w1 - (w0 + ww), w0 - (w1 + w2), s1 - (s0 + hh), s0 - (s1 + h2)) <= SEA_SHORE_GAP:
                out[j] = least
    return out
