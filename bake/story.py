"""The story: ups and downs, storeys and the hand's statements (SPEC sections 4 and 5; height-field step 3).

Moved verbatim from tools/world_bake.py (docs/tasks/optimize/PLAN.md B4), which re-exports every name."""
from __future__ import annotations

import collections
import heapq
import json
import math
import os
import re
import sys

import numpy as np

from bake import area_solve, gem_nodes, hand_layers, hand_receipts, landform_field, sea_cliffs, solver, vocab
from bake import paths as store_paths
from bake.common import PROJECT, TOOLS, WATERY
from bake.grid import FINE, rects_overlap, rects_touch
from bake.room_heights import flat_clusters
from bake.set_in import SET_IN_SIDES, story_set_in  # noqa: F401  (FIX.618 (a): a set_in's orders, bake/set_in.py)
from bake.rect_points import rect_of
from bake.spaces import cut_off_ways
from bake.water_falls import hand_falls, story_fall_rows, story_water_falls  # noqa: F401  (FEAT.137 P3: moved to bake/water_falls.py)

HERE = TOOLS  # the tools folder (world_bake.py's HERE)


# --- The story: ups and downs, storeys and the hand's statements (SPEC sections 4 and 5; height-field step 3) -----------
# "Exits always win." Every up or down exit between two rooms of the world frame that the map does not stack is an
# inequality of the first solve (the upper floor at least its step over the lower), the hand's `above` statements are the
# same, `level` and `share` make rooms one level, and the elevation entries of the overlays become steps of the same kind.
# A room is off storey 0 only for a reason (decide_storeys()); the rest stand on the land, which the solve raises.
STORY_STEPS = tuple((step, pattern) for _word, step, pattern in vocab.step_rows("elevation"))   # data/vocab/step_words.json, MapElevation.STEP_WORDS' file
STORY_STEP_DEFAULT = vocab.step_default("elevation")   # MapElevation.DEFAULT_STEP: when the words say nothing
from bake.grid import LEVEL_HEIGHT as STORY_STOREY  # noqa: E402  (FIX.800: the one home; Grid.LEVEL_HEIGHT)
# fix10 (the user, 2026-10-18: "exits up&down especially on plains are not very shallow. We once introduced special step in baking, which
# tried to amplify too shallow up&downs"; 7648 Climbing into the Grey Mountains, 101706 A Bushy Hollow): the old client rule (MapElevation's
# MIN_DRAWN_STEP and the rule ledge, FIX.125: "the rooms separated by a vertical wall or a very steep side") gave a way up or down in the
# open a face to climb; since the bake solves the floors (story_begin()) a pair asked only its words' step (1.5 to 3.0), and the solve
# and the surface left 1.8 between 101706 and 101684: a long, nearly flat flight of steps. A way up or down between two outdoor rooms
# side by side asks at least a storey, whatever its words say less; a hand statement still says more or other.
# The solve gets most of it (4.25 of 4.6 on open ground: the anchors pull back): unmet is reported only under the least less STORY_UPDOWN_GIVE
# (and never under the words' own step), so heights.json `unmet` keeps listing the pairs that read flat, not every one short of a storey.
STORY_UPDOWN_LEAST = STORY_STOREY
STORY_UPDOWN_GIVE = 1.0
STORY_INDOOR = ("TUNNEL", "CAVERN", "INDOORS", "CITY", "UNDERWATER")
STORY_NEAR = 3                        # MapElevation.NEAR / room_heights(): a way up or down this near is a pair of the land
# SPEC section 4 (b): flet, talan, tree house, platform, tower, battlements, rampart, wall walk, in/on/up a tree, in the branches;
# the plurals and a tree's top (MapElevation's tree_top) are added.
STORY_WORDS = re.compile(r"\b(flets?|talans?|tree ?houses?|platforms?|towers?|battlements?|ramparts?|wall ?walk|tree ?tops?|forest canopy|"
                         r"top of (?:an? |the )?(?:\w+ ){0,2}tree)\b|\b(?:in|on|up) a tree\b|\bin the branches\b", re.I)
STORY_SLACK = 0.3                     # the solve aims this far past a step: float16 and the coarse corrections take some back
STORY_LEVEL_TOLERANCE = 0.3           # a `level` statement holds within this (SPEC says 0.05 for the solve; the floors add rounding)
STORY_TOLERANCE = 0.01
WALK_FLOOR_RULES = False                # worker A's trial (rules-land.md): pulling over-limit steps and raising dips moves accepted floors (8260 118.5 -> 109.7), so off; walkability comes from the new surface (design/surface.md)
STEP_DRIFT = 14.0                      # a walked step this far over its limit after the first solve is brought back to it (story_enforce)
STEP_ROUNDS = 8
STEP_HOLD_PASSES = 400                # story_hold_steps(): sweeps of the exact pass over the kept steps and the full bounds (FIX.841)
STEP_HOLD_REACH = 1.0                 # story_hold_steps(): how far it moves a room the hand names not (a correction of the rounds' overshoot, up to
                                      # STORY_SLACK and a little: further would carry a conflict of the solve into the rooms round it)
STEP_HOLD_TOLERANCE = 0.01            # a kept step over its limit by more than this is brought back (the rounds' own test)


def floor_quantum(*floors):
    """The float16 spacing at the highest of `floors`: heights.json and the fine field store a floor as float16 (SPEC section 3,
    bake/fine_stage.py), so a step held at its limit in floats reads up to one spacing over it there (0.0625 between 64 and 128: the
    Redhorn road's 15267-15275, held at 4.604, written 108.375 over 103.6875, 4.69 against rough_step_max 4.6, redhorn_pass_smoke)."""
    return float(np.spacing(np.float16(max(abs(f) for f in floors))))
STORY_WEIGHT = 40.0                   # an inequality's weight against the anchors (0.22) and the exits' wires (0.25 to 1)
STORY_CAP = 2 * STORY_STOREY          # a guard on the automatic rules only (exits, words): no such room moves more than two storeys for the story;
                                      # a room a hand statement names (and the level group it stands in) has no cap at all (the user, 2026-10-17:
                                      # "Just move whatever is needed wherever needed, esp if I asked to do so"); every room that stops at the cap
                                      # is listed (world.json heights.story.capped)
STORY_STOREY_WAY_ROUNDS = 8           # story_storey_ways(): passes over the ways off storey 0 (a chain of platforms takes one a link)


def story_step_of(room):
    """The step the words of one room give a way up or down, or None: the first of the table (strongest first) to match the
    name, else the first to match the description (MapElevation's STEP_WORDS)."""
    cached = room.get("_step", 0)
    if cached != 0:
        return cached
    found = None
    for field in ("name", "desc"):
        for step, pattern in STORY_STEPS:
            if pattern.search(room.get(field, "")):
                found = step
                break
        if found is not None:
            break
    room["_step"] = found
    return found


def story_step(room_a, room_b):
    """The step of the way between two rooms: the strongest their words give, 2.0 when they say nothing."""
    steps = [s for s in (story_step_of(room_a), story_step_of(room_b)) if s is not None]
    return max(steps) if steps else STORY_STEP_DEFAULT


def story_links(rooms, world, way_in=None):
    """The ways up and down between rooms of the world frame, one for each (upper, lower) pair: [{"upper", "lower", "exit"
    (the first exit that says it), "from", "to"}], sorted by the ids. A one-way exit counts as the pair as much as a pair of exits.
    A room the spaces cut off from the world frame takes its ways up and down to the spaces' front rooms (bake/spaces.py cut_off_ways(),
    `way_in`: way_in_of()), as the height solve does."""
    seen = {}
    for i in sorted(world, key=int):
        for direction, targets, _ in rooms[i]["exits"]:
            if direction not in ("up", "down"):
                continue
            for j in targets:
                if j not in world or j == i:
                    continue
                key = (j, i) if direction == "up" else (i, j)
                if key not in seen:
                    seen[key] = {"upper": key[0], "lower": key[1], "exit": direction, "from": i, "to": j}
    for i, ways in cut_off_ways(rooms, world, way_in).items():
        for direction, j, _flags in ways:
            if direction in ("up", "down"):
                key = (j, i) if direction == "up" else (i, j)
                seen.setdefault(key, {"upper": key[0], "lower": key[1], "exit": direction, "from": i, "to": j})
    return [seen[k] for k in sorted(seen, key=lambda k: (int(k[0]), int(k[1])))]


def story_hand(path, rooms):
    """The hand's height statements (SPEC section 5): (valid ones, rows for heights.json `statements` of those that are not
    valid). A statement is refused, and listed with held false, when it has no id or a repeated one, a kind or rooms that do
    not fit, no reason, author or date ("no reason"), or a room the map has not ("no such room"). The ids, one registry for the file
    across every kind, and the kinds are checked by hand_layers.read(), which stops the bake on a repeated or missing id."""
    valid, refused, rects = [], [], {}
    for raw in hand_layers.statements(path):
        if not isinstance(raw, dict) or raw.get("kind") in ("at", "top"):
            continue                                  # `at` an absolute floor, `top` a room over its neighbours: hand_floors() after the solve
        if raw.get("kind") == "ledge":
            refused.append(story_ledge(raw, rooms, path))
            continue
        if raw.get("kind") == "set_in":
            good, bad = story_set_in(raw, rooms, rects)
            valid += good
            refused += bad
            continue
        if raw.get("kind") == "storey":
            good, bad = story_storey(raw, rooms)
            valid += good
            refused += bad
            continue
        entry = {"id": str(raw.get("id", "")), "kind": raw.get("kind"), "rooms": [str(r) for r in (raw.get("rooms") or [])],
                 "by_at_least": raw.get("by_at_least"), "storey": bool(raw.get("storey")), "reason": str(raw.get("reason") or ""),
                 "author": str(raw.get("author") or ""), "made": str(raw.get("made") or ""), "request": str(raw.get("request") or "")}
        # FIX.798 step 5: a statement carries the whole ask. A `level` names the room that stays (`anchor`: HS.822's high bank came down to its
        # low one); an `above` may bound the step from over (`by_at_most`: HS.771 asked 3 and got 25).
        if raw.get("anchor") is not None:
            entry["anchor"] = str(raw["anchor"])
        if raw.get("by_at_most") is not None:
            entry["by_at_most"] = raw["by_at_most"]
        count = len(entry["rooms"])
        why = None
        if entry["kind"] not in ("above", "level", "share") or (entry["kind"] != "share" and count != 2) or count < 2 or len(set(entry["rooms"])) != count:
            why = "malformed"
        elif entry["by_at_least"] is not None and not isinstance(entry["by_at_least"], (int, float)):
            why = "malformed"
        elif "by_at_most" in entry and (entry["kind"] != "above" or not isinstance(entry["by_at_most"], (int, float))
                                       or entry["by_at_most"] < (entry["by_at_least"] if entry["by_at_least"] is not None else 0.0)):
            why = "malformed"
        elif entry["kind"] == "level" and entry.get("anchor") not in entry["rooms"]:
            why = "no anchor"                         # which room stays is the ask: a level without it is listed, never met at the middle
        elif not hand_layers.provenance_ok(entry):
            why = "no reason"
        elif any(r not in rooms for r in entry["rooms"]):
            why = "no such room"
        if why:
            refused.append(dict(entry, held=False, why=why))
        else:
            valid.append(entry)
    return valid, refused


def story_storey(raw, rooms):
    """A hand `storey` statement (heights_hand.json; the editor's `mstorey N`, FEAT.81): {id, kind "storey", rooms [X], storey N, reason,
    author, made}: room X stands on storey N of the world frame, whatever MMapper's storey or the layers say (story_storeys() gives it that
    storey with the reason `hand:<id>`, never dropped to the land). ([entry], []) or ([], [the refused row])."""
    entry = {"id": str(raw.get("id", "")), "kind": "storey", "rooms": [str(r) for r in (raw.get("rooms") or [])], "to": raw.get("storey"),
             "by_at_least": None, "storey": True, "reason": str(raw.get("reason") or ""), "author": str(raw.get("author") or ""),
             "made": str(raw.get("made") or ""), "request": str(raw.get("request") or "")}
    why = None
    if len(entry["rooms"]) != 1 or isinstance(entry["to"], bool) or not isinstance(entry["to"], int):
        why = "malformed"
    elif not hand_layers.provenance_ok(entry):
        why = "no reason"
    elif entry["rooms"][0] not in rooms:
        why = "no such room"
    if why:
        return [], [dict(entry, held=False, why=why)]
    return [entry], []


def story_ledge(raw, rooms, path):
    """A hand `ledge` statement (heights_hand.json; FEAT.91 package 9): it states sides, not floors, so it is no part of the solve; its
    faces and its open side's fall are hand cliffs (tools/side_facts.py ledge_facts()). Its row for heights.json `statements`: held
    where its hand cliffs are made (the statement whole, its rooms on the map), why "sides" (the editor's mheight reads it)."""
    from bake import side_facts as sf
    row = {"id": str(raw.get("id", "")), "kind": "ledge", "rooms": [str(r) for r in (raw.get("rooms") or [])],
           "reason": str(raw.get("reason") or ""), "author": str(raw.get("author") or ""), "made": str(raw.get("made") or ""),
           "request": str(raw.get("request") or "")}
    cliffs = [f for _r, _l, f in sf.ledge_facts(path) if f.get("basis") == "ledge " + row["id"]]
    if not row["id"]:
        return dict(row, held=False, why="no id")
    if not cliffs:
        return dict(row, held=False, why="malformed" if hand_layers.provenance_ok(row) else "no reason")
    if any(r not in rooms for r in row["rooms"]):
        return dict(row, held=False, why="no such room")
    return dict(row, held=True, why="sides", cliffs=len(cliffs))


def story_storeys(rooms, world, links, statements, keep=(), zero=(), rock_from=None):
    """Which rooms of the world frame stand off storey 0, and why (SPEC section 4). Returns (storeys, dropped): storeys
    {id: {"storey", "reason", "origin"}} for the rooms that are off storey 0 (the layout's storey where it has a reason, a
    hand statement's where it gives one), dropped [{"room", "was", "name"}] for the rooms the layers put off storey 0 without
    a reason, which the client sets to storey 0. The reasons: (a) the way up or down leads to a room of another storey whose
    rect overlaps this one's (`stacked:<id>`, origin layout); (b) the upper end of an up exit, above storey 0, whose name or
    description says flet, talan, tree house, platform, tower, battlements, rampart, wall walk, in/on/up a tree or in the
    branches (`words:<word>:<name|description>`, origin bake rule); (e) over a TUNNEL or CAVERN room of its own cell on a storey under
    it (`rock:<id>`, origin bake rule; the client's HeightStory.on_rock()); (c) a hand statement with storey true or of kind storey (`hand:<id>`; (f) below); (d) a
    member of a group, the rooms joined by compass exits on one storey, of which another member is stacked, decided or hand-kept (`group:<id>`);
    `keep`: [{"room", "storey", "reason", "origin"}], the rooms a decision keeps where they are (SPEC, decisions after the spec)."""
    by_room = collections.defaultdict(list)
    for link in links:
        by_room[link["upper"]].append(link)
        by_room[link["lower"]].append(link)
    kept = {str(k["room"]): k for k in keep}
    forced = {str(k["room"]) for k in zero}               # the decisions that name a room for storey 0 (bake.json heights.storey_zero)
    storeys, dropped = {}, []
    # (e) the rooms of rock under a cell: a room over a TUNNEL or CAVERN room of its own cell keeps its storey, on the rock's lid (the client's
    # HeightStory.on_rock(), height/rooms 05cc3e9d6: 745 Woody Slope over the Abandoned Dwarven Mine, 545)
    # (rock_from: the rooms that may be that rock, the world's and the miniatures' drawn in it; the world's by default)
    rock_under = collections.defaultdict(list)
    for j in (rock_from if rock_from is not None else world):
        if rooms[j].get("terrain") in ("TUNNEL", "CAVERN"):
            w_, s_, ww_, hh_ = rect_of(rooms[j])[:4]
            rock_under[(int(math.floor(w_ + ww_ / 2.0 + 0.5)), int(math.floor(s_ + hh_ / 2.0 + 0.5)))].append((rooms[j]["z"], j))
    for i in sorted(world, key=int):
        z = rooms[i]["z"]
        if z == 0:
            continue
        # (e) first: the rock under it holds it over the rock whatever a decision for storey 0 says (745's 'higher land' of 2026-10-16
        # opened the mine's rock; the client keeps the storey: HeightStory.on_rock())
        w_, s_, ww_, hh_ = rect_of(rooms[i])[:4]
        under = sorted(j for zz, j in rock_under.get((int(math.floor(w_ + ww_ / 2.0 + 0.5)), int(math.floor(s_ + hh_ / 2.0 + 0.5))), ())
                       if zz < z and j != i)
        if under:
            storeys[i] = {"storey": z, "reason": "rock:%s" % under[0], "origin": "bake rule", "was": z}
            continue
        if i in forced:
            dropped.append({"room": i, "was": z, "name": rooms[i]["name"]})
            continue
        reason = None
        for link in by_room[i]:
            other = link["lower"] if link["upper"] == i else link["upper"]
            if rooms[other]["z"] != z and rects_overlap(rect_of(rooms[i]), rect_of(rooms[other])):
                reason = ("stacked:%s" % other, "layout")
                break
        if reason is None and z > 0 and any(link["upper"] == i for link in by_room[i]):
            for where, text in (("name", rooms[i]["name"]), ("description", rooms[i]["desc"])):
                found = STORY_WORDS.search(text)
                if found:
                    reason = ("words:%s:%s" % (found.group(0).lower(), where), "bake rule")
                    break
        if reason is None and i in kept:
            reason = ("decided:%s" % kept[i]["reason"], kept[i].get("origin", "decision"))
        if reason is not None:
            storeys[i] = {"storey": z, "reason": reason[0], "origin": reason[1], "was": z}
        else:
            dropped.append({"room": i, "was": z, "name": rooms[i]["name"]})
    for statement in statements:
        if statement["kind"] == "above" and statement["storey"]:
            upper, lower = statement["rooms"]
            if upper in world and lower in world:
                base = storeys[lower]["storey"] if lower in storeys else 0
                storeys[upper] = {"storey": base + 1, "reason": "hand:%s" % statement["id"], "origin": "hand", "was": rooms[upper]["z"]}
    for statement in statements:
        # (f) the hand's storey (`mstorey N`): the room on storey N, after every rule; on storey 0 it stands on the land
        if statement["kind"] == "storey" and statement["rooms"][0] in world:
            room, to = statement["rooms"][0], int(statement["to"])
            dropped[:] = [entry for entry in dropped if entry["room"] != room]
            storeys.pop(room, None)
            if to != 0:
                storeys[room] = {"storey": to, "reason": "hand:%s" % statement["id"], "origin": "hand", "was": rooms[room]["z"]}
            elif rooms[room]["z"] != 0:
                dropped.append({"room": room, "was": rooms[room]["z"], "name": rooms[room]["name"]})
    # (d) The group (SPEC, decisions after the spec, 4): rooms joined by compass exits on one layout storey change storey together.
    # A group keeps its storey where a member is really stacked, kept by a decision or by a hand statement (not by its words alone); the
    # other members take it with `group:<the member that holds it>`. A group with no such member goes to storey 0 whole.
    # (a room the hand puts on storey 0, as one a decision does, is in no group: no holder gives it its layout storey back, FIX.316 BC-1)
    hand_zero = {s["rooms"][0] for s in statements if s["kind"] == "storey" and s["rooms"][0] in world and int(s["to"]) == 0}
    off = {i for i in world if rooms[i]["z"] != 0 and i not in forced and i not in hand_zero}
    joined = collections.defaultdict(set)
    for i in off:
        for direction, targets, _ in rooms[i]["exits"]:
            if direction in ("north", "east", "south", "west"):
                for j in targets:
                    if j in off and j != i and rooms[j]["z"] == rooms[i]["z"]:
                        joined[i].add(j)
                        joined[j].add(i)
    seen = set()
    for start in sorted(off, key=int):
        if start in seen:
            continue
        group, todo = [], [start]
        seen.add(start)
        while todo:
            at = todo.pop()
            group.append(at)
            for other in joined[at]:
                if other not in seen:
                    seen.add(other)
                    todo.append(other)
        # Only a member really stacked (reason a), kept by a decision (storey_keep) or by a hand statement holds the group: words alone do not
        # (the user, via the coordinator, 2026-10-17: round 1 item 1; a worded flet keeps its own storey, its neighbours do not follow).
        holders = sorted((i for i in group if i in storeys and storeys[i]["was"] == rooms[i]["z"]
                          and storeys[i]["reason"].split(":")[0] in ("stacked", "decided", "hand")),
                         key=lambda i: (not storeys[i]["reason"].startswith("stacked:"), int(i)))
        if not holders:
            continue
        for i in group:
            if i not in storeys:
                storeys[i] = {"storey": rooms[i]["z"], "reason": "group:%s" % holders[0], "origin": "bake rule", "was": rooms[i]["z"]}
    return storeys, [entry for entry in dropped if entry["room"] not in storeys]


def story_squeeze(rooms, world, storeys, dropped):
    """A room the story drops onto storey 0 may land on a cell another room of storey 0 holds (round 3): two rooms of one rectangle share the
    land under it, and the way up between them lifts both. Such a room is squeezed with the occupant into halves of the cell, the dropped
    room on the side of its compass exits and the occupant on the other, each half with a floor of its own on the fine grid. Where no
    squeeze fits (several occupants, a room that is not a whole cell, both halves wanted by exits) the room keeps its storey with the
    reason `occupied:<room>`. Changes `rooms[...]["rect"]`, `storeys` and `dropped` in place. Returns (squeezed [{"room", "rect",
    "with"}], occupied [{"room", "storey", "with"}])."""
    dropped_ids = {entry["room"] for entry in dropped}
    held = collections.defaultdict(list)                 # cell -> rooms of storey 0 whose rect covers it
    for i in world:
        if i in dropped_ids or rooms[i]["z"] != 0:
            continue
        west, south, wide, deep = rect_of(rooms[i])
        for cx in range(int(math.floor(west + 0.5)), int(math.floor(west + wide - 1e-9 + 0.5)) + 1):
            for cy in range(int(math.floor(south + 0.5)), int(math.floor(south + deep - 1e-9 + 0.5)) + 1):
                held[(cx, cy)].append(i)
    whole = lambda r: abs(r[2] - 1.0) < 1e-9 and abs(r[3] - 1.0) < 1e-9 and abs(r[0] + 0.5 - round(r[0] + 0.5)) < 1e-9 and abs(r[1] + 0.5 - round(r[1] + 0.5)) < 1e-9
    opposite = {"north": "south", "south": "north", "east": "west", "west": "east"}

    def compass(i):
        found = collections.Counter()
        for direction, targets, flags in rooms[i]["exits"]:
            if direction in opposite and "NO_EXIT" not in flags:
                found[direction] += len(targets)
        return found

    squeezed, occupied, done = [], [], []
    for entry in sorted(dropped, key=lambda e: (len(e["room"]), e["room"])):
        d = entry["room"]
        rd = rect_of(rooms[d])
        cells = [(cx, cy) for cx in range(int(math.floor(rd[0] + 0.5)), int(math.floor(rd[0] + rd[2] - 1e-9 + 0.5)) + 1)
                 for cy in range(int(math.floor(rd[1] + 0.5)), int(math.floor(rd[1] + rd[3] - 1e-9 + 0.5)) + 1)]
        there = []
        for cell in cells:
            for i in held[cell]:
                if i not in there and rects_overlap(rd, rect_of(rooms[i])):
                    there.append(i)
        if not there:
            for cell in cells:
                held[cell].append(d)
            done.append(d)
            continue
        occupant = there[0]
        ro = rect_of(rooms[occupant])
        fit = None
        if len(there) == 1 and whole(rd) and whole(ro) and rd == ro:
            mine, theirs = compass(d), compass(occupant)
            for side in sorted(opposite, key=lambda k: (-mine[k], ("north", "east", "south", "west").index(k))):
                if mine[opposite[side]] == 0 and theirs[side] == 0:
                    fit = side
                    break
        if fit is None:
            storeys[d] = {"storey": entry["was"], "reason": "occupied:%s" % occupant, "origin": "bake rule", "was": entry["was"]}
            occupied.append({"room": d, "storey": entry["was"], "with": occupant, "name": rooms[d]["name"]})
            continue
        west, south = rd[0], rd[1]
        halves = {"north": ((west, south + 0.5, 1.0, 0.5), (west, south, 1.0, 0.5)), "south": ((west, south, 1.0, 0.5), (west, south + 0.5, 1.0, 0.5)),
                  "east": ((west + 0.5, south, 0.5, 1.0), (west, south, 0.5, 1.0)), "west": ((west, south, 0.5, 1.0), (west + 0.5, south, 0.5, 1.0))}
        rooms[d]["rect"], rooms[occupant]["rect"] = halves[fit]
        squeezed.append({"room": d, "rect": list(halves[fit][0]), "with": occupant, "side": fit})
        squeezed.append({"room": occupant, "rect": list(halves[fit][1]), "with": d, "side": opposite[fit]})
        done.append(d)
    dropped[:] = [entry for entry in dropped if entry["room"] not in {o["room"] for o in occupied}]
    return squeezed, occupied


def apply_story_storeys(rooms, storeys, dropped):
    """Stands the rooms where the story puts them: the dropped on storey 0, a hand statement's room on its storey (the layout's
    storey kept as `storey_was`). The bake's land is made of the rooms of storey 0 only."""
    for entry in dropped:
        rooms[entry["room"]]["storey_was"] = entry["was"]
        rooms[entry["room"]]["z"] = 0
    for i, entry in storeys.items():
        if rooms[i]["z"] != entry["storey"]:
            rooms[i]["storey_was"] = rooms[i]["z"]
            rooms[i]["z"] = entry["storey"]


def read_elevation_entries(folder):
    """The `elevation` of every room entry of the hand's and the readings' overlays (never pandora_seed.json): [(file,
    overlay key, value)], sorted. Zero (keep it on its level) is kept: it is counted, not a step."""
    entries = []
    for name in (hand_layers.LAYERS[layer][0] for layer in ("layout", "readings")):
        data = hand_layers.read(os.path.join(folder, name))       # a missing one is quiet, a broken one stops the bake
        for key, room in sorted((data.get("rooms") or {}).items()):
            if isinstance(room, dict) and isinstance(room.get("elevation"), (int, float)) and not isinstance(room.get("elevation"), bool):
                entries.append((name, key, float(room["elevation"])))
    return entries


def story_clues(entries, id_of_key, land, links, outcomes=None):
    """The overlays' `elevation` entries of rooms on the land as steps of the solve: X lifted by e is X above a room it
    has a way down to by e (e > 0), a room sunk by e is under a room it has a way up to by |e|. Returns (clues
    [{"upper", "lower", "need", "origin"}], unpaired [{"room", "file", "key", "elevation", "why"}], zero count). An entry it
    cannot pair (no way up or down in the right direction to a room on the land) is unpaired. `outcomes`, a list: each entry's
    outcome is appended (FIX.832, bake/hand_receipts.py elevation_receipts()): {file, key, value, room, outcome, why, pairs}, the outcome
    "clue" (its pairs go to the solve), "taken" (zero: kept on its level), "moved" (unpaired: kept on the land's level) or "waiting"
    (no room of the map, or a room off the land: the layout's frame lifts it)."""
    outcomes = [] if outcomes is None else outcomes

    def outcome(name, key, value, room, kind, why="", pairs=()):
        outcomes.append({"file": name, "key": key, "value": value, "room": room, "outcome": kind, "why": why, "pairs": list(pairs)})

    below = collections.defaultdict(list)
    above = collections.defaultdict(list)
    for link in links:
        below[link["upper"]].append(link["lower"])
        above[link["lower"]].append(link["upper"])
    clues, unpaired, zeros = [], [], 0
    for name, key, value in entries:
        room = id_of_key.get(key)
        if room is None:
            outcome(name, key, value, None, "waiting", "no room of this map has the key (tests/test_hand_room_keys.py)")
            continue
        if room not in land:
            outcome(name, key, value, room, "waiting", "the room stands off the land (a space or another storey): its frame lifts it")
            continue
        if abs(value) < 1e-9:
            zeros += 1
            outcome(name, key, value, room, "taken")
            continue
        partners = below[room] if value > 0 else above[room]
        partners = [p for p in partners if p in land]
        if not partners:
            why = "no way down to a room on the land" if value > 0 else "no way up from a room on the land"
            unpaired.append({"room": room, "file": name, "key": key, "elevation": value, "why": why})
            outcome(name, key, value, room, "moved", "kept on the land's level: %s to step from" % why)
            continue
        pairs = []
        for other in sorted(partners, key=int):
            upper, lower = (room, other) if value > 0 else (other, room)
            clues.append({"upper": upper, "lower": lower, "need": abs(value), "origin": "elevation:%s:%s" % (name, key)})
            pairs.append((upper, lower, abs(value)))
        outcome(name, key, value, room, "clue", pairs=pairs)
    return clues, unpaired, zeros


def story_cycles(pairs):
    """The pairs (upper, lower) that lie on a loop of ways that cannot close (a strongly connected group of the graph from
    each upper room to the rooms below it): a set of the pairs. Tarjan, without recursion."""
    graph = collections.defaultdict(list)
    for upper, lower in pairs:
        graph[upper].append(lower)
    index, low, on, stack, group_of, counter = {}, {}, set(), [], {}, [0]
    groups = 0
    for root in sorted(graph, key=lambda r: (0, int(r)) if r.isdigit() else (1, r)):
        if root in index:
            continue
        work = [(root, iter(graph[root]))]
        index[root] = low[root] = counter[0]
        counter[0] += 1
        stack.append(root)
        on.add(root)
        while work:
            node, children = work[-1]
            advanced = False
            for child in children:
                if child not in index:
                    index[child] = low[child] = counter[0]
                    counter[0] += 1
                    stack.append(child)
                    on.add(child)
                    work.append((child, iter(graph[child])))
                    advanced = True
                    break
                if child in on:
                    low[node] = min(low[node], index[child])
            if advanced:
                continue
            work.pop()
            if work:
                parent = work[-1][0]
                low[parent] = min(low[parent], low[node])
            if low[node] == index[node]:
                members = []
                while True:
                    member = stack.pop()
                    on.discard(member)
                    members.append(member)
                    if member == node:
                        break
                groups += 1
                for member in members:
                    group_of[member] = (groups, len(members))
    return {(u, l) for u, l in pairs if u in group_of and l in group_of and group_of[u][0] == group_of[l][0] and group_of[u][1] > 1}


def story_reaches(pairs, start, goal):
    """Whether `goal` lies under `start` by ways down (pairs: (upper, lower))."""
    down = collections.defaultdict(list)
    for upper, lower in pairs:
        down[upper].append(lower)
    seen, queue = {start}, [start]
    while queue:
        room = queue.pop()
        for other in down[room]:
            if other == goal:
                return True
            if other not in seen:
                seen.add(other)
                queue.append(other)
    return False


def story_solve(base, springs, anchor, held, inequalities, unions, shifts=None, passes=3000, tolerance=None, rounds=6, weight=STORY_WEIGHT, slack=STORY_SLACK, free=()):
    """The heights that keep every inequality (SPEC section 4), as small a change from `base` as there is. `base`: {room:
    height}; `springs`: [(a, b, w)] the exits' wires, which keep the rooms round a moved room moving with it (a spring holds
    the *difference* of the two changes: the first solve's own residual is not solved again); `anchor`: the weight of
    each room's pull to its old height; `held`: rooms that do not move; `inequalities`: [(upper, lower, need)], the upper
    FLOOR at least `need` over the lower; `unions`: [[rooms]], each group one level of floors (the `level` and `share`
    statements); `shifts`: {room: floor - height}, what the land does to a room's floor after the solve (the rivers it
    carves, the seats; a former bake's, story_finish()), which the inequalities and the unions allow for. The
    inequalities weigh `weight` when they are broken and nothing when they are kept (the sweeps are Gauss-Seidel); the
    solve aims `slack` past a step and, while a step is still short, runs again with four times the weight, at most
    `rounds` times. `free`: rooms a hand statement names, which move as far as the statements need (no cap, nor the union
    they stand in); every other room moves at most STORY_CAP, and the report's `capped` lists each room that stopped at it
    ({room, wanted, got}: the move the solve wanted at its last sweep and the move it got). Returns (heights {room: height}, report)."""
    shifts = shifts or {}
    tolerance = solver.story_wake() if tolerance is None else tolerance     # (ADR 0260: 1e-6 only in the stored-state trial mode)
    # FIX.661: the nodes in one fixed order, whatever order `base` came in (story_enforce() builds it from a set of str ids, whose
    # order moves with PYTHONHASHSEED): it is the sweeps' order (Gauss-Seidel), each union's first room and the sums' order, so
    # one input solves to the same bits on every run.
    order = sorted(base, key=str)
    node_of = {i: i for i in order}
    members = collections.defaultdict(list)
    for index, group in enumerate(unions):
        name = "u%d" % index
        for room in sorted(group, key=str):
            if room in base:
                node_of[room] = name
    for i in order:
        members[node_of[i]].append(i)
    # A union's rooms stand at heights that make their floors one: room = node + offset (the first room's offset is 0).
    offset = {i: 0.0 for i in base}
    for name, rooms_of in members.items():
        if name.startswith("u"):
            for r in rooms_of:
                offset[r] = shifts.get(rooms_of[0], 0.0) - shifts.get(r, 0.0)
    # Unions that touch a held room are held at its height; two held rooms of one union that differ are a conflict.
    frozen, conflicts = {}, set()
    for name, rooms_of in members.items():
        fixed = [r for r in rooms_of if r in held]
        if fixed:
            frozen[name] = base[fixed[0]] - offset[fixed[0]]
            if any(abs((base[r] + shifts.get(r, 0.0)) - (base[fixed[0]] + shifts.get(fixed[0], 0.0))) > STORY_LEVEL_TOLERANCE for r in fixed):
                conflicts.add(name)
    adjacent = collections.defaultdict(list)           # node -> [(node, weight, offset)]: a pull towards x_other + offset
    for a, b, w in springs:
        if a not in node_of or b not in node_of or node_of[a] == node_of[b]:
            continue
        na, nb = node_of[a], node_of[b]
        c = base[a] - base[b] + offset[b] - offset[a]
        adjacent[na].append((nb, w, c))
        adjacent[nb].append((na, w, -c))
    bound = collections.defaultdict(list)              # node -> [(node, need, +1 upper | -1 lower)]
    for entry in inequalities:
        upper, lower, need = entry[:3]
        factor = entry[3] if len(entry) > 3 else 1.0          # a step limit weighs less than an exit's up or down (the exits win)
        if upper in node_of and lower in node_of and node_of[upper] != node_of[lower]:
            eff = need + shifts.get(lower, 0.0) - shifts.get(upper, 0.0) - offset[upper] + offset[lower]
            bound[node_of[upper]].append((node_of[lower], eff, 1, factor))
            bound[node_of[lower]].append((node_of[upper], eff, -1, factor))
    anchor_sum = {n: anchor * len(rs) for n, rs in members.items()}
    anchor_pull = {n: anchor * sum(base[r] - offset[r] for r in rs) for n, rs in members.items()}
    x = {n: (frozen[n] if n in frozen else sum(base[r] - offset[r] for r in rs) / len(rs)) for n, rs in members.items()}
    start = {n: x[n] for n in x}
    cap = {n: (math.inf if any(r in free for r in rs) else STORY_CAP) for n, rs in members.items()}
    wanted = {}
    reach_low, reach_high = ({n: start[n] - cap[n] for n in x}, {n: start[n] + cap[n] for n in x})
    sweeps_total, used = 0, 0
    w = weight
    dirty = sorted({n for n in bound} | {n for n in members if n.startswith("u")}, key=str)
    kernel = solver.SweepsKernel.make(members, x, anchor_pull, anchor_sum, start, cap, frozen, adjacent, bound, slack, wanted)
    for used in range(rounds + 1):
        sweeps = 0
        if kernel is not None:
            sweeps = kernel.run(dirty, w, tolerance, passes)
            dirty = []
        else:
            sweeps, dirty = solver.active_set(dirty, x, adjacent, anchor_pull, anchor_sum, reach_low, reach_high, passes=passes,
                                              tolerance=tolerance, key=str, frozen=frozen, bound=bound, push=w, slack=slack,
                                              start=start, wanted=wanted)
        sweeps_total += sweeps
        short = [n for n in bound for m, need, side, factor in bound[n] if side > 0 and factor >= 1.0 and x[n] - x[m] < need - STORY_TOLERANCE]
        if not short or used == rounds:
            break
        w *= 4.0
        dirty = sorted({n for n in short} | {m for n in short for m, _, _, _ in bound[n]}, key=str)
    heights = {i: x[node_of[i]] + offset[i] for i in base}
    report = {"nodes": len(members), "unions": len(unions), "springs": len(springs), "inequalities": len(inequalities),
              "sweeps": sweeps_total, "rounds": used, "weight": w, "kernel": "python" if kernel is None else "c",
              "conflicts": sorted(conflicts), "moved": sum(1 for i in base if abs(heights[i] - base[i]) > 0.05),
              "capped": sorted(({"room": r, "wanted": round(wanted[n], 3), "got": round(x[n] - start[n], 3)}
                                for n in wanted if abs(x[n] - start[n]) >= cap[n] - 1e-6 for r in members[n]), key=lambda row: int(row["room"]) if row["room"].isdigit() else 0)}
    if kernel is None:
        from bake import native
        report["kernel_why"] = native.kernel_status("story_sweeps")["why"]
    return heights, report


def story_hold_steps(moved, shifts, steps, inequalities, held, unions, base, free, passes=STEP_HOLD_PASSES):
    """The rule of story_enforce()'s step rounds made exact (FIX.841): a walked step the first solve kept within its limit stays within
    it. The rounds give such a step only a weak bound (a share of an exit's weight, and the solve aims STORY_SLACK past each bound):
    where a full bound of the same rooms aims the other way (16485 at least a storey over 15276 aims 4.9, the step's bound 4.3) or the
    sweeps stop at their passes, the step ended up to 0.35 over (the Redhorn road's 15266-15269, 15267-15275, 15275-15276 at 4.9 against
    rough_step_max 4.6, redhorn_pass_smoke). Here the floors (`moved` + `shifts`) are brought within each step of `steps` [(a, b,
    limit)] and over each full bound of `inequalities` [(upper, lower, need)] (an up or down, a statement, a face: those without a
    weight share) together, alternately, exactly, by the least move: half each, the whole to the free one where the other is held
    (`held`), a union (`unions`) moving as one, and no room further than STEP_HOLD_REACH from where the solve left it unless a hand
    statement names it (`free`: those move as far as needed, as in story_solve()); `base` is not read. In place in `moved`. Where the two cannot both hold, the full bound wins (the exits
    win, as in the rounds) and the step is listed. Returns the report: the steps brought, the steps still over, the largest move."""
    group = {}
    for index, members in enumerate(unions):
        for room in members:
            if room in moved:
                group[room] = index
    members_of = collections.defaultdict(list)
    for room, index in group.items():
        members_of[index].append(room)
    fixed = {room for room in moved if room in held} | {r for i, rs in members_of.items() if any(m in held for m in rs) for r in rs}
    full = [(u, l, need) for u, l, need, *rest in inequalities if not rest and u in moved and l in moved]
    floor = lambda r: moved[r] + shifts.get(r, 0.0)
    start = dict(moved)

    def room_reach(room):
        rs = members_of[group[room]] if room in group else (room,)
        return math.inf if any(r in free for r in rs) else STEP_HOLD_REACH

    def carry(room, by):
        """Move `room` (its union with it) by `by`, as far as its reach from `base` allows; returns the move made."""
        rs = members_of[group[room]] if room in group else (room,)
        reach = room_reach(room)
        lo, hi = start[room] - reach - moved[room], start[room] + reach - moved[room]
        by = min(max(by, lo), hi)
        for r in rs:
            moved[r] += by
        return by

    def apart(a, b, excess):
        """Raise b and lower a until `excess` is gone: half each, or the whole on the free one."""
        if a in fixed and b in fixed or (a in group and b in group and group[a] == group[b]):
            return False
        if a in fixed:
            return abs(carry(b, excess)) > 1e-9
        if b in fixed:
            return abs(carry(a, -excess)) > 1e-9
        made = carry(a, -excess / 2)
        rest = excess + made                           # what a could not take, b takes (and back)
        made_b = carry(b, rest)
        if made_b < rest - 1e-9:
            made += carry(a, -(rest - made_b))
        return abs(made) > 1e-9 or abs(made_b) > 1e-9

    over = lambda: [(a, b, limit) for a, b, limit in steps if abs(floor(b) - floor(a)) > limit + STEP_HOLD_TOLERANCE]
    brought = len(over())
    # The passes visit only the items (the steps, then the full bounds, in that order) a room of which moved since the item was last
    # looked at (R2-C): an item whose rooms stand as they did does nothing again, so the same bits come out as from full passes.
    items = [(0, a, b, limit) for a, b, limit in steps] + [(1, u, l, need) for u, l, need in full]
    at = collections.defaultdict(list)
    for k, (_, x, y, _) in enumerate(items):
        for room in {x, y}:
            for r in (members_of[group[room]] if room in group else (room,)):
                at[r].append(k)
    current = list(range(len(items)))
    for _ in range(passes):
        changed = False
        queued, later, heap = set(current), set(), current
        while heap:
            k = heapq.heappop(heap)
            kind, x, y, limit = items[k]
            mx, my = moved[x], moved[y]
            was = (floor(x), floor(y))
            if kind == 0:
                d = was[1] - was[0]
                aim = limit - floor_quantum(was[0], was[1])     # within its limit as written (float16), not only in floats
                if d > aim + STEP_HOLD_TOLERANCE / 2:
                    changed |= apart(y, x, d - aim)
                elif d < -aim - STEP_HOLD_TOLERANCE / 2:
                    changed |= apart(x, y, -d - aim)
                else:
                    continue
            else:
                short = limit - (was[0] - was[1])
                if short > STORY_TOLERANCE / 2:
                    changed |= apart(y, x, short)
                else:
                    continue
            for room, before in ((x, mx), (y, my)):
                if moved[room] != before:
                    for j in at[room]:
                        if j > k:
                            if j not in queued:
                                queued.add(j)
                                heapq.heappush(heap, j)
                        else:
                            later.add(j)
        if not changed:
            break
        current = sorted(later)
    left = over()
    moves = [abs(moved[r] - start[r]) for r in moved]
    return {"over_before": brought, "over_after": len(left), "left": [[a, b, round(abs(floor(b) - floor(a)), 2)] for a, b, _ in left[:12]],
            "largest_move": round(max(moves), 3) if moves else 0.0}


READINGS_PATH = os.path.join(PROJECT, "data", "overlays", "readings.json")


def overlay_ids(rooms, map_path):
    """{overlay key (`mume:<server id>`, `fp:<fingerprint>`): MMapper id} of the rooms of `rooms` (room_keys.overlay_keys())."""
    from bake import pandora_match
    from bake import keys as room_keys
    keys = room_keys.overlay_keys(pandora_match.load_mmapper(map_path))
    return {key: str(i) for i, key in keys.items() if str(i) in rooms}


def story_begin(rooms, body, left_out, hand_path, elevation_folder=None, id_of_key=None, keep=(), zero=(), fall_cells=(), water_falls=(), canyons=(), stand_in=None, way_in=None,
                under_rivers=()):
    """Decides the story before the first solve: the storeys (and so which rooms stand on the land), the hand's statements,
    the elevation entries as steps. `body - left_out` is the world frame. Rooms the layers put off storey 0 without a reason
    are set to storey 0 here (the client does the same with heights.json `storeys_dropped`: LayoutLand.apply_storeys()),
    those a hand statement gives a storey are lifted off the land. `fall_cells` (bake_facts.gd's, the client's rule): every room that
    steps into a chasm stands its depth over the floor below it (bake/falls.py fall_edges()), an inequality as a hand's `above`.
    `water_falls` ((top, foot, drop, basis), FEAT.137 P3: water_falls_of()): the top of each waterfall over its foot by its drop, an
    inequality of the solve (story["water_fall_edges"]; rows in story["water_falls"]). `stand_in`: gem_nodes.rekey_statements(). `way_in`: story_links().
    `under_rivers`: the rivers under a deck (bake_facts.gd `under`, the settle's: LayoutLand.rivers_under() and hand_river_under()), which
    share their bridge's cell and so stand off the land: a statement naming one is the keeper's (river_under_kept()), not refused.
    Returns the story dict."""
    world = {i for i in rooms if i in body and i not in left_out}
    links = story_links(rooms, world, way_in)
    statements, refused = gem_nodes.rekey_statements(*story_hand(hand_path, rooms), stand_in)      # a room of an AWAY gem's space names its bed's node
    storeys, dropped = story_storeys(rooms, world, links, statements, keep, zero, rock_from={i for i in rooms if i in body})
    squeezed, occupied = story_squeeze(rooms, world, storeys, dropped)
    apply_story_storeys(rooms, storeys, dropped)
    land = {i for i in world if rooms[i]["z"] == 0}
    stacked = lambda link: rects_overlap(rect_of(rooms[link["upper"]]), rect_of(rooms[link["lower"]]))
    enforced = [link for link in links if link["upper"] in land and link["lower"] in land and not stacked(link)]
    pairs = [(link["upper"], link["lower"]) for link in enforced]
    cycle = story_cycles(pairs)
    clue_rows, unpaired, zeros, elevation_outcomes = [], [], 0, []
    if elevation_folder is not None and id_of_key:
        clue_rows, unpaired, zeros = story_clues(read_elevation_entries(elevation_folder), id_of_key, land, links, elevation_outcomes)
    needs = {}
    for link in enforced:
        key = (link["upper"], link["lower"])
        if key not in cycle:
            needs[key] = {"need": story_step(rooms[key[0]], rooms[key[1]]), "origin": ["exit"], "link": link}
            upper, lower = rooms[key[0]], rooms[key[1]]
            if (upper.get("terrain") not in STORY_INDOOR and lower.get("terrain") not in STORY_INDOOR
                    and rects_touch(rect_of(upper), rect_of(lower)) and needs[key]["need"] < STORY_UPDOWN_LEAST):
                needs[key]["words"] = needs[key]["need"]
                needs[key]["need"] = STORY_UPDOWN_LEAST
                needs[key]["origin"].append("updown_least")
    link_of = {(l["upper"], l["lower"]): l for l in links}
    for clue in clue_rows:
        key = (clue["upper"], clue["lower"])
        if key in cycle or key not in link_of:
            continue
        entry = needs.setdefault(key, {"need": clue["need"], "origin": [], "link": link_of[key]})
        entry["need"] = max(entry["need"], clue["need"])
        entry["origin"].append(clue["origin"])
    # The statements. An exit wins: a statement the ways up and down contradict is not held, and is not in the solve.
    results, edges, unions, canyon_sets = list(refused), [], [], [{str(r) for r in members} for members in canyons]
    exit_pairs = [k for k in needs]
    for statement in statements:
        row = dict(statement, held=None, why="")
        if statement["kind"] == "storey":
            # held where the room is of the world frame and stands on the storey stated (story_storeys() put it there)
            room = statement["rooms"][0]
            row.update(held=room in world and rooms[room]["z"] == int(statement["to"]), why="storey")
            results.append(row)
            continue
        x_room, y_room = statement["rooms"][0], statement["rooms"][1]
        if statement.get("set_in") and any(r not in land for r in statement["rooms"]):
            continue                                  # a set_in's order to a room off the land (a stacked room, a miniature's): the side facts' face alone
        off = [r for r in statement["rooms"] if r not in land and not (statement["storey"] and r in storeys)]
        if off and river_under_kept(statement, off, under_rivers):
            # a river under a deck (8552 under A Creaking Bridge 8537, MAPEDIT.1312): its floor is the settle's (the water level of its ends
            # less RIVER_DIP), so the statement is held after the settle by keep_statements(), which moves its free end; verify reads it back
            if statement["kind"] == "above":
                edges.append((x_room, y_room, float(statement["by_at_least"]) if statement["by_at_least"] is not None else STORY_STEP_DEFAULT,
                              statement["id"]))
            else:
                unions.append(list(statement["rooms"]))
                row["union"] = True
            row.update(held=True, why=RIVER_UNDER_KEPT)
        elif off:
            row.update(held=False, why="not on the land of the world frame")
        elif statement["kind"] == "above" and statement["storey"]:
            row.update(held=True, why="storey")
        elif statement["kind"] == "above":
            if story_reaches(exit_pairs, y_room, x_room):
                row.update(held=False, why="statement_vs_exit")
            else:
                by = float(statement["by_at_least"]) if statement["by_at_least"] is not None else STORY_STEP_DEFAULT
                edges.append((x_room, y_room, by, statement["id"]))
        else:   # (`canyons`, each canyon body's members: a body owns its floors, FEAT.227; a share made Deep Canyon 115322-327 one floor)
            ends, owned = statement["rooms"], any(len(set(statement["rooms"]) & body) > 1 for body in canyon_sets)
            if owned or any(story_reaches(exit_pairs, a, b) or story_reaches(exit_pairs, b, a) for a in ends for b in ends if a != b):
                row.update(held=False, why="canyon_body" if owned else "statement_vs_exit")
            else:
                unions.append(list(ends))
                row["union"] = True
        results.append(row)
    # the chasms (bake/falls.py): the rule's own inequalities, after the hand's; an exit that says otherwise wins, as over a statement
    from bake.falls import fall_edges, fall_groups
    falls = [e for e in fall_edges(fall_groups(rooms, fall_cells), land) if not story_reaches(exit_pairs, e[1], e[0])] if fall_cells else []
    edges += falls
    fall_rows, water_edges = story_water_falls(water_falls, land, exit_pairs)
    merged = []
    for group in unions:
        group = set(group)
        for other in [m for m in merged if m & group]:
            group |= other
            merged.remove(other)
        merged.append(group)
    story = {"world": world, "links": links, "land": land, "enforced": enforced, "cycle": cycle, "needs": needs,
             "statement_edges": edges, "fall_edges": len(falls), "water_falls": fall_rows, "water_fall_edges": water_edges, "unions": [sorted(g, key=int) for g in merged], "statements": results,
             "storeys": storeys, "dropped": dropped, "squeezed": squeezed, "occupied": occupied, "unpaired": unpaired, "elevation_zero": zeros,
             "elevation_outcomes": elevation_outcomes, "hand_path": hand_path, "clues": len(clue_rows), "stacked_links": sum(1 for link in links if stacked(link))}
    return story


## A statement naming a river under a deck (off the land, in its bridge's cell) is held after the settle (keep_statements()), not in the solve.
RIVER_UNDER_KEPT = "kept after the settle: a river under a deck"


def river_under_kept(statement, off, under_rivers):
    """Whether hand statement `statement`, whose rooms `off` stand off the land, is the keeper's (story_begin()): every room off the land is a
    river under a deck (`under_rivers`), the statement an `above`, `level` or `share` (not a storey, not a set_in's face). A river under a
    bridge shares the deck's cell, so the story put it off the land, and its statements were refused as "not on the land of the world frame":
    HS.771/772 (MAPEDIT.1312) left Mountain River 8552 under 8553, its water falling east into the mountain against the user's chain."""
    return (bool(off) and all(r in under_rivers for r in off) and not statement.get("storey") and not statement.get("set_in")
            and statement["kind"] in ("above", "level", "share"))


DIP_LIMIT = 1.0                        # a room is not below both its walked neighbours by more than this unless its words say so (review 18, 8201; the user's 2)
DIP_TARGET = 0.5                       # and it is raised to this far under the lower one
DIP_WORDS = re.compile(r"\b(?:dips?|hollows?|pits?|fords?|basins?|depressions?|rills?|gullys?|gullies|gulch|ravines?|chasms?|gorges?|canyons?|"
                       r"craters?|sinks?|troughs?|dells?|dales?|bottom|valleys?|creeks?|streams?|brooks?|rivers?|lakes?|pools?|ponds?|"
                       r"marsh|bogs?|swamps?|fens?|moats?|ditch(?:es)?|trenches|trench|holes?|wells?|shafts?|sunken|low-lying|drops? (?:down|away))\b")
DIP_TERRAIN = {"TUNNEL", "CAVERN", "INDOORS", "CITY", "UNDERWATER"}


def story_dips(rooms, moved, limits, held, inequalities, rounds=4):
    """Review 18 (8201 Under the Cliff): along the walked chains a room's floor is not below BOTH of two walked neighbours by more than
    DIP_LIMIT unless its words say a dip (hollow, ford, valley, ...) or it is water, a cave or a held room. Raised in place to DIP_LIMIT
    under the lower neighbour, never over what an up or down above it allows. Returns the count raised."""
    adjacent = collections.defaultdict(set)
    for a, b, _limit in limits:
        if a in moved and b in moved:
            adjacent[a].add(b)
            adjacent[b].add(a)
    cap = collections.defaultdict(list)
    for entry in inequalities:
        upper, lower, need = entry[:3]
        if upper in moved and lower in moved:
            cap[lower].append((upper, need))
    order = [i for i, near in adjacent.items() if len(near) >= 2 and i not in held and rooms[i]["terrain"] not in WATERY
             and rooms[i]["terrain"] not in DIP_TERRAIN and not DIP_WORDS.search((rooms[i]["name"] + " " + rooms[i]["desc"]).lower())]
    start = {i: moved[i] for i in order}

    def window(i):
        """(the floor it is raised to, twice) where it dips; no bound where it does not."""
        low = min(moved[n] for n in adjacent[i])
        if moved[i] < low - DIP_LIMIT - 0.01:
            value = low - DIP_TARGET
            for upper, need in cap.get(i, ()):
                value = min(value, moved[upper] - need)
            if value > moved[i] + 0.01:
                return value, value
        return -math.inf, math.inf
    solver.settle(order, moved, window, passes=rounds)
    return sum(1 for i in order if moved[i] != start[i])        # (a room is only ever raised)


def story_listen(silent, story, height, neighbours, moved, before, limits, shifts, decks, passes=200):
    """The hand's silent rooms (heights.silent, FEAT.122) after the story's solve, which none of them was in: each moves with the
    rooms round it (the mean of their moves over its exits' wires, as a spring keeps a difference), then within each walked step's
    limit of them where the first solve had it so (story_enforce()'s kept steps), then over or under them as its ups and downs and
    the hand's statements need: the silent room alone moving, the exits last (they win). In place in `moved` and `before`. Returns
    the report's rows."""
    sh = shifts or {}
    drift = STEP_DRIFT if WALK_FLOOR_RULES else 0.0
    order = sorted((i for i in silent if i in story["land"] and i in height), key=int)
    for i in order:
        before[i] = moved[i] = height[i]
    # the moves: each silent room's the weighted mean of the moves of the rooms round it (springs that keep a difference)
    pulls = {i: [(j, 0.0, w) for j, _, w in neighbours.get(i, []) if j in moved] for i in order}
    change = {i: 0.0 for i in order}
    for i in order:
        for j, _, _ in pulls[i]:
            if j not in change:
                change[j] = moved[j] - before[j]
    solver.gauss_seidel_parts([i for i in order if pulls[i]], change, pulls, None, sweeps=passes, tolerance=1e-6, mean=True)    # a part's own stop (ADR 0260)
    for i in order:
        moved[i] = before[i] + change[i]
    floor = lambda j: moved[j] + sh.get(j, 0.0)
    bounds = [(u, l, e["need"]) for (u, l), e in story["needs"].items()]
    bounds += [(x, y, by) for x, y, by, _ in story["statement_edges"] if x not in decks]
    bounds += [(x, y, by) for x, y, by, _ in story.get("water_fall_edges") or ()]
    rows = []
    for i in order:
        low, high = -math.inf, math.inf
        for a, b, limit in limits:
            if i in (a, b):
                j = b if a == i else a
                if j in moved and abs(before[j] + sh.get(j, 0.0) - before[i] - sh.get(i, 0.0)) <= limit + drift:
                    low, high = max(low, floor(j) - limit), min(high, floor(j) + limit)
        value = moved[i] + sh.get(i, 0.0)
        value = (low + high) / 2 if low > high else min(max(value, low), high)
        need_low, need_high = -math.inf, math.inf
        for upper, lower, need in bounds:
            if upper == i and lower in moved:
                need_low = max(need_low, floor(lower) + need)
            elif lower == i and upper in moved:
                need_high = min(need_high, floor(upper) - need)
        value = (need_low + need_high) / 2 if need_low > need_high else min(max(value, need_low), need_high)
        moved[i] = value - sh.get(i, 0.0)
        rows.append({"room": i, "was": round(before[i], 2), "now": round(moved[i], 2),
                     "short": need_low > need_high + STORY_TOLERANCE})
    return rows


def story_enforce(story, rooms, height, neighbours, solve, spaces, body, left_out, shifts=None, weight=STORY_WEIGHT, clock=None, solves=None):
    """The first solve's last step: the rooms' heights moved so that every up and down is up and down (SPEC section 4).
    `height` (and the first solve's copy in `solve["first"]`, which the land outside the knowledge layer's areas is made of)
    change in place. Held rooms stand: the river's channel and any water room, a built group's rooms (flat_clusters(): one
    level), the front Portal's outside room of each space a hand stood on its floor. The hand's silent rooms
    (solve["silent"], heights.silent) are in no room's solve: each is placed after it from the rooms round it (story_listen()).
    Returns a report with `held` (room -> why). `clock` (bake/common.py Clock, or None): each part lapped on it; `solves` (a list, or None):
    each story_solve()'s (sweeps, rounds) appended (print only)."""
    lap = clock.lap if clock is not None else (lambda name: None)
    note = solves.append if solves is not None else (lambda row: None)
    flows = solve.get("flows") or []
    channel = {i for pair in flows for i in pair}
    clusters = flat_clusters(rooms, height, body, left_out)
    cluster_of = {room: index for index, (group, _) in enumerate(clusters) for room in group}
    held = {}
    for i in story["land"]:
        if rooms[i]["terrain"] in WATERY:
            held[i] = "water"
        elif i in channel:
            held[i] = "held"
        elif i in cluster_of:
            held[i] = "flat_group"
    for space in spaces.values():
        if space.get("stands_front") and space.get("front") in story["land"]:
            held.setdefault(space["front"], "held")
    silent = solve.get("silent") or {}
    base = {i: height[i] for i in story["land"] if i in height and i not in silent}
    near = set()
    for link in story["links"]:
        a, b = rooms[link["upper"]], rooms[link["lower"]]
        if max(abs(a["x"] - b["x"]), abs(a["y"] - b["y"])) <= STORY_NEAR:
            near.add((link["upper"], link["lower"]))
            near.add((link["lower"], link["upper"]))
    springs = []
    for a, rest in neighbours.items():
        for b, _, w in rest:
            if a in base and b in base and int(a) < int(b) and (a, b) not in near:
                springs.append((a, b, w))
    inequalities = [(u, l, e["need"]) for (u, l), e in story["needs"].items() if u in base and l in base]
    # a statement over a bridge or a deck is the keeper's (keep_statements(), after the settle stands the deck at its banks): the solve would lift
    # the deck and its banks with it, where the hand's way is to lower what stands under it (HS.9, the coordinator 2026-10-17)
    decks = story.get("settle_floors") or set()
    inequalities += [(x, y, by) for x, y, by, _ in story["statement_edges"] if x in base and y in base and x not in decks]
    water_falls = story.get("water_fall_edges") or ()          # FEAT.137 P3, bake/water_falls.py (rooms of water are held: the water stage keeps them)
    # a standing fall, hill face, canyon wall, sea cliff, hand drop; a hand face line (FIX.798 call C: side_hand.faces_across()) whatever the
    # first solve gave, its two rooms a hand statement's (no cap, no reach: "Just move whatever is needed wherever needed, esp if I asked to do so")
    face_rows = [(u, l, by) for u, l, by in solve.get("faces_across") or () if u in base and l in base]
    bounds = {"fall": [(x, y, by) for x, y, by, _ in water_falls if x in base and y in base],
              "hill_face": landform_field.face_rows(solve.get("faces"), base), "canyon_wall": landform_field.canyon_rows(solve.get("canyon_faces"), base),
              "sea_cliff": sea_cliffs.story_rows(solve, rooms, base), "hand_drop": area_solve.drop_rows(solve.get("drops_across"), base),
              "hand_face_line": face_rows}
    for rows_ in bounds.values():
        inequalities += rows_
    free = {r for x, y, _, _ in list(story["statement_edges"]) + list(water_falls) for r in (x, y)} | {r for g in story["unions"] for r in g} | {r for u, l, _ in face_rows for r in (u, l)}
    unions = [g for g in story["unions"] if all(r in base for r in g)]
    before = {a: base[a] for a in base}
    limits = solve.get("limits") or []
    over = lambda h: sum(1 for a, b, limit in limits if a in h and b in h and abs(h[b] - h[a]) > limit + 0.01)
    # FIX.798 step 5: the room a `level` statement names to stay is held, so its union stands at its height (HS.822: the high bank stays, the low
    # one comes up to it; story_hand() refuses a level without one)
    for row in story.get("statements") or ():
        if row.get("kind") == "level" and row.get("union") and row.get("anchor") in base:
            held.setdefault(row["anchor"], "anchor")
    lap("setup")
    moved, report = story_solve(base, springs, 0.22, set(held), inequalities, unions, shifts, weight=weight, free=free)
    note((report["sweeps"], report["rounds"]))
    lap("story_solve")
    # A step the first solve kept within its limit stays within it (round 1, item 4): the ups push neighbours apart, and the
    # solve above has only springs for the walked steps. Each step that was within its limit before and is over it now becomes
    # a pair of inequalities (neither room more than the limit over the other), and the solve is made again, a few rounds.
    sh_all = shifts or {}
    # Rules batch (the user, 2026-10-17, review 3: 8256 -> 8257 a plain east exit of -15.3): the steps the first solve already left over their
    # limit are brought to it too, as far as a drift goes (STEP_DRIFT over the limit); a bigger gap is a layout's cliff, a hand climb.
    # the first solve clamps many walked steps exactly to their limit: "within it" is tested with the dead band solver.STEP_BAND, a step within it
    # of its limit kept (on the limit), so the grid's step in the heights cannot flip which steps are kept (BAKE.21 noise chaos; ADR 0260)
    drift = STEP_DRIFT if WALK_FLOOR_RULES else 0.0
    kept_steps = [(a, b, limit) for a, b, limit in limits if a in base and b in base and abs(before[b] - before[a]) <= limit + solver.step_band() + drift]
    near_ties = sorted([a, b] for a, b, limit in limits if a in base and b in base and solver.near_tie(abs(before[b] - before[a]) - limit - drift))
    held_steps = set()
    for _ in range(STEP_ROUNDS):
        broken = [(a, b, limit) for a, b, limit in kept_steps if (a, b) not in held_steps
                  and abs((moved[b] + sh_all.get(b, 0.0)) - (moved[a] + sh_all.get(a, 0.0))) > limit + 0.01]
        if not broken:
            break
        for a, b, limit in broken:
            held_steps.add((a, b))
            inequalities.append((a, b, -limit, 0.3))
            inequalities.append((b, a, -limit, 0.3))
        moved, report = story_solve(base, springs, 0.22, set(held), inequalities, unions, shifts, weight=weight, free=free)
        note((report["sweeps"], report["rounds"]))
    lap("step_rounds")
    report["step_limit_inequalities"] = 2 * len(held_steps)
    report["near_ties"] = {"band": solver.STEP_BAND, "steps": len(near_ties), "first": near_ties[:50]}     # the change log's near ties (ADR 0260)
    # room.floor's read-back (Fable's review 2026-12-03): every bound this solve gives, by kind, so that bake/verify.py
    # guarantee_faults() reads each back from the floors the bake writes last and lists the ones a later pass broke ("upper over lower by
    # at least need"; a kept step: "within need of each other")
    story["guarantees"] = [[kind, u, l, round(float(need), 3)] for kind, rows_ in sorted(bounds.items()) for u, l, need, *_ in rows_] + \
                          [["kept_step", a, b, round(float(limit), 3)] for a, b, limit in kept_steps]
    report["steps_held"] = story_hold_steps(moved, sh_all, kept_steps, inequalities, held, unions, base, free)
    lap("hold_steps")
    report["dips_filled"] = story_dips(rooms, moved, limits, held, inequalities) if WALK_FLOOR_RULES else 0
    lap("dips")
    if silent:
        report["silent"] = story_listen(silent, story, height, neighbours, moved, before, limits, shifts, decks)
        lap("listen")
    first = solve.get("first")
    moves = []
    for i, value in moved.items():
        change = value - before[i]
        if abs(change) > 1e-9:
            height[i] = value
            if first is not None and i in first:
                first[i] += change
            moves.append(abs(change))
    moves.sort()
    after = {i: height[i] for i in before}
    sh = shifts or {}
    short = sorted(((need - (after[u] + sh.get(u, 0.0) - after[l] - sh.get(l, 0.0)), u, l) for u, l, need, *rest in inequalities
                    if not rest and after[u] + sh.get(u, 0.0) - after[l] - sh.get(l, 0.0) < need - STORY_TOLERANCE), reverse=True)
    report.update({"short_after_the_solve": len(short), "shortest": [[u, l, round(m, 2)] for m, u, l in short[:12]], "sea_cliffs": [[u, l, round(need, 2), round(after[u] - after[l], 2)] for u, l, need in solve["sea_cliff_rows"]]})  # (cliff, water, need, got)
    report.update({"held": len(held), "moved_over_0.05": sum(1 for s in moves if s > 0.05),
                   "median_move": round(moves[len(moves) // 2], 3) if moves else 0.0,
                   "p90_move": round(moves[9 * len(moves) // 10], 3) if moves else 0.0,
                   "max_move": round(moves[-1], 3) if moves else 0.0,
                   "steps_over_their_limit": {"before": over(before), "after": over(after)}})
    story["held_why"] = held
    story["solved"] = dict(after)
    story["cluster_of"] = cluster_of
    lap("report")
    return report


def ground_at(fine, box, east, north):
    """The fine grid bilinearly at a place in cells (the grid's points stand at texel centres: SPEC section 1)."""
    rows, columns = fine.shape
    fx = (east - box["west"] + 0.5) * FINE - 0.5
    fy = (box["north"] + 0.5 - north) * FINE - 0.5
    i0, j0 = int(math.floor(fx)), int(math.floor(fy))
    tx, ty = fx - i0, fy - j0
    i0, j0 = min(max(i0, 0), columns - 2), min(max(j0, 0), rows - 2)
    block = fine[j0:j0 + 2, i0:i0 + 2].astype(np.float64)
    return float((block[0, 0] * (1 - tx) + block[0, 1] * tx) * (1 - ty) + (block[1, 0] * (1 - tx) + block[1, 1] * tx) * ty)


def story_floors(story, rooms, fine, fine_rooms, box, fixed=None):
    """Every floor of the story's rooms, as the client reads them: a stamped room's `floor`; a room off storey 0 the ground at
    the centre of its rect (read from the fine grid) plus its storey * 4.6 (SPEC section 4). {room: floor}."""
    floors = {i: float(entry["floor"]) for i, entry in fine_rooms.items()}
    for i, entry in (fixed or {}).items():
        floors[i] = float(entry["floor"])                    # a bridge or a deck: not in the grid, its floor is the ported rule's (step 2a)
    for i, entry in story["storeys"].items():
        west, south, wide, deep = rect_of(rooms[i])
        floors[i] = ground_at(fine, box, west + wide / 2.0, south + deep / 2.0) + entry["storey"] * STORY_STOREY
    return floors


def story_storey_ways(story, rooms, floors):
    """FIX.716 (b): every way up or down with an end off storey 0 climbs its step in its sense ("exits always win"). Those ways are in no
    solve (story_begin()'s `enforced` holds the land's pairs only), and story_floors() stands a room off storey 0 on the ground at its rect's
    middle plus its storey, which may be under the plate of the room its way leads from (22735 In a Tree stood 18.2, under 8425 Small
    Forest's 19.18; 21953 Small Talan under 21952 Large Talan). The end off storey 0 moves, and away from the land only: a room over it
    (storey > 0) rises, one under it (storey < 0) sinks; where neither end moves that way, the end off storey 0 does (an upper under the
    land rises toward it, a lower over it sinks). By at most STORY_CAP a room; a room on storey 0 never moves. `floors` changes in place.
    Returns (moved {room: change}, short [(upper, lower, need, got)] still short after it)."""
    storeys = story.get("storeys") or {}
    rows = [(l["upper"], l["lower"], story_step(rooms[l["upper"]], rooms[l["lower"]])) for l in story.get("links") or ()
            if (l["upper"] in storeys or l["lower"] in storeys) and l["upper"] in floors and l["lower"] in floors]
    moved = collections.defaultdict(float)
    for _ in range(STORY_STOREY_WAY_ROUNDS):
        changed = False
        for upper, lower, need in rows:
            short = need - (floors[upper] - floors[lower])
            if short <= STORY_TOLERANCE:
                continue
            up, low = int((storeys.get(upper) or {}).get("storey", 0)), int((storeys.get(lower) or {}).get("storey", 0))
            room, sign = (upper, 1.0) if up > 0 else (lower, -1.0) if low < 0 else (upper, 1.0) if up else (lower, -1.0) if low else (None, 0.0)
            if room is None:
                continue
            step = min(short, STORY_CAP - abs(moved[room]))
            if step <= STORY_TOLERANCE:
                continue
            floors[room] += sign * step
            moved[room] += sign * step
            changed = True
        if not changed:
            break
    short = [(u, l, need, round(floors[u] - floors[l], 3)) for u, l, need in rows if floors[u] - floors[l] < need - STORY_TOLERANCE]
    return {r: round(v, 3) for r, v in moved.items() if v}, short


def unstacked_pairs(rooms, links):
    """The ways up and down between rooms of the world frame that are not stacked, nearest first (SPEC section 4; the input
    of the separate placement task): [{"a", "b", "exit", "distance_cells", "bearing" (8-way, lower room to upper), "touching"}].
    `a` is the room the exit leaves, `b` where it leads."""
    names = ("E", "NE", "N", "NW", "W", "SW", "S", "SE")
    rows = []
    for link in links:
        low, up = rect_of(rooms[link["lower"]]), rect_of(rooms[link["upper"]])
        if rects_overlap(low, up):
            continue
        dx = (up[0] + up[2] / 2.0) - (low[0] + low[2] / 2.0)
        dy = (up[1] + up[3] / 2.0) - (low[1] + low[3] / 2.0)
        bearing = names[int(round(math.degrees(math.atan2(dy, dx)) / 45.0)) % 8]
        rows.append({"a": link["from"], "b": link["to"], "exit": link["exit"], "distance_cells": round(math.hypot(dx, dy), 3),
                     "bearing": bearing, "touching": rects_touch(low, up)})
    rows.sort(key=lambda r: (r["distance_cells"], int(r["a"]), int(r["b"])))
    return rows


def story_document(document, story, finished):
    """heights.json gets the story (SPEC sections 4 and 5): `rooms[id]` of a room off storey 0 is {floor, storey, reason, origin};
    a room put on storey 0 carries `was`; `storeys_dropped`, `unmet`, `statements`, `elevation_unpaired` and `story` (the counts)."""
    rooms_out = document["rooms"]
    for i, entry in story["storeys"].items():
        rooms_out[i] = {"floor": round(finished["floors"][i], 3), "storey": entry["storey"], "reason": entry["reason"], "origin": entry["origin"],
                        "was": entry["was"]}
    for entry in story["dropped"]:
        if entry["room"] in rooms_out:
            rooms_out[entry["room"]]["storey"] = 0
            rooms_out[entry["room"]]["was"] = entry["was"]
    document["storeys_dropped"] = story["dropped"]
    document["squeezed"] = story["squeezed"]            # rooms the story halved with the occupant of the cell they were dropped on (round 3)
    document["occupied"] = story["occupied"]            # dropped rooms that kept their storey because the cell is held and no squeeze fits
    document["unmet"] = finished["unmet"]
    document["statements"] = finished["statements"]
    document["elevation_unpaired"] = story["unpaired"]
    document["story"] = finished["summary"]
    document["falls"] = story_fall_rows(story.get("water_falls") or [], finished["floors"])


def statement_held(row, ends):
    """FIX.798 step 5: whether a hand statement holds on the floors `ends` (its rooms' floors, in its rooms' order; None for a room without
    one), every part of it: an `above` its room over the other by `by_at_least` (STORY_STEP_DEFAULT unstated) AND by no more than its
    `by_at_most` where it states one (HS.771 asked 3, got 25, and was reported held); a `level` every room within STORY_LEVEL_TOLERANCE of
    the others, its anchor among them. Returns {held, got, why}: why "rounds" where a part fails (`parts` names which), "" where all hold."""
    if any(v is None for v in ends):
        return {"held": False, "why": "rounds", "parts": ["a room without a floor"]}
    failed = []
    if row["kind"] == "above":
        got = ends[0] - ends[1]
        by = float(row["by_at_least"]) if row.get("by_at_least") is not None else STORY_STEP_DEFAULT
        if got < by - STORY_TOLERANCE:
            failed.append("by_at_least")
        if row.get("by_at_most") is not None and got > float(row["by_at_most"]) + STORY_TOLERANCE:
            failed.append("by_at_most")
    else:
        got = max(ends) - min(ends)
        if got > STORY_LEVEL_TOLERANCE:
            failed.append("level")
        if row["kind"] == "level" and row.get("anchor") not in row["rooms"]:
            failed.append("anchor")
    out = {"held": not failed, "got": round(got, 3), "why": "rounds" if failed else ""}
    if failed:
        out["parts"] = failed
    return out


def story_finish(story, rooms, fine, fine_rooms, box, fixed=None):
    """After fine_field(): reads every floor back as the client will, checks the pairs and the statements, and returns what
    heights.json and unstacked_ups.json add: {"floors": {room: floor}, "unmet": [...], "statements": [...], "unstacked":
    [...], "summary": {...}}. Unmet pair rows are {a, b, dir, need, got, why} (SPEC section 4): `got` is the rise in the
    direction of the exit (an up exit's target over its room, a down exit's room over its target), the pair is unmet where
    it is short of `need`."""
    floors = story_floors(story, rooms, fine, fine_rooms, box, fixed)
    storey_moved, storey_short = story_storey_ways(story, rooms, floors)
    held_why = story.get("held_why") or {}
    cluster_of = story.get("cluster_of") or {}
    unmet = []

    def why_of(upper, lower, cycle):
        if cycle:
            return "cycle"
        if upper in cluster_of and cluster_of.get(upper) == cluster_of.get(lower):
            return "flat_group"
        if "water" in (held_why.get(upper), held_why.get(lower)):
            return "water"
        if upper in held_why or lower in held_why or upper in story["storeys"] or lower in story["storeys"]:
            return "held"
        return "rounds"

    for link in story["enforced"]:
        upper, lower = link["upper"], link["lower"]
        if upper not in floors or lower not in floors:
            continue
        key = (upper, lower)
        cycle = key in story["cycle"]
        entry = story["needs"].get(key)
        need = entry["need"] if entry else story_step(rooms[upper], rooms[lower])
        if entry and "updown_least" in entry["origin"]:
            need = max(entry["words"], need - STORY_UPDOWN_GIVE)
        got = floors[upper] - floors[lower]
        if got < need - STORY_TOLERANCE:
            solved = story.get("solved") or {}
            unmet.append({"a": link["from"], "b": link["to"], "dir": link["exit"], "need": round(need, 3), "got": round(got, 3),
                          "why": why_of(upper, lower, cycle),
                          "solved": round(solved[upper] - solved[lower], 3) if upper in solved and lower in solved else None,
                          "shift": [round(floors[r] - solved[r], 3) if r in solved else None for r in (upper, lower)]})
    link_of = {(l["upper"], l["lower"]): l for l in story["links"]}
    for upper, lower, need, got in storey_short:
        link = link_of[(upper, lower)]
        unmet.append({"a": link["from"], "b": link["to"], "dir": link["exit"], "need": round(need, 3), "got": got, "why": "storey_cap",
                      "solved": None, "shift": [storey_moved.get(upper), storey_moved.get(lower)]})
    unmet.sort(key=lambda row: (row["why"], int(row["a"]), int(row["b"])))
    statements = []
    for row in story["statements"]:
        row = dict(row)
        row.pop("union", None)
        if row["held"] is None:
            row.update(statement_held(row, [floors.get(r) for r in row["rooms"]]))
        statements.append(row)
    why_counts = collections.Counter(row["why"] for row in unmet)
    summary = {"links": len(story["links"]), "enforced": len(story["enforced"]), "stacked_links": story["stacked_links"],
               "unmet": len(unmet), "unmet_by_why": dict(sorted(why_counts.items())), "storeys": len(story["storeys"]),
               "storeys_dropped": len(story["dropped"]), "statements": len(statements),
               "statements_held": sum(1 for s in statements if s["held"]), "clues": story["clues"],
               "elevation_unpaired": len(story["unpaired"]), "elevation_zero": story["elevation_zero"],
               "storey_ways_moved": len(storey_moved), "guarantees": story.get("guarantees") or []}
    shifts = {r: round(floors[r] - story["solved"][r], 3) for r in story.get("solved", {}) if r in floors and abs(floors[r] - story["solved"][r]) > 0.01}
    # FIX.832: each `elevation` line and each `set_in` statement answered (bake/hand_receipts.py, the one writer of the receipts)
    book = hand_receipts.new_book()
    hand_receipts.elevation_receipts(book, story.get("elevation_outcomes") or [], floors)
    if story.get("hand_path"):
        hand_receipts.set_in_receipts(book, os.path.basename(story["hand_path"]), hand_layers.statements(story["hand_path"]), statements)
    # FIX.798 call C: the hand's face lines, a side each (Fable's review: through note(), no format of their own)
    from bake import side_hand
    lines, refused = side_hand.face_lines(hand_layers.OVERLAYS)          # (where room_heights() reads them for the bound)
    hand_receipts.face_line_receipts(book, "sides_hand.json", lines, refused, rooms, floors)
    summary["hand_receipts"] = hand_receipts.counts(book)
    return {"shifts": shifts, "floors": floors, "unmet": unmet, "statements": statements, "unstacked": unstacked_pairs(rooms, story["links"]),
            "summary": summary, "receipts": book}
