"""The waterfalls the bake keeps (FEAT.137 P3): one list and one rule. Every hand waterfall reading (readings.json `waterfall`, origin
hand: hand_falls()) at HAND_FALL, and every `fall` fact of the landmark registry (fall_facts()) at its drop, a fact winning on
its pair (water_falls_of(); world_bake.py reads them once), and every up or down way between two rooms of water not named there one step
(updown_falls()). From that list:
  - the story's solve stands the top over the foot by the drop (story_water_falls(), called by story.story_begin()); heights.json
    `falls` says what the story's floors hold (story_fall_rows());
  - the water stage keeps the foot's water the drop under the top's, the water downstream let down with it (hand_fall_levels(), called
    by water_bake.room_reaches() for the fine stage's floors and the water stage alike; fall_pairs() reads the list);
  - the planes stage runs a channel from the top to the foot (water_joins.fall_links()), so that the two waters meet at a lip: a named
    step (water_joins.real_fall()), which the client draws as a curtain from FALL_LEAST.
hand_falls() came from story.py, hand_fall_levels(), HAND_FALL and HAND_RISE from water_bake.py; both import them back."""
from __future__ import annotations

import collections
import re

from bake.inputs import hand_layers
from bake.land.water_rules import BANK_UNDER, SAME_LEVEL, water_room
from bake.shared.common import f16, f16_down

## A fall's drop where it gives none (every hand waterfall reading, the one rule: the user, 2026-10-29), and how far the top's water may
## rise over its floor toward the reach above it.
HAND_FALL = 1.6
HAND_RISE = 0.5

## The words that tell a fall: a way up or down between two rooms of water is a fall of a step only where a name or the words say one (FIX.379:
## the Naragul's 16454 to 16472 and 16473 to 16474 tell a stream picking up speed, no fall; a registry fact must drop 1.2 and is drawn a curtain).
FALL_WORDS = re.compile(r"\b(?:water)?falls?\b|\bcascad\w*|\bcataracts?\b|\bdrops?\b|\bdams?\b|\bspills?\b|\bplummet\w*|\btumbl\w*", re.I)


def hand_falls(rooms, id_of_key, path=None):
    """The hand's waterfalls across a side (readings.json `waterfall`, origin hand, partner across, role top): [{"top", "foot", "side"}],
    the foot the room across the top's side (by its exit that way, a hand's foot first; else a hand's foot any exit leads to). The water bake keeps
    them two reaches with a fall between (HAND_FALL; the Glanduin, 12354 to 12353, MAPEDIT.25)."""
    feet = set()
    tops = []
    for key, entry in hand_layers.solve_rows(path or "readings").items():
        fall = entry.get("waterfall")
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


def side_across(rooms, top, foot):
    """The side of the top the foot lies on (north, east, south, west), None where it is not beside it."""
    return {(0, 1): "north", (1, 0): "east", (0, -1): "south", (-1, 0): "west"}.get((rooms[foot]["x"] - rooms[top]["x"], rooms[foot]["y"] - rooms[top]["y"]))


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
        at[(top, foot)] = len(out)
        out.append({"top": top, "foot": foot, "side": side_across(rooms, top, foot), "drop": float(f["drop"]), "basis": f["basis"]})
    return out


def updown_falls(rooms, named):
    """The falls the ways up and down make between two rooms of water (water_rules.water_room(): no marsh, no UNDERWATER, so a dive is none)
    where the name or the words of either say a fall (FALL_WORDS; a stream going down a slope is none): the upper room the top, the lower the
    foot, the step the story asks of the way between them (story.story_updown_held(), the one heights.json `unmet` reads), so that the water's
    level, which holds both floors where they lie within SAME_LEVEL, cannot keep a way down at no height (the dam 11251 over 11252). A pair
    `named` (the readings and facts, {"top", "foot"}, either way round) keeps its own drop.
    Returns [{"top", "foot", "side", "drop", "basis" ("updown:" and the top)}]."""
    from bake.land.story import story_updown_held
    taken = {(f["top"], f["foot"]) for f in named} | {(f["foot"], f["top"]) for f in named}
    out = []
    for i in sorted(rooms, key=int):
        if not water_room(rooms[i]):
            continue
        for direction, targets, _ in rooms[i]["exits"]:
            if direction not in ("up", "down"):
                continue
            for j in targets:
                j = str(j)
                if j == i or j not in rooms or not water_room(rooms[j]):
                    continue
                if not any(FALL_WORDS.search("%s %s" % (rooms[q].get("name", ""), rooms[q].get("desc", ""))) for q in (i, j)):
                    continue
                top, foot = (j, i) if direction == "up" else (i, j)
                if (top, foot) in taken:
                    continue
                taken.add((top, foot))
                out.append({"top": top, "foot": foot, "side": side_across(rooms, top, foot), "drop": round(story_updown_held(rooms[top], rooms[foot]), 3), "basis": "updown:%s" % top})
    return out


def fall_facts(path=None):
    """The registry's `fall` facts, whatever the entry's status (FEAT.137 P3: the bake keeps every one, as it keeps a hand statement): [{"top",
    "foot", "drop", "basis" (the landmark's id)}]. world_bake.py merges them with the hand's waterfall readings (story.water_falls_of())."""
    out = []
    for entry in hand_layers.landmarks(path):
        for fact in entry.get("facts") or []:
            if fact.get("kind") == "fall" and fact.get("top") and fact.get("foot") and fact.get("drop") is not None:
                out.append({"top": str(fact["top"]), "foot": str(fact["foot"]), "drop": float(fact["drop"]), "basis": str(entry["id"])})
    return out


def bake_water_falls(rooms, id_of_key):
    """world_bake.py's one list: the hand's readings (by the overlay keys `id_of_key`) and the registry's shipped facts merged."""
    named = water_falls_of(hand_falls(rooms, id_of_key), fall_facts(), rooms)
    return named + updown_falls(rooms, named)


def story_water_falls(water_falls, land, exit_pairs):
    """The waterfalls in the story: each (top, foot, drop, basis) with both rooms on the land is an edge (top, foot, drop, basis), unless an
    exit says the foot is above the top (refused, why `fall_vs_exit`: an exit wins, as over a statement); a pair named twice keeps its larger
    drop. The edges are kept apart from the hand's statements (story["statement_edges"]): keep_statements() meets a short statement by
    raising its upper room, and a fall's top is the river above it (the water stage lets the foot down instead, hand_fall_levels()).
    Returns (rows {top, foot, drop, basis, held (None, or False with `why`)}, edges)."""
    from bake.land.story import story_reaches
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
    from bake.shared.story_levels import STORY_TOLERANCE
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


def back_water_up(kt, kf, nbrs, reaches, held, before, banks):
    """The water above a fall backs up to its top's level (FIX.379: the pool behind the dam 11251 stood 3 under the dam it lies behind). The
    reaches beside the top's (`nbrs`, never the foot's side), and the ones beside them in turn, whose water stands more than SAME_LEVEL under
    the top's level `before` its rise, none holding a hand's floor (`held`), are raised to the top's level, or to BANK_UNDER under the lowest
    land beside any of them (`banks`) where that is lower: no land room ends under the water it backs up. Water level only, no floor moves."""
    level = reaches[kt]["level"]
    seen, todo, run = {kt, kf}, [kt], []
    while todo:
        for n in sorted(nbrs[todo.pop()]):
            if n in seen:
                continue
            seen.add(n)
            if reaches[n]["level"] < before - SAME_LEVEL and not set(reaches[n]["rooms"]) & held:
                run.append(n)
                todo.append(n)
    level = float(f16_down(min([level] + [banks[i] - BANK_UNDER for n in run for i in reaches[n]["rooms"] if i in banks])))
    for n in run:
        if reaches[n]["level"] < level:
            reaches[n]["level"] = level


def exit_feeds(rooms, reached):
    """The pairs of rooms of `reached` (those with a reach) joined by a way north, east, south or west: the river's course where the rooms lie further apart than
    WATER_GAP (11243 to 12034 to 11244 above the dam), which water_links() does not join."""
    return [(i, str(j)) for i in sorted(reached, key=int) for d, ts, _f in rooms[i].get("exits") or () if d in ("north", "east", "south", "west")
            for j in ts if str(j) in reached and str(j) != i]


def hand_fall_levels(falls, reaches, reach_of, links, floor, drops=None, rise=True, held=None, feeds=(), banks=None):
    """The falls (top, foot): the top's reach rises toward the reach above it (HAND_RISE over its lowest floor at the most, never over a
    reach beside it; not with `rise` false; never a reach holding a hand's floor, `held`: the hand's statement outranks the rise, s1129n
    lifted Rivendell's 7064/7135 from the stated 13.90 to the 13.95 above them and the great fall's foot 6969 with it), the foot's falls to the fall's drop under it (`drops` {(top, foot): drop}, HAND_FALL where it
    names none), and every reach downstream of the foot (beside it and no higher than it was) is let down to it in turn, so the water never
    rises downstream (the Glanduin, 12354 to 12353: floors 1.90 and 2.04), but never a reach holding a hand's floor (`held`) nor one past it
    (MAPEDIT.903: Rivendell's Bruinen stated at 2.8 beside the great fall's foot went down to -0.37 with it). water_bake.room_reaches() calls it again with `rise` false after
    the banks, which may take a top's reach down (the Bruinen's 15666 under its bank at the Basin): the drop holds. With `rise`, the water above
    a top backs up to its level (back_water_up(): beside it by `links` or by `feeds`, pairs of rooms joined by a way, exit_feeds())."""
    nbrs = collections.defaultdict(set)
    for a, b in links:
        if a in reach_of and b in reach_of and reach_of[a] != reach_of[b]:
            nbrs[reach_of[a]].add(reach_of[b])
            nbrs[reach_of[b]].add(reach_of[a])
    fnbrs = collections.defaultdict(set, {k: set(v) for k, v in nbrs.items()})
    for a, b in feeds:
        if a in reach_of and b in reach_of and reach_of[a] != reach_of[b]:
            fnbrs[reach_of[a]].add(reach_of[b])
            fnbrs[reach_of[b]].add(reach_of[a])
    for top, foot in falls:
        kt, kf = reach_of[top], reach_of[foot]
        if kt == kf:
            continue
        lt = before = reaches[kt]["level"]
        if rise and not (set(reaches[kt]["rooms"]) & (held or set())):
            above = [reaches[n]["level"] for n in nbrs[kt] if n != kf and reaches[n]["level"] > lt]
            lt = float(f16(max(lt, min([min(floor[i] for i in reaches[kt]["rooms"]) + HAND_RISE] + above))))
            reaches[kt]["level"] = lt
        if rise and not (set(reaches[kt]["rooms"]) & (held or set())):
            back_water_up(kt, kf, fnbrs, reaches, held or set(), before, banks or {})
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
                if n in seen or (orig[n] > orig[k] + SAME_LEVEL and nbrs[n] != {k}):
                    continue
                if set(reaches[n]["rooms"]) & (held or set()):
                    seen.add(n)       # a reach holding a hand's floor is never let down, nor what lies past it (MAPEDIT.903: the great fall's
                    continue          # foot 15667 at -0.37 took the Bruinen held at 2.8 beside it down with it)
                seen.add(n)
                if reaches[n]["level"] > reaches[k]["level"]:
                    reaches[n]["level"] = reaches[k]["level"]
                    todo.append(n)
