import collections
import math

from bake.land.water_rules import HELD_SHORT, LAKE_NAMES, LAKE_SPREAD
from bake.shared.common import UnionFind


def lake_bodies(rooms, floor, links, hand, held=None):
    """The lakes: the hand's (`hand`, a set of rooms), 2x2 blocks of water, a room of water alone (a pond), joined side by side into one flat body
    each, unless its floors spread more than LAKE_SPREAD and its words name no lake (a wide river down a slope: a river's rooms), or its lowest
    floor lies more than HELD_SHORT under a floor the hand holds (`held`) and no hand names it a lake: a river's rooms then too, which the river
    rule keeps at the hand's floors (FIX.308; MAPEDIT.903: Rivendell's Bruinen stated at 2.8 above its next fall spread 3.2 with the reach
    under it, and the block's lake took the stated rooms down to -0.37). Returns [(members sorted, kind "lake" or "shallow")]; a body's level
    is its lowest floor (room_reaches())."""
    ids = sorted(rooms, key=int)
    nbrs = collections.defaultdict(set)
    for a, b in links:
        nbrs[a].add(b)
        nbrs[b].add(a)
    cand = {m for m in hand if m in rooms}
    cells = {}
    for i in ids:
        cells[(int(math.floor(rooms[i]["cx"] + 0.5)), int(math.floor(rooms[i]["cy"] + 0.5)))] = i
    for (x, y), i in cells.items():
        for dx, dy in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
            if (x + dx, y) in cells and (x, y + dy) in cells and (x + dx, y + dy) in cells:
                cand.add(i)
    cand.update(i for i in ids if not nbrs[i])
    union = UnionFind()
    for i in cand:
        union.find(i)
        for j in nbrs[i]:
            if j in cand:
                union.join(i, j)
    comps = collections.defaultdict(list)
    for i in cand:
        comps[union.find(i)].append(i)
    out = []
    for root in sorted(comps, key=int):
        m = sorted(comps[root], key=int)
        f = [floor[i] for i in m]
        named = any(LAKE_NAMES.search(rooms[i].get("name", "")) for i in m) or any(i in hand for i in m)
        if len(m) > 1 and max(f) - min(f) > LAKE_SPREAD and not named:
            continue
        if not any(i in hand for i in m) and any(floor[i] - min(f) > HELD_SHORT for i in m if i in (held or ())):
            continue
        out.append((m, "shallow" if all(rooms[i]["terrain"] == "SHALLOW" for i in m) else "lake"))
    return out
