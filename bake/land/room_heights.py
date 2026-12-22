"""The rooms' heights: the word cues, the rivers, the map-wide solve (room_heights()), the flat clusters and the
corridors (moved verbatim from tools/world_bake.py (docs/tasks/optimize/PLAN.md B3), which re-exports every name)."""
from __future__ import annotations

import collections
import hashlib
import heapq
import math

from bake.land import water_rules
from bake.land import landform_field
from bake.shared import solver
from bake.land.area_solve import drops_across, solve_area
from bake.shared.common import COMPASS, ENCLOSED_TERRAIN, WATERY, flow_order
from bake.land.readings import area_reading_facts, order_states, reading_pass
from bake.rooms.room_graph import RoomGraph
from bake.inputs.spaces import cut_off_ways
from bake.inputs.rect_points import drawn_at, drawn_cell
from bake.shared.slope_words import DIRECTION, DOWN_WORDS, SEEN, UP_WORDS, slope_cues  # noqa: F401  (re-exported: world_bake, terrain_facts)


# --- Room heights ------------------------------------------------------------------------------


def main_body(rooms, cut):
    """The rooms of the map's main body: the largest group joined by exits in the six directions,
    either way, shorter than `cut` cells (x, y and z summed). Everything else is a patch MMapper drew
    away from where it belongs -- the client's displaced rule (MapLayout.displaced_patch())."""
    links = collections.defaultdict(set)
    for room_id, room in rooms.items():
        for direction, targets, _ in room["exits"]:
            if direction not in COMPASS and direction not in ("up", "down"):
                continue
            for other_id in targets:
                other = rooms.get(other_id)
                if other is None or other_id == room_id:
                    continue
                if abs(other["x"] - room["x"]) + abs(other["y"] - room["y"]) + abs(other["z"] - room["z"]) < cut:
                    links[room_id].add(other_id)
                    links[other_id].add(room_id)
    group_of, groups = {}, []
    for room_id in rooms:
        if room_id in group_of:
            continue
        queue = [room_id]
        group_of[room_id] = len(groups)
        head = 0
        while head < len(queue):
            for other_id in links[queue[head]]:
                if other_id not in group_of:
                    group_of[other_id] = len(groups)
                    queue.append(other_id)
            head += 1
        groups.append(queue)
    largest = max(groups, key=len)
    return set(largest), len(groups)


# What a FLOW exit may rise by on the land as shipped before the bake lists it: the land is stored as float16, which
# near 100 units is 0.06 apart, and a cell's height is the mean of its four texels.
RIVER_TOLERANCE = 0.1


def river_profile(flows, height):
    """The heights of the rooms the FLOW exits join, made to fall the way the water flows: the nearest heights (least
    squares) under which no exit leads to a higher room. `flows`: (upstream room, downstream room), sorted. Where
    the heights rise downstream the rooms are pooled into a reach standing level at their mean, and a reach that
    now stands over the one upstream of it is pooled with it, until none does (pool adjacent violators: exact on a
    chain of exits, and MUME's rivers are chains but for a few confluences). Returns ({room: height}, the reaches
    as lists of rooms)."""
    head = {}
    for pair in flows:
        for i in pair:
            head[i] = i
    total = {i: height[i] for i in head}
    count = {i: 1 for i in head}

    def find(i):
        while head[i] != i:
            head[i] = head[head[i]]
            i = head[i]
        return i

    pooled = True
    while pooled:
        pooled = False
        for up, down in flows:
            a, b = find(up), find(down)
            if a != b and total[a] / count[a] < total[b] / count[b]:
                keep, gone = (a, b) if int(a) < int(b) else (b, a)
                head[gone] = keep
                total[keep] += total[gone]
                count[keep] += count[gone]
                pooled = True
    reaches = collections.defaultdict(list)
    for i in sorted(head, key=int):
        reaches[find(i)].append(i)
    profile = {}
    for first, reach in reaches.items():
        for i in reach:
            profile[i] = total[first] / count[first] if len(reach) > 1 else height[i]
    return profile, [reaches[first] for first in sorted(reaches, key=int)]


def river_fall(flows, limits, height, rounds=60, passes=400):
    """river_profile(), and no exit of the river falling by more than its step's limit (`limits`, one per exit of
    `flows`): a fall that is too steep is shared out along the river, the room above let down and the room below
    raised by half the excess each, as the clamps do it for the land, until none is left; then the rooms are made
    level again where a confluence was left rising. So the river comes down a slope it cannot walk as a ramp --
    the rooms above the slope cut in, the rooms below it built up -- and not as a step. Returns (the profile, the
    worst fall left over its limit)."""
    profile, _ = river_profile(flows, height)
    worst = 0.0
    falls = [(down, up, limit, False, False) for (up, down), limit in zip(flows, limits)]
    for _ in range(rounds):
        made, worst = solver.clamp_steps(profile, falls, slack=1e-6, passes=passes, rising=True)
        if made == 1 and worst == 0.0:       # no fall was too steep
            break
        profile, _ = river_profile(flows, profile)
    return profile, worst


def river_stretches(flows, test):
    """The rooms of the river in groups joined by the exits that pass `test(upstream room, downstream room)`, each
    group sorted; the rooms no such exit touches are left out."""
    head = {}

    def find(i):
        head.setdefault(i, i)
        while head[i] != i:
            head[i] = head[head[i]]
            i = head[i]
        return i

    for up, down in flows:
        if test(up, down):
            a, b = find(up), find(down)
            if a != b:
                head[max(a, b, key=int)] = min(a, b, key=int)
    groups = collections.defaultdict(list)
    for i in sorted(head, key=int):
        groups[find(i)].append(i)
    return [groups[first] for first in sorted(groups, key=int)]


def river_joins(rooms, edges, flagged, reach, longest):
    """MUME's mappers flagged FLOW on some exits of a river and not on others, so a river is several runs of FLOW
    exits with water between them that says nothing: a ford, a bridge, a bend nobody flagged, a whole upper course.
    Left alone, each run would be made to fall by itself and the river would step up from the end of one to the head
    of the next. The water between is given its way where it is plain, along the map's compass exits:

    - a gap: from the last room of a run (no FLOW exit leads on) through at most `reach` water rooms that no FLOW
      exit touches to the first room of another run (no FLOW exit leads in), when exactly one such head is the
      nearest and it does not lie upstream;
    - a longer gap, or a tail: from an end or a head along the unflagged water while it is a single line (each room
      has one water room to go on to; a fork, a lake or a wide river stops it), at most `longest` rooms. Where the
      line meets one room of another run, the two are joined; where it just stops, the line is the river's own
      course: it flows away from an end, and into a head.

    Returns (the joins, each {"rooms": from upstream down, "kind": "gap", "below" or "above"}, and the ends and heads
    beside other runs that were left alone, with the rooms found)."""
    downstream = collections.defaultdict(list)
    upstream = collections.defaultdict(list)
    for up, down in flagged:
        downstream[up].append(down)
        upstream[down].append(up)
    channel = set(downstream) | set(upstream)
    beside = collections.defaultdict(list)
    for (a, b), e in sorted(edges.items(), key=lambda item: (int(item[0][0]), int(item[0][1]))):
        if e["compass"]:
            beside[a].append(b)
            beside[b].append(a)

    def below(start):
        seen, queue = {start}, [start]
        while queue:
            for j in downstream[queue.pop()]:
                if j not in seen:
                    seen.add(j)
                    queue.append(j)
        return seen

    joins, left = [], []

    def join(path, kind):
        joins.append({"rooms": path, "kind": kind})
        # The join is the river's now: a later one is not led back through it into a ring.
        for up, down in zip(path, path[1:]):
            downstream[up].append(down)
            upstream[down].append(up)
        channel.update(path)

    for end in sorted((i for i in channel if not downstream[i]), key=int):
        paths = {end: [end]}
        frontier, found = [end], []
        for depth in range(reach + 1):
            further = []
            for i in frontier:
                for j in beside[i]:
                    if j in paths or j in upstream[end]:
                        continue
                    if j in channel:
                        found.append(paths[i] + [j])
                        paths[j] = None
                    elif rooms[j]["terrain"] in WATERY and depth < reach:
                        paths[j] = paths[i] + [j]
                        further.append(j)
            if found:
                break
            frontier = further
        heads = [path for path in found if not upstream[path[-1]]]
        if len(heads) == 1 and end not in below(heads[0][-1]):
            join(heads[0], "gap")

    def line(start):
        """The single line of unflagged water from a room of the channel: (its rooms, the rooms of the channel it
        runs into)."""
        path, seen, at = [], {start}, start
        while len(path) < longest:
            met = [j for j in beside[at] if j not in seen and j in channel] if at != start else []
            if met:
                return path, met
            further = [j for j in beside[at] if j not in seen and j not in channel and rooms[j]["terrain"] in WATERY]
            if len(further) != 1:
                break
            at = further[0]
            path.append(at)
            seen.add(at)
        return path, []

    for end in sorted((i for i in channel if not downstream[i]), key=int):
        if downstream[end]:
            continue
        path, met = line(end)
        if met:
            if len(met) == 1 and downstream[met[0]] and end not in below(met[0]):
                join([end] + path + met, "gap")
            else:
                left.append((end, met))
        elif path:
            join([end] + path, "below")
    for head in sorted((i for i in channel if not upstream[i]), key=int):
        if upstream[head]:
            continue
        path, met = line(head)
        if met:
            if len(met) == 1 and upstream[met[0]] and met[0] not in below(head):
                join(met + path[::-1] + [head], "gap")
            else:
                left.append((head, met))
        elif path:
            join(path[::-1] + [head], "above")
    return joins, left


def channel_flows(rooms, ids, settings):
    """The channel as room_heights() finds it, without the solve: (upstream room, downstream room) for MMapper's
    FLOW exits between the rooms `ids` and for the unflagged water river_joins() joins to them, water to water (river_channel()), sorted. For a tool
    that needs the rivers' way as the bake has it (tools/relief_read.py: one owner of the channel); the bake's own
    check (--check) holds the two to the same list."""
    members = set(ids)
    edges = {}
    for i in ids:
        for direction, targets, flags in rooms[i]["exits"]:
            if direction not in COMPASS:
                continue
            for j in targets:
                if j not in members or j == i:
                    continue
                key = (i, j) if i < j else (j, i)
                e = edges.setdefault(key, {"compass": True, "flow": 0})
                if "FLOW" in flags:
                    e["flow"] -= 1 if key == (i, j) else -1
    flagged = sorted(((a, b) if e["flow"] < 0 else (b, a) for (a, b), e in edges.items() if e["flow"]), key=lambda f: (int(f[0]), int(f[1])))
    joins, _ = river_joins(rooms, edges, flagged, settings.get("river_join_rooms", 2), settings.get("river_line_rooms", 40))
    return river_channel(rooms, flagged, joins)


def river_channel(rooms, flagged, joins):
    """The river's channel, (upstream room, downstream room) sorted: the FLOW exits `flagged` and the water river_joins() joined
    to them, kept where both rooms are water (water_rules.channel_pairs()). A FLOW exit onto a dry bank is none of it."""
    pairs = set(flagged) | {pair for join in joins for pair in zip(join["rooms"], join["rooms"][1:])}
    return sorted(water_rules.channel_pairs(pairs, rooms), key=lambda f: (int(f[0]), int(f[1])))


def rising_flows(flows, rooms, level):
    """The pairs of the channel `flows` (solve["flows"], river_channel(): never a FLOW exit onto a dry bank) whose lower room stands over
    its upper room by more than RIVER_TOLERANCE on `level(room)`, the most first: the one walk of every river-rising list."""
    rows = []
    for up, down in flows:
        rise = level(down) - level(up)
        if rise > RIVER_TOLERANCE:
            rows.append({"from": up, "to": down, "names": [rooms[up]["name"], rooms[down]["name"]], "by": round(rise, 3),
                         "cells": [[rooms[up]["x"], rooms[up]["y"]], [rooms[down]["x"], rooms[down]["y"]]]})
    return sorted(rows, key=lambda row: -row["by"])


def river_spread(ids, rooms, neighbours, moved, leak, silent=frozenset()):
    """How far every room goes with the river beside it. `moved`: how far each room of the channel was raised (or
    let down, below zero) by the river's profile. A room off the channel takes the mean of what the rooms round it
    take -- the rooms its exits join and the rooms of the eight cells beside it -- less a share (`leak`), so the
    river's move fades with every room away from it and the land far from a river is not moved at all. A room of
    `silent` (heights.silent) is no room round another: it passes no move on (it is placed last, listen())."""
    at_cell = collections.defaultdict(list)
    for i in ids:
        at_cell[drawn_at(rooms[i])].append(i)
    spread = {i: moved.get(i, 0.0) for i in ids}
    # Only the rooms within reach of a moved room of the channel: a move under 0.01 is nothing.
    around = {}
    frontier = [i for i in sorted(moved, key=int) if abs(moved[i]) > 0.01]
    reached = set(frontier)
    for _ in range(24):
        further = []
        for i in frontier:
            if i not in around:
                x, y = drawn_at(rooms[i])
                near = {j for j, _, _ in neighbours[i]}
                near.update(j for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy for j in at_cell.get((x + dx, y + dy), []))
                around[i] = sorted((j for j in near if j not in silent or i in silent), key=int)
            for j in around[i]:
                if j not in reached:
                    reached.add(j)
                    further.append(j)
        frontier = further
    free = sorted((i for i in reached if i not in moved), key=int)
    for i in free:
        if i not in around:
            x, y = drawn_at(rooms[i])
            near = {j for j, _, _ in neighbours[i]}
            near.update(j for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy for j in at_cell.get((x + dx, y + dy), []))
            around[i] = sorted((j for j in near if j not in silent or i in silent), key=int)
    # (a free room with no room round it stays at 0.0)
    heard = [i for i in free if around[i]]
    # each connected part with its own stop (ADR 0260): one stop over every river's rooms carried an edit beside one river to the others
    solver.gauss_seidel_parts(heard, spread, {i: [(j, 0.0, 1.0) for j in around[i]] for i in heard}, None, sweeps=200, tolerance=1e-4,
                              mean=True, divide_by={i: len(around[i]) * (1.0 + leak) for i in heard})
    return spread


FIRST_SOLVE_SWEEPS = 120   # the first solve's Gauss-Seidel sweeps against the prior
CLAMP_PASSES = 400         # the step clamps' sweeps (solver.clamp_steps)

SILENT_FIELDS = ("id", "rooms", "reason", "author", "made", "undo")


def silent_rooms(entries, rooms, member_ids, channel):
    """The hand's silent rooms (heights.silent, FEAT.122): each entry {id, rooms, reason, author, made, undo, request?}.
    A listed room of the main body on level 0 takes its height from its neighbours and pushes on none of them: no other
    room hears it in any solve, and it is placed last from the rooms round it (listen()). Listed rooms only, never a
    rule. An entry missing a field is skipped; a room off the land or of the river's channel (which the water holds) is
    not silenced. Returns ({room: entry id}, the report's rows)."""
    silent, rows = {}, []
    for entry in entries:
        row = {"id": entry.get("id"), "rooms": [str(r) for r in entry.get("rooms") or []]}
        missing = [field for field in SILENT_FIELDS if not entry.get(field)]
        if missing:
            row["skipped"] = "no " + ", ".join(missing)
        else:
            row["not_silenced"] = {i: ("a room of the river's channel" if i in channel else "not a room of the main body on level 0")
                                   for i in row["rooms"] if i not in member_ids or i in channel}
            for i in row["rooms"]:
                if i not in row["not_silenced"]:
                    silent.setdefault(i, row["id"])
            if not row["not_silenced"]:
                del row["not_silenced"]
        rows.append(row)
    return silent, rows


def listen(silent, height, neighbours, prior, weight_of_prior, lift_of, limit_of, passes=200):
    """The silent rooms placed from the rooms round them as they now stand: each the first solve's equation (its prior
    and its exits' wires, the neighbours less their own lifts) with only itself free, then its own lift, then brought
    within each step's limit of every room round it, the silent room alone moving (the clamps' way, a held neighbour).
    Two silent rooms beside each other hear each other. Returns {room: [the lowest and highest the limits allowed]}."""
    order = sorted(silent, key=int)
    level = {i: height[i] - lift_of(i) for i in order}
    for i in order:
        for j, _, _ in neighbours[i]:
            if j not in silent:
                level.setdefault(j, height[j] - lift_of(j))
    solver.gauss_seidel_parts(order, level, neighbours, {i: (weight_of_prior, prior[i]) for i in order}, sweeps=passes, tolerance=1e-6)
    for i in order:
        height[i] = level[i] + lift_of(i)
    window = {}

    def bounds(i):
        low, high = -float("inf"), float("inf")
        for j, _, _ in neighbours[i]:
            limit = limit_of.get((i, j) if i < j else (j, i))
            if limit is not None:
                low, high = max(low, height[j] - limit), min(high, height[j] + limit)
        window[i] = [low, high]
        return low, high
    # (where the rooms round it stand further apart than its steps allow, it stands half way between the bounds)
    for part in solver.parts(order, neighbours):        # each part of silent rooms with its own stop (ADR 0260)
        solver.settle(part, height, bounds, passes=passes, tolerance=1e-6)
    return window


def exit_edges(rooms, ids, members, seen=None, way_in=None):
    """The exits between the solve's rooms as edges {(a, b) with a < b: what the exits and words say}, in the order they are first
    met (room_heights()'s order, which its sweeps and lists follow), and the rooms of the ways up or down to a room beside them. `seen`
    (bake/sockets/gem_nodes.py seen_table()): {room: {target: the gem's bed its slope words toward that target face}}."""
    seen = seen or {}
    edges = {}
    raised_pair = set()

    def edge(a, b):
        key = (a, b) if a < b else (b, a)
        return key, (1 if key == (a, b) else -1), edges.setdefault(
            key, {"word": 0, "climb": False, "fall": 0, "flow": 0, "vertical": 0, "compass": False, "pair": False})

    for i in ids:
        room = rooms[i]
        for direction, targets, flags in room["exits"]:
            for j in targets:
                if j not in members or j == i:
                    continue
                if direction in COMPASS:
                    _, sign, e = edge(i, j)
                    e["compass"] = True
                    e["climb"] = e["climb"] or "CLIMB" in flags
                    if "FALL" in flags:
                        e["fall"] -= sign
                    if "FLOW" in flags:
                        e["flow"] -= sign
                elif direction in ("up", "down") and max(abs(rooms[j]["x"] - room["x"]), abs(rooms[j]["y"] - room["y"])) <= 3:
                    # A way up or down to a room beside it: the client raises the one over the other
                    # (MapElevation) on top of the land, so the land takes no step here -- it runs on
                    # level from one to the other -- and neither room a lift from its name: a scarp
                    # would otherwise be counted twice.
                    raised_pair.add(i)
                    raised_pair.add(j)
                    e = edge(i, j)[2]
                    e["pair"] = True
                    # Which of the two the way goes up to (FIX.125 P3): the exit's word, not the heights.
                    upper = j if direction == "up" else i
                    e["upper"] = upper if e.get("upper", upper) == upper else None
        faced = seen.get(i) or {}
        for direction, rise in slope_cues(room):
            for exit_direction, targets, _ in room["exits"]:
                if exit_direction == direction:
                    for j in (faced.get(t, t) for t in targets):
                        if j in members and j != i:
                            _, sign, e = edge(i, j)
                            e["word"] += sign * rise
    # A room the spaces cut off (bake/inputs/spaces.py cut_off_ways()): its way up or down a climb to or from the space's front room, a compass way a walk.
    for i, ways in cut_off_ways(rooms, members, way_in).items():
        for direction, j, flags in ways:
            _, sign, e = edge(i, j)
            if direction in ("up", "down"):
                e["vertical"] += sign if direction == "up" else -sign
            elif direction in COMPASS:
                e["compass"] = True
                e["climb"] = e["climb"] or "CLIMB" in flags
    return edges, raised_pair


def occupied_cells(rooms, absent):
    """The cells of the map a room of storey 0 stands on, the rooms `absent` from the land left out."""
    return {(r["x"], r["y"]) for i, r in rooms.items() if r["z"] == 0 and i not in absent}


def room_heights(rooms, settings, prior_of, body, absent=frozenset(), layer=None, readings=None, land=None, seen=None, way_in=None,
                 clock=None, statement_edges=(), occupied=None, faces_across=()):
    """The height of every room of `body` on level 0: the heightmap's shape, lifted where MUME
    has hills and mountains, stepped where its words and exits say the ground rises, and limited to
    steps a player walks without trouble. A room of level 0 off the body takes no height here: it stands on the prior
    (bake/land/solve_prepare.py completed()).

    `absent`: the rooms of the knowledge layer's local-space areas (load_layer()), which stand in a space of
    their own and nowhere on the land: they take no height, and the cells MMapper drew them in are the land's.
    `layer`: the knowledge layer. What is above this line of the function's end is the solve as it always was,
    over every room; the rooms of the layer's surface areas are then solved again from the facts
    (solve_area()), every other room standing where the first solve left it, so nothing outside an area moves.
    `readings`: the room readings' height facts of the whole map (load_reading_facts(); TODO Y.1 option A). Unless
    their mode is "off", the first solve's heights are solved once more with them (reading_pass()) before the
    rivers, the lifts, the clamps and the water; "off" or None leaves this function exactly as it was.
    `settings["silent"]` (heights.silent, silent_rooms()): rooms no other room hears in any step here; each is placed
    last from the rooms round it (listen()). `seen`: exit_edges().
    `occupied`: occupied_cells() of the map where `rooms` are not all of its rooms, None where they are. `faces_across`: the hand's face lines between
    two of the rooms (bake/side_plan/side_hand.py faces_across()), handed on in the solve.
    `way_in` (bake/inputs/spaces.py way_in_of()): a room every exit of which leads into a space is heard through the spaces' front rooms (cut_off_ways()).
    The returned solve holds "first_solve" (on the grid). `clock` (bake/shared/common.py Clock, or None): each part lapped on it (print only)."""
    lap = clock.lap if clock is not None else (lambda name: None)
    ids = [i for i, r in rooms.items() if r["z"] == 0 and i in body and i not in absent]
    members = set(ids)
    prior = {i: prior_of(*drawn_cell(rooms[i])) for i in ids}
    edges, raised_pair = exit_edges(rooms, ids, members, seen, way_in)
    neighbours = collections.defaultdict(list)
    wire_d = {}
    for (a, b), e in edges.items():
        target, weight = 0.0, 0.25
        if e["word"]:
            target, weight = 2.0 * max(-2, min(2, e["word"])), 1.0
        # e["fall"] and e["flow"] are below zero where the exit leads from a to b, as e["word"] is for a way down:
        # the room a FALL or a FLOW exit leads to is the lower. (Until 2026-10-01 both were read the other way
        # round, and 152 of 596 FLOW exits rose downstream.)
        if e["fall"]:
            target, weight = (3.0 if e["fall"] > 0 else -3.0), 1.0
        if e["flow"]:
            target = max(target, 0.3) if e["flow"] > 0 else min(target, -0.3)
            weight = max(weight, 0.6)
        if e["vertical"]:
            target, weight, e["climb"] = (2.5 if e["vertical"] > 0 else -2.5), 1.0, True
        if e["climb"]:
            sign = 1 if target > 0 else -1 if target < 0 else (1 if prior[b] > prior[a] else -1)
            target, weight = sign * max(abs(target), 3.5), max(weight, 0.8)
        e["target"] = target
        wire_d[(a, b)] = (target, weight)
        neighbours[a].append((b, target, weight))
        neighbours[b].append((a, -target, weight))
    flagged = sorted(((a, b) if e["flow"] < 0 else (b, a) for (a, b), e in edges.items() if e["flow"]), key=lambda f: (int(f[0]), int(f[1])))
    joins, joins_left = river_joins(rooms, edges, flagged, settings.get("river_join_rooms", 2), settings.get("river_line_rooms", 40))
    flows = river_channel(rooms, flagged, joins)
    channel = {i for pair in flows for i in pair}
    # The hand's silent rooms (heights.silent, FEAT.122): `heard` is the exits as the solve's rooms hear them, a silent room
    # left out of every other room's; it hears all of its own.
    silent, silent_rows = silent_rooms(settings.get("silent", []), rooms, members, channel)
    heard = {i: [n for n in neighbours[i] if n[0] not in silent or i in silent] for i in ids} if silent else neighbours
    # Mountains stand above the land the heightmap gives (bake.json terrain_lift; hills are the landform field's, below, never a terrain
    # flag's: FEAT.226).
    lift = {i: settings["terrain_lift"].get(rooms[i]["terrain"], 0.0) for i in ids}
    for _ in range(2):
        lift = {i: 0.5 * lift[i] + 0.5 * (sum(lift[j] for j, _, _ in heard[i]) / len(heard[i]) if heard[i] else lift[i]) for i in ids}
    for i in ids:
        # Water takes none of the hills' and mountains' lift round it: it runs at the bottom.
        if rooms[i]["terrain"] not in WATERY:
            prior[i] += lift[i]
    named = {}
    hand = {}
    lifted = {}
    member_ids = set(ids)
    for entry in settings.get("lifts", []):
        room_id = str(entry.get("room"))
        if room_id in member_ids:
            hand[room_id] = float(entry.get("lift", 0.0))
            named[room_id] = hand[room_id]
    weight_of_prior = settings["prior_weight"]
    height = dict(prior)
    lap("wires")
    anchors = {i: (weight_of_prior, prior[i]) for i in ids}
    solver.gauss_seidel(ids, height, heard, anchors, sweeps=FIRST_SOLVE_SWEEPS)
    solver.on_grid(height)
    first_solve = dict(height)
    lap("first_solve")
    limits = []
    limit_of = {}
    for (a, b), e in edges.items():
        limit = water_rules.step_limit(a, b, e, rooms, settings)
        limits.append((a, b, limit))
        limit_of[(a, b)] = limit
    # The rivers fall the way they flow. The heightmap is too coarse to know where MUME's rivers run: under 213 of
    # the 596 FLOW exits it rises downstream, by more than a unit under 69, and no weight on an exit cures a reach
    # that crosses one of its ridges. So the rooms the water runs through (the channel: the rooms of the FLOW exits,
    # and the unflagged water that joins one run of them to the next or carries one on, river_joins()) take
    # the solve's heights made level wherever they rise downstream, with no fall steeper than its step's limit
    # (river_fall()), and the land goes with them: what the river was raised or let down by is spread to the rooms
    # round it, fading with every room (river_spread()), so a bank keeps the height over its river that the solve
    # gave it.
    # The room readings' heights (TODO Y.1 option A): a second solve of the first solve's heights with the readings'
    # rises on the exits and their orders as near-hard bounds, everything after this line taking its result.
    reading_report, reading_orders = None, []
    if readings is not None and readings["settings"].get("mode", "off") != "off":
        # Held: the river channel alone. No area of the knowledge layer is held from the readings: the Pandora map
        # only seeds positions (docs/current/map-knowledge.md, "The Pandora map"), and an area's own solve starts
        # from these heights (solve_area(), the readings' result as its prior).
        held = set(channel)
        reading_report, reading_orders = reading_pass(rooms, ids, members, edges, wire_d, limit_of, held, named, channel,
                                                      height, weight_of_prior, prior, readings, set(silent))
    lap("readings")
    profile, fall_left = river_fall(flows, [limit_of[(up, down) if up < down else (down, up)] for up, down in flows], height)
    moved_by = {i: profile[i] - height[i] for i in sorted(channel, key=int)}
    profile_moved = sorted((abs(v) for v in moved_by.values()), reverse=True)
    # What the report lists: the stretches of the river that were made level where they rose (two rooms or more
    # at one height that the solve had apart), and the stretches moved by more than 2 units, the largest first.
    reaches = [reach for reach in river_stretches(flows, lambda up, down: abs(profile[up] - profile[down]) < 1e-9 and abs(height[up] - height[down]) > 1e-9)]
    reach_rows = []
    for stretch in river_stretches(flows, lambda up, down: abs(moved_by[up]) > 2.0 and abs(moved_by[down]) > 2.0):
        top = max(stretch, key=lambda i: (abs(moved_by[i]), -int(i)))
        xs, ys = [rooms[i]["x"] for i in stretch], [rooms[i]["y"] for i in stretch]
        reach_rows.append({"rooms": len(stretch), "name": rooms[top]["name"], "x": [min(xs), max(xs)], "y": [min(ys), max(ys)],
                           "raised_by": round(max(0.0, max(moved_by[i] for i in stretch)), 2),
                           "let_down_by": round(max(0.0, -min(moved_by[i] for i in stretch)), 2),
                           "solve": [round(min(height[i] for i in stretch), 2), round(max(height[i] for i in stretch), 2)],
                           "now": [round(min(profile[i] for i in stretch), 2), round(max(profile[i] for i in stretch), 2)]})
    reach_rows.sort(key=lambda row: (-max(row["raised_by"], row["let_down_by"]), row["x"], row["y"]))
    lap("river_profile")
    spread = river_spread(ids, rooms, neighbours, moved_by, settings.get("river_follow_leak", 0.03), silent)
    land_moved = sorted((abs(spread[i]) for i in ids if i not in channel), reverse=True)
    for i in ids:
        height[i] = profile[i] if i in channel else height[i] + spread[i]
    lap("river_spread")
    if reading_report is not None:
        reading_report["orders"]["after_the_rivers"] = order_states(reading_orders, height, members)
    # The solve before the names' lifts, the clamps and the water: what an area's own solve starts from and holds the rooms round it at.
    solved = dict(height) if layer and layer.get("surface") else None
    land = land or landform_field.Land([], {})      # the hills (FEAT.226): a face over different land, smooth inside, held in the clamps
    beyond = landform_field.faces_beyond(height, land, members=ids)    # faces the terrain map puts far over the hill: two storeys, counted
    hill_lift, clamps = {}, []
    held = lambda a, b: (b in silent, a in silent) if (a in silent) != (b in silent) else (a in channel or a in lifted, b in channel or b in lifted)
    def clamp(more):        # the hills' lifts `more` held with the others, then the clamps (landform_field.stand_faces())
        hill_lift.update((i, hill_lift.get(i, 0.0) + v) for i, v in more.items()); named.update((i, named.get(i, 0.0) + v) for i, v in more.items()); lifted.update((i, named[i]) for i in more)
        # A room of the channel is held, its own falls within their limits already: the room beside it takes the whole of a step's excess;
        # beside a silent room the other is held: the silent room takes it.
        clamps[:] = [(a, b, limit) + held(a, b) for a, b, limit in limits]
        solver.clamp_steps(height, clamps, passes=CLAMP_PASSES)
    holds = {"channel": channel, "vertical exit": raised_pair, "silent": silent, "canyon": landform_field.canyon_rooms(land)}
    no_lift = set().union(*holds.values())
    uphill = {}
    for upper, lower, rise, _ in statement_edges:
        if rise > 0 and land.rows.get(lower, {}).get("summit_sides", {}).get(upper) == "below":
            uphill.setdefault(lower, set()).add(upper)
    rims = landform_field.summit_rims(land, set(ids) & height.keys(), uphill)
    before = {i: height[i] for i in rims}
    landform_field.stand_faces(height, land, ids, no_lift, clamp, rims=rims)
    # An exit is walkable before a face stands: a walk still over its limit (13917-13918) lets the hill members go; the face is counted short.
    if hill_lift and any(abs(height[b] - height[a]) > limit + 0.01 for a, b, limit, _ha, _hb in clamps):
        solver.clamp_steps(height, [(a, b, limit, ha and a not in hill_lift, hb and b not in hill_lift) for a, b, limit, ha, hb in clamps], passes=CLAMP_PASSES)
    raised = {i: amount for i, amount in hand.items() if i not in channel}
    if raised:
        for i, amount in raised.items():
            height[i] += amount
        lifted.update(raised)
        solver.clamp_steps(height, [(a, b, limit) + held(a, b) for a, b, limit in limits], passes=CLAMP_PASSES)
    if reading_report is not None:
        reading_report["orders"]["after_the_lifts_and_the_clamps"] = order_states(reading_orders, height, members)
    lap("faces_and_clamps")
    # Water lies below the dry ground round it: a river or a lake never stands over its banks. Each
    # water room is let down to stand `water_below` under the lowest dry ground beside it on the grid:
    # a dry room's height, or the land's where no room of the map stands at all.
    below = settings.get("water_below", 0.6)
    at_cell = collections.defaultdict(list)
    for i in ids:
        at_cell[drawn_at(rooms[i])].append(i)
    anywhere = occupied_cells(rooms, absent) if occupied is None else occupied
    banks = water_rules.water_banks(ids, rooms, at_cell, anywhere, prior_of, channel, silent, spread)
    # At most `water_drop` down: across a cliff or a seam of the map a room beside the water can
    # stand far below it, and a river is not dropped into a gorge it does not run in. A room of the channel
    # that would need more than that is left where it is: the full drop would not bring it under that bank
    # either, and every room downstream of it would be cut down with it.
    drop = settings.get("water_drop", 8.0)
    lowered, over_a_cliff = water_rules.let_down_water(height, banks, below, drop, channel=channel)
    lowered.sort()
    if reading_report is not None:
        reading_report["orders"]["after_the_water"] = order_states(reading_orders, height, members)
    lap("water")
    def place(i):
        return {"room": i, "name": rooms[i]["name"], "at": [rooms[i]["x"], rooms[i]["y"]]}

    river_report = {
        "what": "The rooms the water runs through (the channel): the rooms of MMapper's FLOW exits, and the water "
                "without the flag that joins one run of them to the next (a gap) or carries a run on along a single "
                "line of water rooms (below its end, above its head). In the solve they are "
                "made level wherever they rose downstream, a fall too steep to walk is shared out along the river, "
                "and the rooms round them are raised or let down with them; then they are let down under their banks; "
                "after the area solves, the silent rooms and the canyons they are cut down last, so that no room of the "
                "channel stands over a room upstream of it (FIX.943).",
        "flow_exits": len(flagged), "exits": len(flows), "rooms": len(channel),
        "joined": [{"kind": join["kind"], "rooms": join["rooms"], "from": rooms[join["rooms"][0]]["name"],
                    "to": rooms[join["rooms"][-1]]["name"]} for join in joins],
        "not_joined": [dict(place(i), beside=[rooms[j]["name"] for j in others]) for i, others in joins_left],
        "reaches_made_level": len(reaches), "rooms_made_level": sum(len(reach) for reach in reaches),
        "moved_by_the_profile": {"over_0.05": sum(1 for v in profile_moved if v > 0.05), "over_1": sum(1 for v in profile_moved if v > 1.0),
                                 "over_2": sum(1 for v in profile_moved if v > 2.0), "max": round(profile_moved[0], 2) if profile_moved else 0},
        "land_moved_with_it": {"over_0.05": sum(1 for v in land_moved if v > 0.05), "over_1": sum(1 for v in land_moved if v > 1.0),
                               "over_2": sum(1 for v in land_moved if v > 2.0), "max": round(land_moved[0], 2) if land_moved else 0},
        "stretches_moved_by_more_than_2": reach_rows,
        "steepest_fall_left_over_its_limit_in_the_solve": round(fall_left, 3),
        "left_over_a_bank_more_than_water_drop_below": [place(i) for i in sorted(over_a_cliff, key=int)]}
    lift_report = None
    if settings.get("lifts"):
        lift_report = [
            {"room": i, "name": rooms[i]["name"], "lift": hand[i], "height": round(height[i], 2)} if i in hand else
            {"room": str(entry.get("room")), "skipped": "not a room of the main body on level 0"}
            for entry in settings["lifts"] for i in [str(entry.get("room"))]]
    # The knowledge layer's surface areas, each solved again from its facts with the rooms round it held.
    lap("river_report")
    first = None
    area_reports = {}
    if solved is not None:
        first = {i: height[i] for i in ids}
        graph = RoomGraph(rooms=rooms, settings=settings, ids=ids, members=members, prior=prior, edges=edges, named=named,
                          height=height, solved=solved, at_cell=at_cell, anywhere=anywhere, prior_of=prior_of,
                          key_of=layer["key_of"], flows=flows, channel=channel, spread=spread, silent=silent, first=first)
        for area in layer["surface"]:
            extra = area_reading_facts(area, readings, rooms)
            area_reports[area["name"]] = solve_area(dict(area, facts=area["facts"] + extra) if extra else area, graph)
    lap("areas")
    if silent:
        # The silent rooms last, from the rooms round them as every step above left them.
        window = listen(silent, height, neighbours, prior, weight_of_prior, lambda i: 0.0 if i in channel else named.get(i, 0.0), limit_of)
        if first is not None:
            first.update((i, height[i]) for i in silent)
        for row in silent_rows:
            if "skipped" not in row:
                row["placed"] = [{"room": i, "name": rooms[i]["name"], "height": round(height[i], 2),
                                  "hears": len(neighbours[i]), "limits": [round(v, 2) if abs(v) < float("inf") else None for v in window[i]]}
                                 for i in row["rooms"] if i in silent]
    lap("silent")
    canyons = landform_field.room_canyons(height, land, ids, {i: rooms[i]["terrain"] in WATERY for i in ids}, neighbours, limits, held, channel | set(raised_pair), lambda c: solver.clamp_steps(height, c, passes=CLAMP_PASSES), first)    # FEAT.227: last, after every re-solve (the Redhorn area stood 15252 back up)
    lap("canyons")
    before_the_cut = {i: height[i] for i in channel}
    ring = water_rules.cut_channel(flows, height)
    cut = sorted(before_the_cut[i] - height[i] for i in channel if before_the_cut[i] - height[i] > 1e-9)
    river_report.update({
        "falls_over_their_limit": sum(1 for up, down in flows
                                      if height[up] - height[down] > limit_of[(up, down) if up < down else (down, up)] + 0.01),
        "cut_down_last": {"rooms": len(cut), "median": round(cut[len(cut) // 2], 2) if cut else 0,
                          "p90": round(cut[9 * len(cut) // 10], 2) if cut else 0, "max": round(cut[-1], 2) if cut else 0},
        "in_a_ring_of_flow_exits": [place(i) for i in ring],
        "rising_in_the_solve": sum(1 for up, down in flows if height[down] > height[up] + 1e-9)})
    lap("river_cut")
    short = landform_field.faces_short(height, land, members=ids)
    steps = sorted(abs(height[b] - height[a]) for a, b, _ in limits)
    report = {"rooms": len(ids), "detached_rooms": sum(1 for i, r in rooms.items() if r["z"] == 0 and i not in absent) - len(ids),
              "exits": len(edges),
              "evidence": {"words": sum(1 for e in edges.values() if e["word"]),
                           "climb": sum(1 for e in edges.values() if e["climb"]),
                           "fall": sum(1 for e in edges.values() if e["fall"]),
                           "flow": sum(1 for e in edges.values() if e["flow"]),
                           "raised_pairs_left_to_the_client": len(raised_pair),
                           "water_let_below_its_banks": len(lowered),
                           "water_lowered_by": {"median": round(lowered[len(lowered) // 2], 2) if lowered else 0,
                                                "p90": round(lowered[9 * len(lowered) // 10], 2) if lowered else 0,
                                                "capped": sum(1 for v in lowered if v >= drop - 0.001)}},
              "steps": {"median": round(steps[len(steps) // 2], 2), "p90": round(steps[9 * len(steps) // 10], 2),
                        "p99": round(steps[99 * len(steps) // 100], 2),
                        "over_limit": sum(1 for a, b, limit in limits if abs(height[b] - height[a]) > limit + 0.01)}, "rivers": river_report}
    if lift_report is not None:
        report["hand_lifts"] = lift_report
    if settings.get("silent"):
        report["hand_silent"] = silent_rows
    if reading_report is not None:
        reading_report["orders"]["at_the_end"] = order_states(reading_orders, height, members)
        report["readings"] = reading_report
    if absent:
        report["rooms_of_local_space_areas"] = len(absent)
    table = hashlib.md5()
    outside = hashlib.md5()
    moved = set().union(*[area["mask"] for area in layer["surface"]]) if solved is not None else set()
    for area in (layer["surface"] if solved is not None else []):
        if area["settings"]["prior"] == "relief" and area.get("relief"):
            moved |= set(area["relief"]["ring"])         # the reading's ring outside the mask is the area's too
    count = 0
    for i in sorted(ids, key=int):
        line = ("%s %r\n" % (i, height[i])).encode()
        table.update(line)
        if i not in moved:
            outside.update(line)
            count += 1
    report["table"] = {"what": "md5 of the lines '<room id> <height>' of every room the solve stood on the land, by id; "
                               "outside: the same without the rooms of the surface areas solved from the knowledge layer",
                       "rooms": len(ids), "md5": table.hexdigest(), "outside": {"rooms": count, "md5": outside.hexdigest()}}
    forms = {i: {"landform": form, "hill_lift": round(hill_lift.get(i, 0.0), 3)} for i, form in landform_field.side_forms(land).items() if i in height}
    summits = landform_field.summit_results(height, rims, before, no_lift)
    for i, row in summits.items():
        if i in no_lift:
            row["held_by"] = [kind for kind, members_held in holds.items() if i in members_held]
        if i in uphill:
            row["uphill"] = sorted(uphill[i])
        forms[i]["summit_solve"] = row
    standing = landform_field.standing_summits(land, rims, summits, before, no_lift)
    result = (height, neighbours, report, {"summit_rims": standing, "landform": forms, "hills": {"bodies": len(land.hills), "rooms": len(forms), "lifted": len(hill_lift), "faces_short": len(short), "short": short, "faces_beyond": len(beyond), "beyond": beyond}, "canyons": landform_field.canyon_census(canyons, height, land, ids, channel), "first": first, "first_solve": first_solve, "hill_lifted": sorted(hill_lift, key=str), "areas": area_reports, "limits": limits, "flows": flows, "flagged": flagged,
                                        "owner": graph.owner if first is not None else {}, "silent": silent, "faces": landform_field.face_pairs(land, set(ids)), "canyon_faces": landform_field.canyon_pairs(land, set(ids)),
                                        "drops_across": drops_across(layer["surface"] if layer else (), rooms, set(ids)),
                                        "faces_across": list(faces_across)})
    lap("report")
    return result


# How far a footprint's level may stand off the land the rooms shape without it before it is seated on that land instead
# (laid()): a storey (MapLayout's level height).
SEAT_LIMIT = 4.6


def flat_clusters(rooms, height, members, left_out):
    """Groups of towns', buildings' and caves' rooms joined by exits, each with one height: the mean
    of the land at its ways in from the open (the rooms outside it an exit joins), or of its own
    rooms where it has none. MapLayout.settle_surface() lays them the same way, so that nothing
    built or dug follows the land room by room."""
    clusters = []
    seen = set()
    for start in sorted(members):
        if start in seen or start in left_out or rooms[start]["terrain"] not in ENCLOSED_TERRAIN:
            continue
        group, queue = {start}, [start]
        seen.add(start)
        doors = []
        while queue:
            room = queue.pop()
            for direction, targets, _ in rooms[room]["exits"]:
                if direction not in COMPASS and direction not in ("up", "down"):
                    continue
                for other in targets:
                    if other not in rooms or other in left_out or other not in members:
                        continue
                    if rooms[other]["terrain"] in ENCLOSED_TERRAIN:
                        if other not in seen:
                            seen.add(other)
                            group.add(other)
                            queue.append(other)
                    elif rooms[other]["z"] == 0 and other in height:
                        doors.append(height[other])
        level = sum(doors) / len(doors) if doors else sum(height.get(r, 0.0) for r in group) / len(group)
        clusters.append((group, level))
    return clusters


COMPASS_STEP = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}


def corridor_cells(rooms, height, members, flat, left_out, paths=()):
    """The empty cells an exit crosses between two rooms of the main body drawn apart on a line, 2 to 5
    cells, each with the height running from the one room to the other; and which of them lie between
    two water rooms. MUME's roads and rivers are often drawn with gaps: the land in the gaps kept the
    mountain's height and stood up as a fin between two rooms of a river or a pass."""
    # A cell a room of a local space stood in is empty in the world: the land is drawn there.
    taken = set((r["x"], r["y"]) for i, r in rooms.items() if r["z"] == 0 and i not in left_out)
    cells = collections.defaultdict(list)
    water = set()
    for a in members:
        ra = rooms[a]
        if ra["z"] != 0 or a not in height:
            continue
        for direction, targets, _ in ra["exits"]:
            step = COMPASS_STEP.get(direction)
            if step is None:
                continue
            for b in targets:
                rb = rooms.get(b)
                if rb is None or b not in members or b not in height or rb["z"] != 0:
                    continue
                dx, dy = rb["x"] - ra["x"], rb["y"] - ra["y"]
                along = dx * step[0] + dy * step[1]
                if along < 2 or along > 5 or (dx, dy) != (step[0] * along, step[1] * along):
                    continue
                ha, hb = flat.get(a, height[a]), flat.get(b, height[b])
                both_water = ra["terrain"] in WATERY and rb["terrain"] in WATERY
                for k in range(1, along):
                    cell = (ra["x"] + step[0] * k, ra["y"] + step[1] * k)
                    if cell in taken:
                        continue
                    t = k / along
                    cells[cell].append(ha * (1.0 - t) + hb * t)
                    if both_water:
                        water.add(cell)
    # The client's trodden paths (bake_paths(), docs/current/ground-and-ways.md, "Trodden paths" P5): the land along a course's free cells, bent ones
    # too, runs from the one room's floor to the other's, step by step; a river's cells are water.
    for path in paths:
        a, b = path["from"], path["to"]
        ra, rb = rooms.get(a), rooms.get(b)
        if ra is None or rb is None or a not in members or b not in members or a not in height or b not in height:
            continue
        if ra["z"] != 0 or rb["z"] != 0:
            continue
        ha, hb = flat.get(a, height[a]), flat.get(b, height[b])
        steps = len(path["cells"]) + 1
        for k, cell in enumerate(path["cells"], 1):
            if cell in taken:
                continue
            t = k / steps
            cells[cell].append(ha * (1.0 - t) + hb * t)
            if path["river"]:
                water.add(cell)
    return cells, water


def profile(rooms, height, neighbours, start, goal, samples=14):
    """Heights along the shortest way over the ground between two rooms, for the report."""
    distance, previous, queue = {start: 0}, {}, [(0, start)]
    while queue:
        d, u = heapq.heappop(queue)
        if u == goal:
            break
        if d > distance[u]:
            continue
        for v, _, _ in neighbours[u]:
            if d + 1 < distance.get(v, 1 << 30):
                distance[v], previous[v] = d + 1, u
                heapq.heappush(queue, (d + 1, v))
    if goal not in previous and goal != start:
        return []
    path = [goal]
    while path[-1] != start:
        path.append(previous[path[-1]])
    path.reverse()
    step = max(1, len(path) // samples)
    picked = path[::step] + ([path[-1]] if (len(path) - 1) % step else [])
    return [{"room": i, "name": rooms[i]["name"], "height": round(height[i], 1)} for i in picked]
