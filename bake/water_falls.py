"""The waterfalls the bake keeps (FEAT.137 P3): one list and one rule. Every hand waterfall reading (readings.json `waterfall`, origin
hand: hand_falls()) at HAND_FALL, and every `fall` fact of the landmark registry (fall_facts()) at its drop, a fact winning on
its pair (water_falls_of(); world_bake.py reads them once). From that list:
  - the story's solve stands the top over the foot by the drop (story_water_falls(), called by story.story_begin()); heights.json
    `falls` says what the story's floors hold (story_fall_rows());
  - the water stage keeps the foot's water the drop under the top's, the water downstream let down with it (hand_fall_levels(), called
    by water_bake.room_reaches() for the fine stage's floors and the water stage alike; fall_pairs() reads the list);
  - the planes stage runs a channel from the top to the foot (water_joins.fall_links()), so that the two waters meet at a lip: a named
    step (water_joins.real_fall()), which the client draws as a curtain from FALL_LEAST.
hand_falls() came from story.py, hand_fall_levels(), HAND_FALL and HAND_RISE from water_bake.py; both import them back."""
from __future__ import annotations

import collections
import os

from bake import paths as store_paths
from bake.common import f16, f16_down

## A fall's drop where it gives none (every hand waterfall reading, the one rule: the user, 2026-10-29), and how far the top's water may
## rise over its floor toward the reach above it.
HAND_FALL = 1.6
HAND_RISE = 0.5


def hand_falls(rooms, id_of_key, path=None):
    """The hand's waterfalls across a side (readings.json `waterfall`, origin hand, partner across, role top): [{"top", "foot", "side"}],
    the foot the room across the top's side (by its exit that way, a hand's foot first; else a hand's foot any exit leads to). The water bake keeps
    them two reaches with a fall between (HAND_FALL; the Glanduin, 12354 to 12353, MAPEDIT.25)."""
    if path is None:
        from bake.story import READINGS_PATH as path
    entries = (store_paths.read_json(path).get("rooms") or {}) if os.path.exists(path) else {}
    feet = set()
    tops = []
    for key, entry in sorted(entries.items()):
        fall = entry.get("waterfall") if isinstance(entry, dict) else None
        room = id_of_key.get(key)
        if not isinstance(fall, dict) or room is None or fall.get("origin") != "hand" or fall.get("partner", "across") != "across" or fall.get("corner"):
            continue
        if fall.get("role") == "foot":
            feet.add(room)
        elif fall.get("role") == "top" and fall.get("side") in ("north", "east", "south", "west"):
            tops.append((room, fall["side"]))
    out = []
    for room, side in tops:
        across = [j for direction, targets, _ in rooms[room]["exits"] if direction == side for j in targets if j in rooms and j != room]
        # else a foot the hand names among the rooms its exits lead to (12354's way to 12353 is its climb down, the fall across the west side)
        across = across or [j for _, targets, _ in rooms[room]["exits"] for j in targets if j in feet and j != room]
        if across:
            foot = next((j for j in across if j in feet), across[0])
            out.append({"top": room, "foot": foot, "side": side})
    return out


def water_falls_of(hand, facts, rooms, default_drop=HAND_FALL):
    """The waterfalls the bake keeps: every hand reading (hand_falls(), {"top", "foot", "side"}) at `default_drop` and every registry fact
    (fall_facts(), {"top", "foot", "drop", "basis"}) at its drop, a fact's drop winning over the reading's on the same pair. Facts
    naming a room not in `rooms` are left out. Returns [{"top", "foot", "side", "drop", "basis"}], the readings then the facts; `side` is the
    reading's, else the side the foot lies on (None where it is not beside the top)."""
    out, at = [], {}
    for f in hand:
        at[(f["top"], f["foot"])] = len(out)
        out.append({"top": f["top"], "foot": f["foot"], "side": f.get("side"), "drop": float(default_drop), "basis": "reading:%s" % f["top"]})
    for f in facts:
        top, foot = str(f["top"]), str(f["foot"])
        if top not in rooms or foot not in rooms:
            continue
        if (top, foot) in at:
            out[at[(top, foot)]].update(drop=float(f["drop"]), basis=f["basis"])
            continue
        dx, dy = rooms[foot]["x"] - rooms[top]["x"], rooms[foot]["y"] - rooms[top]["y"]
        side = {(0, 1): "north", (1, 0): "east", (0, -1): "south", (-1, 0): "west"}.get((dx, dy))
        at[(top, foot)] = len(out)
        out.append({"top": top, "foot": foot, "side": side, "drop": float(f["drop"]), "basis": f["basis"]})
    return out


def fall_facts(path=None):
    """The registry's `fall` facts, whatever the entry's status (FEAT.137 P3: the bake keeps every one, as it keeps a hand statement): [{"top",
    "foot", "drop", "basis" (the landmark's id)}]. world_bake.py merges them with the hand's waterfall readings (story.water_falls_of())."""
    from bake import hand_layers
    out = []
    for entry in hand_layers.landmarks(path):
        for fact in entry.get("facts") or []:
            if fact.get("kind") == "fall" and fact.get("top") and fact.get("foot") and fact.get("drop") is not None:
                out.append({"top": str(fact["top"]), "foot": str(fact["foot"]), "drop": float(fact["drop"]), "basis": str(entry["id"])})
    return out


def bake_water_falls(rooms, id_of_key):
    """world_bake.py's one list: the hand's readings (by the overlay keys `id_of_key`) and the registry's shipped facts merged."""
    return water_falls_of(hand_falls(rooms, id_of_key), fall_facts(), rooms)


def story_water_falls(water_falls, land, exit_pairs):
    """The waterfalls in the story: each (top, foot, drop, basis) with both rooms on the land is an edge (top, foot, drop, basis), unless an
    exit says the foot is above the top (refused, why `fall_vs_exit`: an exit wins, as over a statement); a pair named twice keeps its larger
    drop. The edges are kept apart from the hand's statements (story["statement_edges"]): keep_statements() meets a short statement by
    raising its upper room, and a fall's top is the river above it (the water stage lets the foot down instead, hand_fall_levels()).
    Returns (rows {top, foot, drop, basis, held (None, or False with `why`)}, edges)."""
    from bake.story import story_reaches
    best = {}
    for top, foot, drop, basis in water_falls:
        key = (str(top), str(foot))
        if key not in best or float(drop) > best[key]["drop"]:
            best[key] = {"top": key[0], "foot": key[1], "drop": float(drop), "basis": basis, "held": None, "why": ""}
    rows, edges = [], []
    for key, row in best.items():
        if key[0] not in land or key[1] not in land:
            row.update(held=False, why="not on the land of the world frame")
        elif story_reaches(exit_pairs, key[1], key[0]):
            row.update(held=False, why="fall_vs_exit")
        else:
            edges.append((key[0], key[1], row["drop"], row["basis"]))
        rows.append(row)
    return rows, edges


def story_fall_rows(rows, floors):
    """heights.json `falls` (beside `statements`, never in them: verify's statement_faults() reads every row there as an `above` or a level
    group): each story_water_falls() row with `got` (the top's floor over the foot's), `held` (got within STORY_TOLERANCE of the drop) and
    `rooms` (top, foot: the planes stage holds them at the water stage's levels, as a statement's) where the story did not refuse it."""
    from bake.story import STORY_TOLERANCE
    out = []
    for row in rows:
        row = dict(row)
        if row["held"] is not False and row["top"] in floors and row["foot"] in floors:
            got = floors[row["top"]] - floors[row["foot"]]
            held = got >= row["drop"] - STORY_TOLERANCE
            row.update(got=round(got, 3), held=held, why=row["why"] or ("" if held else "short"), rooms=[row["top"], row["foot"]])
        out.append(row)
    return out


def fall_pairs(falls, rooms):
    """The falls ({top, foot, drop?}, bake_water_falls()) between two of `rooms`: ([(top, foot)], {(top, foot): drop}), HAND_FALL where a
    fall names no drop."""
    falls = [f for f in falls if f.get("top") in rooms and f.get("foot") in rooms]
    return [(f["top"], f["foot"]) for f in falls], {(f["top"], f["foot"]): float(f.get("drop", HAND_FALL)) for f in falls}


def hand_fall_levels(falls, reaches, reach_of, links, floor, drops=None, rise=True, held=None):
    """The falls (top, foot): the top's reach rises toward the reach above it (HAND_RISE over its lowest floor at the most, never over a
    reach beside it; not with `rise` false; never a reach holding a hand's floor, `held`: the hand's statement outranks the rise, s1129n
    lifted Rivendell's 7064/7135 from the stated 13.90 to the 13.95 above them and the great fall's foot 6969 with it), the foot's falls to the fall's drop under it (`drops` {(top, foot): drop}, HAND_FALL where it
    names none), and every reach downstream of the foot (beside it and no higher than it was) is let down to it in turn, so the water never
    rises downstream (the Glanduin, 12354 to 12353: floors 1.90 and 2.04), but never a reach holding a hand's floor (`held`) nor one past it
    (MAPEDIT.903: Rivendell's Bruinen stated at 2.8 beside the great fall's foot went down to -0.37 with it). water_bake.room_reaches() calls it again with `rise` false after
    the banks, which may take a top's reach down (the Bruinen's 15666 under its bank at the Basin): the drop holds."""
    from bake.water_bake import SAME_LEVEL
    nbrs = collections.defaultdict(set)
    for a, b in links:
        if a in reach_of and b in reach_of and reach_of[a] != reach_of[b]:
            nbrs[reach_of[a]].add(reach_of[b])
            nbrs[reach_of[b]].add(reach_of[a])
    for top, foot in falls:
        kt, kf = reach_of[top], reach_of[foot]
        if kt == kf:
            continue
        lt = reaches[kt]["level"]
        if rise and not (set(reaches[kt]["rooms"]) & (held or set())):
            above = [reaches[n]["level"] for n in nbrs[kt] if n != kf and reaches[n]["level"] > lt]
            lt = float(f16(max(lt, min([min(floor[i] for i in reaches[kt]["rooms"]) + HAND_RISE] + above))))
            reaches[kt]["level"] = lt
        want = float(f16_down(lt - (drops or {}).get((top, foot), HAND_FALL)))
        if reaches[kf]["level"] <= want:
            continue
        orig = {k: r["level"] for k, r in enumerate(reaches)}
        reaches[kf]["level"] = want
        todo = [kf]
        seen = {kt, kf}
        while todo:
            k = todo.pop()
            for n in sorted(nbrs[k]):
                if n in seen or orig[n] > orig[k] + SAME_LEVEL:
                    continue
                if set(reaches[n]["rooms"]) & (held or set()):
                    seen.add(n)       # a reach holding a hand's floor is never let down, nor what lies past it (MAPEDIT.903: the great fall's
                    continue          # foot 15667 at -0.37 took the Bruinen held at 2.8 beside it down with it)
                seen.add(n)
                if reaches[n]["level"] > reaches[k]["level"]:
                    reaches[n]["level"] = reaches[k]["level"]
                    todo.append(n)
