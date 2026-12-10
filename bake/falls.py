"""The falls (FEAT.91 packages 5 and 20, ADVICE-GEOMETRY.md WP-G2): one rule of the chasms for the bake.

Which rooms are falls is the client's rule (SpaceRulesMap.death_kind(), MapLayout.fall_cell(): a deathtrap whose words say the way in
is a step off an edge), shipped by bake/steps/bake_facts.gd as `fall_cells`; nothing here reads words to decide it. From those cells:
  walk_kind()      what an exit is: "walk", "climb", or "death" (into a deathtrap): a step into a fall is no walk (side_facts.py,
                   land_features.py: no face and no order on that side, the fall's lip owns it);
  fall_groups()    the fall cells that touch on the grid, one chasm each: the rooms that step into it (`above`) and the floor below it
                   (`below`: the rooms beside its cells, not stepping in, whose names share a word with the chasm's: the Canyon Floor
                   under the Canyon Trail's Canyon), and its depth by its words (DROP_DEPTH, the lexicon's fall_depths);
  fall_edges()     the story's inequalities: every room that steps into a chasm stands its depth over the floor below it (what the
                   hand said in HS.34 and HS.35 for the Canyon Trail, now the rule's);
the lips and the bed: a fall in a canyon is its body's cell (tools/land_trench.py, bake/canyon_planes.py: held walls and bed); a
chasm in no canyon is no body (FIX.493: a deathtrap is an exit, never a room drawn behind it): the room stepping in owns the drop
(bake/side_facts.py death_facts()). The depth by the scale class (FEAT.104) is not read: DROP_DEPTH by
the words."""
from __future__ import annotations

import json
import os
import re

from bake.shared import exit_rule
from bake.shared import lexicon, words

COMPASS = {"north": (0, 1), "east": (1, 0), "south": (0, -1), "west": (-1, 0)}
AROUND = [(dx, dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy]     # a chasm's cells touch at a corner too (the Canyon's)
NAME_WORD = re.compile(r"[a-z]{4,}")
NOT_A_NAME_WORD = {"with", "from", "into", "over", "under", "near", "along", "beside", "edge", "path", "trail", "road", "side"}
DROP_DEPTH = lexicon.FALL_DEPTH                # (data/vocab/landform_words.json fall_depths)
_DEATH_RULES = None
CLIFF_WORDS = words.SHEER                      # BAKE.6: the one sheer vocabulary (it was cliff, precipice, sheer)


def drop_kind(text):
    """A fall's depth class by its words: a crevice (a gully), a cliff, else a drop (DROP_DEPTH)."""
    if lexicon.pattern("crevice", "gully").search(text):
        return "crevice"
    if CLIFF_WORDS.search(text):
        return "cliff"
    return "drop"


def _death_rules():
    """The death words in SpaceRulesMap.death_kind()'s order, from the one list (data/vocab/room_words.json)."""
    global _DEATH_RULES
    if _DEATH_RULES is None:
        from bake.shared import paths as store_paths
        with open(os.path.join(store_paths.ROOT, "data", "vocab", "room_words.json"), encoding="utf-8") as handle:
            said = json.load(handle)
        _DEATH_RULES = [(k, re.compile(said["space_rules_map.DEATH_" + k].replace("(?i)", ""), re.I)) for k in ("FIRE", "WATER", "FALL")]
    return _DEATH_RULES


def is_fall(name, desc):
    """Whether a deathtrap's words make it a fall: SpaceRulesMap.death_kind() over its name and description, the first of fire, water, fall that
    matches. For rooms the settle input's `fall_cells` does not list (they are the surface's only); the caller checks the DEATHTRAP flag."""
    text = " ".join(("%s . %s" % (name or "", desc or "")).lower().split())
    return next((k for k, rx in _death_rules() if rx.search(text)), "") == "FALL"


def walk_kind(flags, targets, deathtrap):
    """What an exit is: None (no way: NO_EXIT, no target), "death" (into a deathtrap: never a walk, whatever its flags), "climb"
    (CLIMB), else "walk". `deathtrap(id)` says whether a target is one."""
    flags = [f for f in (flags or ()) if f]
    if not exit_rule.is_exit(flags) or not targets or str(targets[0]) == "-1":
        return None
    if any(deathtrap(str(t)) for t in targets):
        return "death"
    return "climb" if "CLIMB" in flags else "walk"


def name_words(name):
    return {w for w in NAME_WORD.findall((name or "").lower()) if w not in NOT_A_NAME_WORD}


def fall_groups(rooms, fall_cells):
    """The chasms: [{"cells", "above", "below", "kind", "depth"}], each the fall cells that touch on the grid (at a side or a
    corner, one storey; the floor below beside a side). `rooms`: {id: {"name", "desc", "x", "y", "z", "exits"}} (the map's, the bake's); `fall_cells`: the client's falls."""
    falls = {str(i) for i in fall_cells if str(i) in rooms}
    at = {}
    for i, r in rooms.items():
        at.setdefault((r["x"], r["y"], r["z"]), []).append(i)
    groups, seen = [], set()
    for start in sorted(falls, key=int):
        if start in seen:
            continue
        cells, todo = [], [start]
        seen.add(start)
        while todo:
            i = todo.pop()
            cells.append(i)
            r = rooms[i]
            for dx, dy in AROUND:
                for j in at.get((r["x"] + dx, r["y"] + dy, r["z"]), ()):
                    if j in falls and j not in seen:
                        seen.add(j)
                        todo.append(j)
        cells.sort(key=int)
        group = set(cells)
        above = sorted({i for i, r in rooms.items() if i not in falls
                        for direction, targets, flags in r["exits"] if direction in COMPASS
                        and walk_kind(flags, targets, lambda t: t in group) == "death"}, key=int)
        words = set().union(*(name_words(rooms[c]["name"]) for c in cells))
        beside = set()
        for c in cells:
            r = rooms[c]
            for dx, dy in COMPASS.values():
                beside.update(j for j in at.get((r["x"] + dx, r["y"] + dy, r["z"]), ()) if j not in falls)
        below = sorted((j for j in beside if j not in above and words & name_words(rooms[j]["name"])), key=int)
        kinds = [drop_kind(rooms[c]["name"] + " " + rooms[c].get("desc", "")) for c in cells]
        kind = max(kinds, key=lambda k: DROP_DEPTH[k])
        groups.append({"cells": cells, "above": above, "below": below, "kind": kind, "depth": DROP_DEPTH[kind]})
    return groups


def fall_edges(groups, land):
    """The story's inequalities of the chasms: (upper, lower, by, "fall:<first cell>") for every room stepping into a chasm over every
    room of the floor below it, both on the land of the world frame."""
    edges = []
    for g in groups:
        for upper in g["above"]:
            for lower in g["below"]:
                if upper in land and lower in land:
                    edges.append((upper, lower, g["depth"], "fall:" + g["cells"][0]))
    return edges
