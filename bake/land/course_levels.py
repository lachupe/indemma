import collections

import numpy as np

from bake.land.water_rules import BANK_STEP, WALK_CAP
from bake.shared.common import CLIMB_RISE_LEAST, COMPASS


def cut_course(level, land_beside, course, keep=(), floors=None, holds=()):
    """The water let down along its course so that it rises nowhere downstream (ADR 0033): `level` {water room: level}, `land_beside`
    {water room: [floors of the land rooms sharing a side with it]}, `course` {(from, to)}, `keep` rooms never moved, `floors` {room:
    floor} of the rooms that are no water, `holds` [(upper, lower, amount)]: upper stands at least amount over lower. No course step may come to rise, or rise further (a kept room below a lowered one). A course step whose fall a hold asks keeps it. A stretch of rooms to be let down is left whole as it stands where the land climbs with the water (some
    room's water within BANK_STEP of its lowest bank would end further than that under it) or a hold that was met would break. Returns ({room: new level} for the rooms lowered, the stretches left [[room]])."""
    down = collections.defaultdict(set)
    for a, b in course:
        if a in level and b in level:
            down[a].add(b)
    before = {**(floors or {}), **level}
    kept = [(u, l, need) for u, l, need in holds if u in before and l in before and before[u] - before[l] >= need - 0.05]
    kept += [(a, b, 0.0) for a in down for b in sorted(down[a], key=int)]
    falls = {}
    for u, l, need in kept:
        if need > 0 and l in down.get(u, ()):
            falls[(u, l)] = max(need, falls.get((u, l), 0.0))
    new = dict(level)
    todo = sorted(down, key=int)
    while todo:
        a = todo.pop()
        for b in sorted(down[a], key=int):
            most = new[a] - falls.get((a, b), 0.0)
            if b not in keep and new[b] > most + 1e-6:
                new[b] = most
                todo.append(b)
    lowered = {w for w in new if new[w] < level[w] - 1e-3}
    near = {w: set() for w in lowered}
    for a in lowered:
        for b in down.get(a, ()):
            if b in lowered:
                near[a].add(b)
                near[b].add(a)
    seen, stretches = set(), []
    for start in sorted(lowered, key=int):
        if start in seen:
            continue
        stretch, todo = {start}, [start]
        while todo:
            for b in near[todo.pop()] - stretch:
                stretch.add(b)
                todo.append(b)
        seen |= stretch
        stretches.append(stretch)
    left = [s for s in stretches
            if any(land_beside.get(w) and min(land_beside[w]) - level[w] <= BANK_STEP < min(land_beside[w]) - new[w] for w in s)]
    while True:
        out = {w: new[w] for s in stretches if s not in left for w in s}
        after = {**before, **out}
        moved = {w for u, l, need in kept if after[u] - after[l] < min(before[u] - before[l], need) - 0.01 for w in (u, l) if w in out}
        if not moved:
            break
        left += [s for s in stretches if s not in left and s & moved]
    left = sorted((sorted(s, key=int) for s in left), key=lambda s: int(s[0]))
    return {w: float(np.float16(v)) if float(np.float16(v)) <= v else float(np.nextafter(np.float16(v), np.float16(-np.inf)))
            for w, v in out.items()}, left


def run_down_course(reaches, reach_of, rooms, course, banks, land, held):
    down = {(reach_of[a], reach_of[b]) for a, b in course if a in reach_of and b in reach_of and reach_of[a] != reach_of[b]}
    if not down:
        return []
    floors, holds = {}, []
    for i, k in sorted(reach_of.items(), key=lambda kv: int(kv[0])):
        for way, targets, _flags in rooms[i].get("exits") or ():
            if way == "down":
                for j in map(str, targets):
                    if j in land and j not in reach_of:
                        floors[("land", j)] = land[j]["f"]
                        holds.append((k, ("land", j), min(reaches[k]["level"] - land[j]["f"], CLIMB_RISE_LEAST)))
            if way not in COMPASS:
                continue
            for j in map(str, targets):
                if j in reach_of:
                    if reach_of[j] != k:
                        holds += [(x, y, -most) for most in (BANK_STEP, WALK_CAP) for x, y in ((k, reach_of[j]), (reach_of[j], k))]
                elif j in land:
                    floors[("land", j)] = land[j]["f"]
                    holds += [(k, ("land", j), -BANK_STEP), (k, ("land", j), -WALK_CAP)]
    lowered, left = cut_course({k: r["level"] for k, r in enumerate(reaches)},
                               {k: [banks[i] for i in r["rooms"] if i in banks] for k, r in enumerate(reaches)}, down,
                               keep={k for k, r in enumerate(reaches) if set(r["rooms"]) & (held or set())}, floors=floors, holds=holds)
    for k, level in lowered.items():
        reaches[k]["level"] = level
    return left
