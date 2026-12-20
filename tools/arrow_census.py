#!/usr/bin/env python3
# ticket: S-2 / R.4
"""The arrow census and the offline finder (TODO S-2 / R.4; the user, 2026-10-10).

The user: "If there is an arrow - there is most likely something to fix. It should be analyzed. If it is possible to
make a miniature, that fits into some place and the amount of arrows goes to 0 - win." and "This shouldn't be a
dynamic rule, this is very much desired movement." So this tool only PROPOSES. It writes nothing into the shipped
layers; a later "apply" step writes the accepted proposals (proposals.json) into spaces.json / place_by_hand specs /
pandora.json / found.json (through the found tool), each with its evidence and its undo.

    # 1. the layout as the client draws it (headless Godot, one slot):
    flock /tmp/indemma-godot.lock ./run.sh --headless --script tools/arrow_census.gd -- \
        --map=MAP.xml --out=/tmp/arrow_dump.json
    # 2. the census, the proposals and the displaced rule at other cuts:
    tools/arrow_census.py --dump=/tmp/arrow_dump.json [--md=PROPOSALS.md]
        [--json=tools/place_by_hand/arrows_proposals.json] [--cuts=2,10]
    # 3. the apply step (S-2 step 2, the user: "Ship the fix, skip the doubtful for now"): the published proposals
    #    that still hold on today's dump, checked together in the client, then written as one hand spec:
    tools/arrow_census.py --dump=DUMP --from=tools/place_by_hand/arrows_proposals.json --scratch-overlay=OVL
    flock /tmp/indemma-godot.lock ./run.sh --headless --script tools/arrow_census.gd -- --map=MAP.xml \
        --overlay=OVL --out=AFTER
    tools/arrow_census.py --dump=DUMP --from=tools/place_by_hand/arrows_proposals.json --check=AFTER \
        --apply=tools/place_by_hand/arrows.json --hold=tools/place_by_hand/arrows_held.json
    flock /tmp/indemma-godot.lock tools/place_by_hand.py apply tools/place_by_hand/arrows.json
  A candidate is written only when the client removes every arrow it proposes to, none of them is a doubtful one
  (a one-room jump or a stretched road or river), it breaks no way that meets today (a maze's or a SPECIAL one
  too: breaks()), and held.json does not hold it. What it writes are hand lines in data/overlays/spaces.json
  (`origin: hand`), each evidence naming the candidate (arrow:A015), the arrows it removes and its undo; the game
  draws them as stated, whatever the rules later find.

The dump (tools/arrow_census.gd) gives every room's MMapper cell ("mm"), its laid-out cell ("cell"), frame ("" is the
world), space, key, and its ways [direction, to, how, flags] where how is what the window does with the way:
  arrow     a line with a head (ExitLines.jumps_of(): same frame, the rooms do not touch, defaults of the client)
  crossing  into another frame and its doors do not meet: the window jumps (a cut: an instance's or miniature's border)
  walked    into another frame, doors meeting (RectIndex.adjacent())
  inside    far way inside one place: a stair or a doorway with words, an arrow only with "Exit lines inside places"
  maze      a maze's way: no line
  odd       RANDOM or SPECIAL: no line
  path      drawn as a trodden path (PathRules)
  touch     the rooms touch

Cause classes of an arrow: "displaced part", "squeeze", "one-way", "stretched" (a road or a river drawn with long
exits inside one connected body), "unknown"; of the ways that are no arrow but still join rooms that are not
neighbours: "cut crossing", "maze", "random or magic".

Fix classes, least change first: (d) move one room (or a small part, by one shift) into free cells; (c) squash a room
into half a cell beside the room already there; (a) a miniature in a free slot between its world neighbours; (b) an
instance drawn on its own, entered through its door; (e) left, with the reason.
"""

from __future__ import annotations

import argparse
import collections
import json
import os
import re
import sys
from typing import Iterable
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared.paths import ROOT  # noqa: E402
from bake.shared import found_layer  # noqa: E402
from bake.shared import vocab  # noqa: E402
WORLD = ""
OFF = {"north": (0, 1, 0), "south": (0, -1, 0), "east": (1, 0, 0), "west": (-1, 0, 0), "up": (0, 0, 1), "down": (0, 0, -1)}
SIDES = ("north", "east", "south", "west")
STEP_REACH = 3          # ExitLines.STEP_REACH: a level way up or down onto a room this far aside is no line
SMALL_PART = 200        # the most rooms of a part the finder moves; past it the arrow is not a displaced part
INSTANCE_LEAST = 8      # an unplaced part this big is proposed as an instance
MOVE_MOST = 12          # the most rooms one shift (d) may move
SLOT_MOST = 4           # the most cells of a slot miniature (a)
CLASS_ORDER = {"d": 0, "c": 1, "a": 2, "s": 3, "b": 4, "e": 5}
CLASS_NAME = {"d": "move", "c": "squash", "a": "slot miniature", "s": "stack", "b": "instance", "e": "left"}
GROUP_MOST = 60         # the most rooms of a storey's group the stack finder walks (past it: "large", review)
VERTICAL = ("up", "down")
STRETCHED_TERRAIN = vocab.terrain("open_water") + ("ROAD",)
LAYERS = {
    "layout_hand.json (hand)": "data/overlays/layout_hand.json",
    os.path.basename(found_layer.REL): found_layer.REL,
    "readings_place.json": "data/overlays/readings_place.json",
    "readings_places.json": "data/overlays/readings_places.json",
    "readings_places_over.json": "data/overlays/readings_places_over.json",
}
KEY_RE = re.compile(r"(?:mume|fp|map):[0-9a-f]+")


def add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def manhattan(a, b) -> int:
    return abs(a[0] - b[0]) + abs(a[1] - b[1]) + abs(a[2] - b[2])


def meets(direction: str, a, b) -> bool:
    """Whether a way `direction` from a room at cell a to one at cell b draws no line (ExitLines.jump() on cells):
    across the side, or in one cell (half cells, a miniature's slot); up or down, straight over or a cell aside, or a
    level step STEP_REACH aside."""
    if a == b:
        return True
    d = sub(b, a)
    if direction in SIDES:
        return d == OFF[direction]
    rise = 1 if direction == "up" else -1
    aside = max(abs(d[0]), abs(d[1]))
    return (d[2] == rise and aside <= 1) or (d[2] == 0 and aside <= STEP_REACH)


class Census:
    """The dump read into cells, ways and the world's bodies (rooms joined by ways that draw no line)."""

    def __init__(self, dump: dict):
        self.dump = dump
        self.rooms: dict = dump["rooms"]
        self.spaces: dict = dump.get("spaces", {})
        self.cell = {i: tuple(r["cell"]) for i, r in self.rooms.items()}
        self.mm = {i: tuple(r["mm"]) if r.get("mm") else tuple(r["cell"]) for i, r in self.rooms.items()}
        self.world = {i for i, r in self.rooms.items() if r.get("frame", "") == WORLD}
        self.rect = {i: r.get("rect") for i, r in self.rooms.items()}
        self._flattened = None
        self.occupied: dict = collections.defaultdict(set)
        for i in self.world:
            self.occupied[self.cell[i]].add(i)
        # A cell a space's footprint takes holds ("space", its id), apart from a room's id.
        for x, y, z, space in dump.get("claims", []):
            self.occupied[(x, y, z)].add(("space", str(space)))
        self.ways = []          # (from, direction, to, how, flags)
        self.back = collections.defaultdict(set)
        for i, r in self.rooms.items():
            for direction, to, how, flags in r.get("ways", []):
                self.ways.append((i, direction, to, how, tuple(flags)))
                self.back[to].add(i)
        self.out = collections.defaultdict(list)
        for w in self.ways:
            self.out[w[0]].append(w)
            if w[2] != w[0]:
                self.out[w[2]].append(w)
        self._bodies()

    def _bodies(self):
        parent = {i: i for i in self.world}

        def find(i):
            while parent[i] != i:
                parent[i] = parent[parent[i]]
                i = parent[i]
            return i
        for a, _d, b, how, _f in self.ways:
            if how in ("touch", "path") and a in parent and b in parent:
                ra, rb = find(a), find(b)
                if ra != rb:
                    parent[ra] = rb
        members = collections.defaultdict(list)
        for i in self.world:
            members[find(i)].append(i)
        self.body_of = {}
        self.bodies = {}
        for n, (_root, rooms) in enumerate(sorted(members.items(), key=lambda kv: (-len(kv[1]), min(kv[1], key=int)))):
            self.bodies[n] = sorted(rooms, key=int)
            for i in rooms:
                self.body_of[i] = n

    def name(self, i) -> str:
        return self.rooms[i].get("name", "")

    def area(self, i) -> str:
        return self.rooms[i].get("area", "") or "(no area)"

    def one_way(self, a, b) -> bool:
        return a not in {t for (_f, _d, t, _h, _fl) in self.out_from(b)}

    def out_from(self, i):
        return [w for w in self.out[i] if w[0] == i]

    def is_free(self, cell, own: set) -> bool:
        return all(o in own for o in self.occupied.get(cell, ()))

    # --- the census -----------------------------------------------------------------------------------------------

    def arrows(self):
        return [w for w in self.ways if w[3] == "arrow"]

    def cause(self, way) -> str:
        a, direction, b, how, flags = way
        if how == "crossing":
            return "cut crossing"
        if how == "maze":
            return "maze"
        if how == "odd":
            return "random or magic"
        if direction in VERTICAL and self.flattened_pair(a, direction, b) in self.flattened():
            return "flattened_storey"
        if self.one_way(a, b):
            return "one-way"
        ca, cb = self.cell[a], self.cell[b]
        d = sub(cb, ca)
        straight = direction in SIDES and d[2] == 0 and (d[0] == 0 or d[1] == 0) and manhattan(ca, cb) == 2 \
            and (d[0] * OFF[direction][0] + d[1] * OFF[direction][1]) > 0
        body_a, body_b = self.body_of.get(a), self.body_of.get(b)
        if straight and self.occupied.get(add(ca, OFF[direction])):
            return "squeeze"
        if body_a != body_b and min(len(self.bodies[body_a]), len(self.bodies[body_b])) <= SMALL_PART:
            return "displaced part"
        if body_a == body_b:
            if "ROAD" in flags or self.rooms[a].get("terrain") in STRETCHED_TERRAIN \
                    or self.rooms[b].get("terrain") in STRETCHED_TERRAIN:
                return "stretched"
        return "unknown"

    # --- ways up and down drawn beside (the user, 2026-10-11: "If direction says up, it is up") ------------------

    def drawn_beside(self, a, b) -> bool:
        """Whether two rooms of one frame are drawn side by side, not over and under: their rectangles do not overlap
        (the dump's "rect"), or, in a dump without rectangles, their laid-out cells differ in x or y."""
        if self.rooms[a].get("frame", "") != self.rooms[b].get("frame", ""):
            return False
        ra, rb = self.rect.get(a), self.rect.get(b)
        if ra and rb:
            return not (min(ra[0] + ra[2], rb[0] + rb[2]) - max(ra[0], rb[0]) > 1e-3
                        and min(ra[1] + ra[3], rb[1] + rb[3]) - max(ra[1], rb[1]) > 1e-3)
        return self.cell[a][:2] != self.cell[b][:2]

    def vertical_defect(self, way) -> str:
        """The class of a way up or down that draws no arrow yet stands beside its partner, or "": "touch" (a cell
        aside, which ExitLines lets pass), "step_reach" (a level step up to STEP_REACH cells aside, no line), "inside"
        (a far way inside a place: a stair with words, no line by default)."""
        a, direction, b, how, _flags = way
        if direction not in VERTICAL or how not in ("touch", "inside") or b not in self.rooms \
                or not self.drawn_beside(a, b):
            return ""
        if how == "inside":
            return "inside"
        d = sub(self.cell[b], self.cell[a])
        return "step_reach" if d[2] == 0 and max(abs(d[0]), abs(d[1])) > 1 else "touch"

    @staticmethod
    def flattened_pair(a, direction, b):
        return (a, b) if direction == "up" else (b, a)

    def _group(self, start, limit=GROUP_MOST):
        """The rooms a storey's body reaches along the ground (north, east, south, west), at most `limit`."""
        seen = {start}
        queue = [start]
        while queue and len(seen) < limit:
            i = queue.pop(0)
            for w in self.out_from(i):
                if w[1] in SIDES and w[2] not in seen and w[2] in self.rooms:
                    seen.add(w[2])
                    queue.append(w[2])
        return seen

    def flattened(self) -> dict:
        """The flattened storeys: a way up from a lower room to an upper room of one frame drawn beside it, both on
        one MMapper storey (one z, two cells), the upper's body along the ground not reaching the lower's, and some
        room of the upper body standing, moved back by the pair's offset, on a cell of the lower body: an upper storey
        MMapper drew beside its lower one instead of over it. {(lower, upper): {"t", "upper_group", "lower_group",
        "mirrored", "large"}}."""
        if self._flattened is not None:
            return self._flattened
        found = {}
        for a, direction, b, _how, _flags in self.ways:
            if direction not in VERTICAL or b not in self.rooms:
                continue
            lo, up = self.flattened_pair(a, direction, b)
            if (lo, up) in found or not self.drawn_beside(lo, up):
                continue
            ml, mu = self.mm[lo], self.mm[up]
            if ml[2] != mu[2] or ml[:2] == mu[:2]:
                continue
            gl = self._group(lo)
            if up in gl:
                continue            # one body along the ground: a slope, not a storey
            gu = self._group(up)
            if lo in gu:
                continue
            t = (mu[0] - ml[0], mu[1] - ml[1])
            lower_cells = {self.mm[i][:2] for i in gl if self.mm[i][2] == ml[2]}
            mirrored = sorted((i for i in gu if i != up and self.mm[i][2] == mu[2]
                               and (self.mm[i][0] - t[0], self.mm[i][1] - t[1]) in lower_cells), key=int)
            if not mirrored:
                continue
            found[(lo, up)] = {"t": t, "upper_group": sorted(gu, key=int), "lower_group": sorted(gl, key=int),
                               "mirrored": mirrored, "large": len(gu) >= GROUP_MOST or len(gl) >= GROUP_MOST}
        self._flattened = found
        return found

    def indoor(self, i) -> bool:
        return self.rooms[i].get("terrain", "") == "INDOORS"

    def stack_proposals(self) -> list:
        """One "stack" proposal (class s) for every flattened storey: the upper group moved onto the lower group's
        footprint one storey up, in the lower room's frame: each upper room to its MMapper cell less the pair's offset,
        at the lower room's laid-out storey + 1. Proposed only, for the user's review: nothing here is applied."""
        out = []
        seen = set()
        pairs = self.flattened()
        order = sorted(pairs.items(), key=lambda kv: (not (self.indoor(kv[0][0]) or self.indoor(kv[0][1])),
                                                       self.area(kv[0][0]), int(kv[0][0]), int(kv[0][1])))
        for (lo, up), f in order:
            group = tuple(f["upper_group"])
            if (group, lo) in seen:
                continue
            seen.add((group, lo))
            t = f["t"]
            shift = sub(self.cell[lo], self.mm[lo])
            frame = self.rooms[lo].get("frame", "")
            moves = {}
            for i in f["upper_group"]:
                if self.rooms[i].get("frame", "") != self.rooms[up].get("frame", ""):
                    continue
                m = self.mm[i]
                moves[i] = [m[0] - t[0] + shift[0], m[1] - t[1] + shift[1],
                            self.cell[lo][2] + 1 + (m[2] - self.mm[up][2])]
            taken = collections.defaultdict(list)
            for i, r in self.rooms.items():
                if r.get("frame", "") == frame and i not in moves:
                    taken[tuple(self.cell[i])].append(i)
            clashes = {i: sorted(taken[tuple(c)], key=int) for i, c in moves.items() if taken.get(tuple(c))}
            lower = set(f["lower_group"])
            ups = sorted({"%s|%s|%s" % (w[0], w[1], w[2]) for i in moves for w in self.out[i]
                          if w[1] in VERTICAL and (w[0] in lower or w[2] in lower)})
            out.append({"class": "s", "kind": CLASS_NAME["s"], "lower": lo, "upper": up,
                        "lower_name": self.name(lo), "upper_name": self.name(up), "area": self.area(lo),
                        "indoor": self.indoor(lo) or self.indoor(up), "frame": frame or "world", "offset": list(t),
                        "rooms": {i: {"name": self.name(i), "key": self.rooms[i].get("key", ""),
                                      "was": list(self.cell[i]), "at": c} for i, c in moves.items()},
                        "mirrored": f["mirrored"], "large": f["large"], "clashes": clashes, "ways": ups,
                        "evidence": "flattened_storey: %s %s up to %s %s, drawn beside it, MMapper's storey offset %s"
                                    % (lo, self.name(lo), up, self.name(up), list(t)),
                        "undo": "drop the lines with evidence 'stack:%s-%s'" % (lo, up)})
        for n, p in enumerate(out, 1):
            p["id"] = "S%03d" % n
        return out

    # --- the finder -----------------------------------------------------------------------------------------------

    def score(self, placed: dict, members: Iterable[str] = ()) -> dict:
        """Arrows before and after for every way touching a room `placed` moves ({room: cell}); a miniature's rooms
        (`members`) all count as standing in every cell of its slot. Before is the client's own verdict (the dump)."""
        slot = {}
        members = set(members)
        moved = set(placed) | members
        before = after = broken = 0
        remaining = []
        seen = set()
        for i in moved:
            for w in self.out[i]:
                if w in seen:
                    continue
                seen.add(w)
                a, direction, b, how, _flags = w
                if how not in ("arrow", "touch", "path"):
                    continue
                if a not in self.world or b not in self.world:
                    continue
                was_arrow = how == "arrow"
                before += int(was_arrow)
                if a in members and b in members:
                    now = True
                else:
                    cells_a = slot.get(a) or self._cells(a, placed, members)
                    cells_b = slot.get(b) or self._cells(b, placed, members)
                    now = any(meets(direction, ca, cb) for ca in cells_a for cb in cells_b)
                after += int(not now)
                if not now:
                    remaining.append([a, direction, b])
                broken += int(not now and not was_arrow and how == "touch")
        return {"before": before, "after": after, "broken": broken, "remaining": sorted(remaining)}

    def _cells(self, i, placed, members):
        if i in members:
            return self._slot
        return [placed.get(i, self.cell[i])]

    def touched(self, rooms) -> dict:
        """What a change to these rooms would make stale: the shipped layers that name them, hand lines, Pandora
        frames, found entries, place readings, the vertical ways check (a room with a way up or down), the
        place_by_hand specs."""
        keys = {self.rooms[i].get("key", "") for i in rooms} - {""}
        maps = {"map:%s" % i for i in rooms}
        out = {}
        for label, names in _layer_keys().items():
            hit = sorted((keys | maps) & names)
            if hit:
                out[label] = hit
        vertical = sorted(i for i in rooms if any(w[1] in ("up", "down") for w in self.out_from(i)))
        if vertical:
            out["vertical_ways (rooms with a way up or down)"] = vertical
        spaces = sorted({self.rooms[i].get("space", "") for i in rooms} - {""})
        if spaces:
            out["spaces holding them"] = spaces
        return out

    def candidate(self, cls, rooms, cells, score, why, extra=None) -> dict:
        record = {"class": cls, "kind": CLASS_NAME[cls], "rooms": sorted(rooms, key=int),
                  "names": {i: self.name(i) for i in sorted(rooms, key=int)},
                  "area": collections.Counter(self.area(i) for i in sorted(rooms, key=int)).most_common(1)[0][0],
                  "cells": cells, "arrows_before": score["before"], "arrows_after": score["after"],
                  "removed": score["before"] - score["after"], "breaks_touch": score["broken"],
                  "still_arrows": score.get("remaining", []), "why": why,
                  "touches": self.touched(rooms)}
        if extra:
            record.update(extra)
        return record

    def part_candidates(self, body: int) -> list:
        """Every fix the finder sees for one small body joined to the rest by arrows."""
        rooms = set(self.bodies[body])
        arrows = [w for i in sorted(rooms, key=int) for w in self.out[i] if w[3] == "arrow"
                  and ((w[0] in rooms) != (w[2] in rooms))]
        arrows = list(dict.fromkeys(arrows))
        if not arrows:
            return []
        found = []
        # Where each arrow wants its end inside the part to stand.
        wants = []
        for a, direction, b, _how, _flags in arrows:
            if a in rooms:
                inner, cell = a, sub(self.cell[b], OFF[direction])
            else:
                inner, cell = b, add(self.cell[a], OFF[direction])
            wants.append((inner, cell))
        # (d) one shift of the whole part.
        if len(rooms) <= MOVE_MOST:
            for shift in dict.fromkeys(sub(cell, self.cell[inner]) for inner, cell in wants):
                placed = {i: add(self.cell[i], shift) for i in sorted(rooms, key=int)}
                if all(self.is_free(c, rooms) for c in placed.values()):
                    s = self.score(placed)
                    if s["after"] < s["before"]:
                        found.append(self.candidate("d", rooms, {i: list(c) for i, c in placed.items()}, s,
                                                    "the part shifted by %s into free cells" % (list(shift),),
                                                    {"shift": list(shift)}))
        # (a) a miniature in the slot the arrows point at.
        slot = sorted(set(cell for _inner, cell in wants))
        if len(rooms) >= 2 and len(slot) <= min(SLOT_MOST, len(rooms) - 1) and _connected(slot) \
                and all(self.is_free(c, rooms) for c in slot):
            self._slot = slot
            s = self.score({}, rooms)
            if s["after"] < s["before"]:
                found.append(self.candidate("a", rooms, {"slot": [list(c) for c in slot]}, s,
                                            "%d rooms drawn as a miniature in %d free cell(s) between their world "
                                            "neighbours" % (len(rooms), len(slot)),
                                            {"anchor": _anchor(arrows, rooms),
                                             "rooms_per_cell": round(len(rooms) / len(slot), 2)}))
        # (b) an instance: the part drawn on its own, its arrows become doors (crossings).
        if len(rooms) >= INSTANCE_LEAST:
            s = {"before": len(arrows), "after": 0, "broken": 0, "remaining": []}
            found.append(self.candidate("b", rooms, {}, s, "%d rooms drawn on their own, entered through %d door(s);"
                                        " the arrows become crossings (cuts)" % (len(rooms), len(arrows)),
                                        {"anchor": _anchor(arrows, rooms)}))
        return found

    def way_candidates(self, way) -> list:
        """The one-room fixes for one arrow: (d) either end into the free cell across the side; (c) either end
        squashed into the cell across the side beside the room already there."""
        a, direction, b, _how, _flags = way
        found = []
        if a not in self.world or b not in self.world:
            return found
        for moving, cell, toward in ((b, add(self.cell[a], OFF[direction]), _opposite(direction)),
                                     (a, sub(self.cell[b], OFF[direction]), direction)):
            if self.cell[moving] == cell:
                continue
            free = self.is_free(cell, {moving})
            s = self.score({moving: cell})
            if s["after"] >= s["before"] or s["broken"]:
                continue
            if free:
                found.append(self.candidate("d", [moving], {moving: list(cell)}, s,
                                            "%s moved into the free cell across the %s side" % (moving, direction)))
                continue
            others = self.occupied.get(cell, set())
            if direction not in SIDES or len(others) != 1 or isinstance(next(iter(others)), tuple):
                continue
            beside = next(iter(others))
            # Halves along the way: the moving room takes the half towards its partner, the room there the other
            # half; neither may have a way that touches across the side the halving takes from it.
            away = _opposite(toward)
            if any(w[1] == toward and w[3] == "touch" for w in self.out_from(beside)) \
                    or any(w[1] == away and w[3] == "touch" for w in self.out_from(moving) if w[2] != beside):
                continue
            found.append(self.candidate("c", [moving], {moving: list(cell)}, s,
                                        "%s squashed into the %s half of %s's cell %s (as 7515/7516 share (398,-62))"
                                        % (moving, toward, beside, list(cell)),
                                        {"shares_with": beside, "half": toward}))
        return found

    def find(self) -> dict:
        arrows = self.arrows()
        candidates = []
        bodies_seen = set()
        for w in arrows:
            for end in (w[0], w[2]):
                body = self.body_of.get(end)
                if body is None or body in bodies_seen or body == 0:
                    continue
                if len(self.bodies[body]) <= SMALL_PART:
                    bodies_seen.add(body)
                    candidates += self.part_candidates(body)
            if self.cause(w) != "one-way":
                candidates += self.way_candidates(w)
        # Rank: arrows removed, then the least change (class, then rooms moved), then fewest layers touched.
        # The cells last, so that equal candidates rank the same whatever the hash seed (set order).
        candidates.sort(key=lambda c: (-c["removed"], CLASS_ORDER[c["class"]], len(c["rooms"]), len(c["touches"]),
                                       c["rooms"], json.dumps(c["cells"], sort_keys=True)))
        chosen, taken_rooms, taken_cells = [], set(), set()
        for c in candidates:
            cells = set()
            if "slot" in c["cells"]:
                cells = {tuple(x) for x in c["cells"]["slot"]}
            else:
                cells = {tuple(x) for x in c["cells"].values()}
            if set(c["rooms"]) & taken_rooms or (cells & taken_cells and c["class"] != "c"):
                continue
            chosen.append(c)
            taken_rooms |= set(c["rooms"])
            taken_cells |= cells
        for n, c in enumerate(chosen, 1):
            c["id"] = "A%03d" % n
            c["undo"] = _undo(c)
            c["spec"] = spec_of(self, c)
        return {"candidates": chosen, "considered": len(candidates)}


def _anchor(arrows, rooms) -> dict:
    """The way in a space is anchored on: a way from outside into the part, along the ground first."""
    ins = sorted((w for w in arrows if w[0] not in rooms), key=lambda w: (w[1] not in SIDES, int(w[0]), w[1]))
    if ins:
        return {"room": ins[0][0], "side": ins[0][1], "to": ins[0][2]}
    w = sorted(arrows, key=lambda w: (w[1] not in SIDES, int(w[0]), w[1]))[0]
    return {"room": w[2], "side": _opposite(w[1]), "to": w[0]}


def _opposite(direction):
    return {"north": "south", "south": "north", "east": "west", "west": "east", "up": "down", "down": "up"}[direction]


def _connected(cells) -> bool:
    if not cells:
        return False
    cells = [tuple(c) for c in cells]
    seen, todo = {cells[0]}, [cells[0]]
    while todo:
        c = todo.pop()
        for o in OFF.values():
            n = add(c, o)
            if n in cells and n not in seen:
                seen.add(n)
                todo.append(n)
    return len(seen) == len(cells)


def _undo(c) -> str:
    if c["class"] in ("d", "c"):
        return "take out the position lines this proposal's apply writes (evidence tag arrow:%s); the rooms go back " \
               "to their cells" % c.get("id", "")
    if c["class"] == "a":
        return "take out the space stack:map:%s and its footprint (tag arrow:%s)" % (c["rooms"][0], c.get("id", ""))
    if c["class"] == "b":
        return "take out the display: instance line (tag arrow:%s)" % c.get("id", "")
    return ""


_LAYER_CACHE: dict = {}


def _read(path: str) -> str:
    with open(path, encoding="utf-8") as f:
        return f.read()


def _layer_keys() -> dict:
    if not _LAYER_CACHE:
        for label, path in LAYERS.items():
            full = os.path.join(ROOT, path)
            if os.path.exists(full):
                _LAYER_CACHE[label] = set(KEY_RE.findall(_read(full)))
        specs = os.path.join(ROOT, "tools", "place_by_hand")
        names = set()
        if os.path.isdir(specs):
            for f in sorted(os.listdir(specs)):
                if f.endswith(".json"):
                    names |= set(KEY_RE.findall(_read(os.path.join(specs, f))))
        _LAYER_CACHE["tools/place_by_hand specs"] = names
    return _LAYER_CACHE


# --- what an apply would write ----------------------------------------------------------------------------------

def spec_of(c: Census, cand: dict) -> dict:
    """The candidate as a tools/place_by_hand spec's rooms and spaces (map:<adra id>; a room's `at` the middle of its
    rectangle in the world's frame), which a later apply step writes into data/overlays/spaces.json."""
    tag = "arrow census %s (2026-10-10): %s" % (cand["id"], cand["why"])
    rooms, spaces = [], {}
    if cand["class"] == "d":
        for i, cell in cand["cells"].items():
            rooms.append({"room": "map:%s" % i, "frame": "", "at": [float(x) for x in cell],
                          "was": [float(x) for x in c.cell[i]], "evidence": tag})
    elif cand["class"] == "c":
        (i, cell), = cand["cells"].items()
        half = OFF[cand["half"]]
        size = [0.5, 1.0] if half[0] else [1.0, 0.5]
        rooms.append({"room": "map:%s" % i, "frame": "", "size": size, "was": [float(x) for x in c.cell[i]],
                      "at": [cell[0] + 0.25 * half[0], cell[1] + 0.25 * half[1], float(cell[2])], "evidence": tag})
        other = cand["shares_with"]
        rooms.append({"room": "map:%s" % other, "frame": "", "size": size, "was": [float(x) for x in c.cell[other]],
                      "at": [cell[0] - 0.25 * half[0], cell[1] - 0.25 * half[1], float(cell[2])], "evidence": tag})
    elif cand["class"] in ("a", "b"):
        anchor = cand["anchor"]
        spaces["space:map:%s" % cand["rooms"][0]] = {
            "family": "space", "rooms": ["map:%s" % i for i in cand["rooms"]], "display": "miniature" if cand["class"] == "a" else "portal",
            "anchor": {"room": "map:%s" % anchor["room"], "side": anchor["side"], "to": "map:%s" % anchor["to"]},
            "evidence": tag}
    return {"rooms": rooms, "spaces": spaces}


def scratch_overlay(c: Census, chosen: list, only: set | None = None) -> dict:
    """The candidates as one schema-2 overlay (keys as the layers key rooms) for a scratch check in the client:
    tools/arrow_census.gd --overlay=FILE. Never a shipped layer."""
    def key(ref: str) -> str:
        return c.rooms[ref[4:]]["key"] if ref.startswith("map:") else ref
    layer = {"schema": 2, "world": "mume", "spaces": {}, "rooms": {}}
    for cand in chosen:
        if only and cand["id"] not in only:
            continue
        spec = cand["spec"]
        for sid, entry in spec["spaces"].items():
            entry = dict(entry)
            entry["rooms"] = [key(r) for r in entry["rooms"]]
            entry["anchor"] = {"room": key(entry["anchor"]["room"]), "side": entry["anchor"]["side"],
                               "to": key(entry["anchor"]["to"])}
            entry["origin"] = "hand"
            layer["spaces"]["space:%s" % key(sid[len("space:"):])] = entry
        for move in spec["rooms"]:
            at = list(move["at"])
            line = {}
            if "size" in move:
                at[0] -= (move["size"][0] - 1.0) * 0.5
                at[1] -= (move["size"][1] - 1.0) * 0.5
                line["size"] = {"cells": move["size"], "frame": "", "origin": "hand", "evidence": move["evidence"]}
            line["position"] = {"at": at, "frame": "", "was": move["was"], "origin": "hand", "evidence": move["evidence"]}
            layer["rooms"][key(move["room"])] = line
    return layer


def check(c: Census, chosen: list, after: dict) -> dict:
    """The client's own verdict on the candidates applied together (a dump made with --scratch-overlay's file): for
    each candidate, the arrows on its rooms after; map-wide, the ways that became arrows or cuts."""
    later = Census(after)
    per_room = collections.Counter()
    for w in later.arrows():
        per_room[w[0]] += 1
        if w[2] != w[0]:
            per_room[w[2]] += 1
    for cand in chosen:
        rooms = set(cand["rooms"])
        arrows = {(w[0], w[1], w[2]) for w in later.arrows() if w[0] in rooms or w[2] in rooms}
        cuts = {(w[0], w[1], w[2]) for w in later.ways if w[3] == "crossing" and (w[0] in rooms or w[2] in rooms)}
        had = {(w[0], w[1], w[2]) for w in c.ways if w[3] == "crossing" and (w[0] in rooms or w[2] in rooms)}
        cand["client_after"] = {"arrows": len(arrows), "new_crossings": len(cuts - had),
                                "verdict": "as proposed" if len(arrows) <= cand["arrows_after"] else "partial"}
    before = {(w[0], w[1], w[2]): w[3] for w in c.ways}
    new_arrows = [list(k) for k, how in ((((w[0], w[1], w[2])), w[3]) for w in later.ways)
                  if how == "arrow" and before.get(k) != "arrow"]
    new_cuts = [list(k) for k, how in ((((w[0], w[1], w[2])), w[3]) for w in later.ways)
                if how == "crossing" and before.get(k) != "crossing"]
    return {"arrows_before": len(c.arrows()), "arrows_after": len(later.arrows()), "new_arrows": new_arrows,
            "new_crossings": len(new_cuts)}


# --- the apply step: the accepted candidates as one stored hand spec --------------------------------------------

APPLY_SPEC = "tools/place_by_hand/arrows.json"
APPLY_WHO = 'the user, 2026-10-10: "Ship the fix, skip the doubtful for now"; "this is very much desired movement"'
DOUBTFUL_CAUSES = ("squeeze", "stretched")


def _way_text(w) -> str:
    return "%s %s->%s" % (w[0], w[1], w[2])


def still_holds(c: Census, cand: dict) -> str:
    """Why a published candidate (proposals.json) no longer holds on this dump, or "" when it does: its rooms stand
    where it found them (`was`), its target cells are still free (or the squash's partner alone holds the cell), and
    the finder's own score gives the same arrows before and after. The apply step writes only what still holds, by
    the id the user saw."""
    rooms = set(cand["rooms"])
    every = rooms | ({cand["shares_with"]} if cand.get("shares_with") else set())
    if cand.get("anchor"):
        every |= {cand["anchor"]["room"], cand["anchor"]["to"]}
    missing = sorted((i for i in every if i not in c.rooms), key=int)
    if missing:
        return "rooms gone: %s" % ",".join(missing)
    for move in cand["spec"]["rooms"]:
        i = move["room"][4:]
        if i not in c.world:
            return "%s is no longer in the world's frame" % i
        if [float(x) for x in c.cell[i]] != [float(x) for x in move["was"]]:
            return "%s stands at %s, not %s" % (i, list(c.cell[i]), move["was"])
    cls = cand["class"]
    if cls == "d":
        placed = {i: tuple(cell) for i, cell in sorted(cand["cells"].items(), key=lambda kv: int(kv[0]))}
        if not all(c.is_free(cell, rooms) for cell in placed.values()):
            return "a target cell is taken"
        s = c.score(placed)
    elif cls == "c":
        (i, cell), = cand["cells"].items()
        if c.occupied.get(tuple(cell), set()) != {cand["shares_with"]}:
            return "the cell %s is not %s's alone" % (cell, cand["shares_with"])
        s = c.score({i: tuple(cell)})
    elif cls == "a":
        slot = [tuple(x) for x in cand["cells"]["slot"]]
        if not all(c.is_free(cell, rooms) for cell in slot):
            return "a slot cell is taken"
        c._slot = slot
        s = c.score({}, rooms)
    else:
        arrows = {w for i in rooms for w in c.out[i] if w[3] == "arrow" and ((w[0] in rooms) != (w[2] in rooms))}
        s = {"before": len(arrows), "after": 0}
    if (s["before"], s["after"]) != (cand["arrows_before"], cand["arrows_after"]):
        return "arrows %d -> %d now, %d -> %d proposed" % (s["before"], s["after"], cand["arrows_before"],
                                                          cand["arrows_after"])
    return ""


def strictly_meets(direction: str, a, b) -> bool:
    """As tools/place_by_hand.py check sees a way: across the side or in one cell; up or down straight over or a
    cell aside. Stricter than meets(), which lets a level step STEP_REACH aside pass as the window draws no line."""
    if a == b:
        return True
    d = sub(b, a)
    if direction in SIDES:
        return d == OFF[direction]
    return d[2] == (1 if direction == "up" else -1) and max(abs(d[0]), abs(d[1])) <= 1


def breaks(c: Census, cand: dict) -> list:
    """The ways of a move's or a squash's rooms, of any kind (a maze's, a SPECIAL or RANDOM one too, which the finder
    does not score and the window draws no line for), whose two rooms in the world meet strictly before and not
    after: what the apply would break (tools/place_by_hand.py check counts them all)."""
    if cand["class"] not in ("c", "d"):
        return []
    placed = {i: tuple(cell) for i, cell in cand["cells"].items()}
    out, seen = [], set()
    for i in placed:
        for w in c.out[i]:
            a, direction, b, how, _flags = w
            if w in seen or how == "crossing" or a not in c.world or b not in c.world:
                continue
            seen.add(w)
            if strictly_meets(direction, c.cell[a], c.cell[b]) \
                    and not strictly_meets(direction, placed.get(a, c.cell[a]), placed.get(b, c.cell[b])):
                out.append(w)
    return sorted(out, key=lambda w: (int(w[0]), w[1], int(w[2])))


def apply_spec(c: Census, chosen: list, after: dict, hold: dict | None = None) -> dict:
    """The accepted candidates as one tools/place_by_hand spec (TODO S-2 / R.4 step 2, the user, 2026-10-10: "Ship
    the fix, skip the doubtful for now"), which `tools/place_by_hand.py apply` writes into data/overlays/spaces.json
    as hand lines (`origin: hand`). `after` is the client's dump with every candidate in a scratch overlay (--check).
    A candidate is accepted when the client removes all the arrows it proposes to ("as proposed") and none of them is
    of a doubtful class (a one-room jump, "squeeze", or a stretched road or river, which the user has not ruled on);
    `hold` names more to keep back. Each line's evidence names the candidate, the arrows it removes and its undo.
    Returns {"spec": ..., "accepted": [...], "held": [{"id", "reason"}]}."""
    later = Census(after)
    still = {(w[0], w[1], w[2]) for w in later.arrows()}
    hold = hold or {}
    accepted, held = [], []
    spec = {"name": "arrows", "who": APPLY_WHO, "queries": [], "rooms": [], "spaces": {}, "watch": []}
    for cand in chosen:
        rooms = set(cand["rooms"]) | ({cand["shares_with"]} if cand.get("shares_with") else set())
        gone = sorted((w for w in c.arrows() if (w[0] in rooms or w[2] in rooms) and (w[0], w[1], w[2]) not in still),
                      key=lambda w: (int(w[0]), w[1], int(w[2])))
        causes = collections.Counter(c.cause(w) for w in gone)
        verdict = cand.get("client_after", {}).get("verdict")
        reason = ""
        broken = breaks(c, cand)
        if cand["id"] in hold:
            reason = "held: %s" % hold[cand["id"]]
        elif verdict != "as proposed":
            reason = "partial: the client keeps %d of its arrows" % cand.get("client_after", {}).get("arrows", -1)
        elif any(causes[x] for x in DOUBTFUL_CAUSES):
            reason = "doubtful: removes %s" % ", ".join("%d %s" % (causes[x], x) for x in DOUBTFUL_CAUSES if causes[x])
        elif broken:
            reason = "breaks %d ways that meet today (%s)" % (len(broken), ", ".join(
                "%s %s->%s %s" % (w[0], w[1], w[2], w[3]) for w in broken[:4]))
        if reason:
            held.append({"id": cand["id"], "kind": cand["kind"], "rooms": cand["rooms"], "reason": reason})
            continue
        undo = "undo: take the lines tagged arrow:%s out of %s and run tools/place_by_hand.py apply %s" % (
            cand["id"], APPLY_SPEC, APPLY_SPEC)
        note = "arrow:%s, %s; removes %d arrows (%s); %s" % (
            cand["id"], cand["kind"], len(gone), ", ".join(_way_text(w) for w in gone), undo)
        for move in sorted(cand["spec"]["rooms"], key=lambda m: int(m["room"][4:])):
            line = dict(move)
            line["evidence"] = "%s [%s]" % (move["evidence"], note)
            spec["rooms"].append(line)
        for sid, entry in sorted(cand["spec"]["spaces"].items()):
            line = dict(entry)
            line["evidence"] = "%s [%s]" % (entry["evidence"], note)
            spec["spaces"][sid] = line
        accepted.append({"id": cand["id"], "kind": cand["kind"], "rooms": cand["rooms"], "removed": len(gone),
                         "causes": dict(causes)})
    return {"spec": spec, "accepted": accepted, "held": held}


# --- the displaced rule at another cut (S-2, a port of space_rules_frames.gd for the survey) ---------------------

def displaced(rooms: dict, cut: int) -> dict:
    """S-2 on MMapper's cells: every way spanning `cut` cells or more (|dx|+|dy|+|dz|) is cut; each part left with 2+
    rooms is a displaced patch, its parent the first part reached over the cut ways from the world, largest first.
    The merge of split places (S-3) and the maze rules (S-4) are left out: this counts what the cut alone makes."""
    ids = list(rooms)
    edges = []
    for i in ids:
        for direction, to, _how, _flags in rooms[i].get("ways", []):
            if to != i and to in rooms and direction in OFF:
                edges.append((i, to, manhattan(tuple(rooms[i]["mm"]), tuple(rooms[to]["mm"])) >= cut))

    def parts(use_cut):
        parent = {i: i for i in ids}

        def find(i):
            while parent[i] != i:
                parent[i] = parent[parent[i]]
                i = parent[i]
            return i
        for a, b, long in edges:
            if use_cut and long:
                continue
            ra, rb = find(a), find(b)
            if ra != rb:
                parent[ra] = rb
        groups = collections.defaultdict(list)
        for i in ids:
            groups[find(i)].append(i)
        ordered = sorted(groups.values(), key=lambda g: (-len(g), min(int(x) for x in g)))
        of = {}
        for n, g in enumerate(ordered):
            for i in g:
                of[i] = n
        return ordered, of
    full, full_of = parts(False)
    cut_parts, cut_of = parts(True)
    main = set(full[0])
    world = min((n for n, g in enumerate(cut_parts) if g[0] in main), default=0)
    joins = collections.defaultdict(set)
    for a, b, long in edges:
        if long and cut_of[a] != cut_of[b]:
            joins[cut_of[a]].add(cut_of[b])
            joins[cut_of[b]].add(cut_of[a])
    depth = {world: 0}
    parent = {world: None}
    queue = [world]
    while queue:
        nxt = []
        for p in queue:
            for q in sorted(joins[p], key=lambda n: (-len(cut_parts[n]), n)):
                if q not in depth:
                    depth[q] = depth[p] + 1
                    parent[q] = p
                    nxt.append(q)
        queue = nxt
    patches = []
    for n, g in enumerate(cut_parts):
        if n == world or len(g) < 2:
            continue
        areas = collections.Counter(rooms[i].get("area", "") or "(no area)" for i in g)
        patches.append({"part": n, "rooms": len(g), "area": areas.most_common(1)[0][0],
                        "anchor": min(g, key=int), "parent": parent.get(n), "depth": depth.get(n),
                        "unjoined": n not in depth})
    singles = sum(1 for n, g in enumerate(cut_parts) if n != world and len(g) == 1)
    return {"cut": cut, "world": len(cut_parts[world]), "patches": patches, "singles": singles,
            "cut_ways": sum(1 for e in edges if e[2]), "parts": cut_parts}


# --- the report ---------------------------------------------------------------------------------------------------

def census_table(c: Census) -> dict:
    by_cause = collections.Counter()
    by_area = collections.defaultdict(collections.Counter)
    lines = set()
    others = collections.Counter()
    other_area = collections.defaultdict(collections.Counter)
    for w in c.ways:
        a, _d, b, how, _f = w
        if how == "arrow":
            cause = c.cause(w)
            by_cause[cause] += 1
            by_area[c.area(a)][cause] += 1
            lines.add(tuple(sorted((a, b), key=int)))
        elif how in ("crossing", "maze", "odd") and manhattan(c.mm[a], c.mm[b]) >= 2 or how == "crossing":
            cause = c.cause(w)
            others[cause] += 1
            other_area[c.area(a)][cause] += 1
    # Ways up and down that draw no arrow yet stand beside their partner: defects all the same (the user, 2026-10-11:
    # "If direction says up, it is up"), counted by how the window hides them and by cause.
    beside = collections.Counter()
    beside_cause = collections.Counter()
    for w in c.ways:
        kind = c.vertical_defect(w)
        if kind:
            beside[kind] += 1
            flat = c.flattened_pair(w[0], w[1], w[2]) in c.flattened()
            beside_cause["flattened_storey" if flat else "beside"] += 1
    return {"arrows": sum(by_cause.values()), "lines": len(lines), "by_cause": dict(by_cause),
            "vertical_beside": dict(beside), "vertical_beside_by_cause": dict(beside_cause),
            "defects": sum(by_cause.values()) + sum(beside.values()),
            "by_area": {k: dict(v) for k, v in by_area.items()}, "not_drawn": dict(others),
            "not_drawn_by_area": {k: dict(v) for k, v in other_area.items()}}


def doubtful(c: Census, limit: int = 6) -> dict:
    out = {"one-room jumps (MMapper squeezing)": [], "stretched roads and rivers": [], "crossing_cut ways": []}
    for w in c.ways:
        a, d, b, how, _f = w
        entry = "%s %s (%s) -%s-> %s %s (%s)" % (a, c.name(a), list(c.cell[a]), d, b, c.name(b), list(c.cell[b]))
        if how == "arrow":
            cause = c.cause(w)
            if cause == "squeeze":
                out["one-room jumps (MMapper squeezing)"].append(entry)
            elif cause == "stretched":
                out["stretched roads and rivers"].append(entry)
        elif how == "crossing":
            out["crossing_cut ways"].append(entry + " [frames %s / %s]" % (c.rooms[a]["frame"] or "world",
                                                                          c.rooms[b]["frame"] or "world"))
    return {k: {"count": len(v), "examples": v[:limit]} for k, v in out.items()}


def left_over(c: Census, chosen: list) -> dict:
    fixed = set()
    for cand in chosen:
        rooms = set(cand["rooms"])
        still = {tuple(x) for x in cand["still_arrows"]}
        for w in c.arrows():
            if (w[0] in rooms or w[2] in rooms) and (w[0], w[1], w[2]) not in still:
                fixed.add(w)
    left = collections.defaultdict(list)
    for w in c.arrows():
        if w not in fixed:
            left[c.cause(w)].append(w)
    reasons = {"one-way": "(e) one-way: the way back is another way or none; a line with one head says so",
               "unknown": "no free cell or slot found; both ends in large bodies: wants a look by hand",
               "stretched": "a road or a river whose exits are long inside one body: a hand reshape, not a move",
               "squeeze": "the middle cell is taken by a room with other ties: a hand squash of a line",
               "displaced part": "no free slot fits; a hand placement or an instance"}
    return {k: {"count": len(v), "reason": reasons.get(k, ""),
                "ways": [[w[0], w[1], w[2], c.area(w[0])] for w in v]} for k, v in left.items()}


def write_md(path, table, found, leftover, doubts, cuts, c: Census, village, checked=None):
    out = []
    p = out.append
    p("# The arrow census and proposals, 2026-10-10")
    p("")
    p("Made by `tools/arrow_census.py` over `tools/arrow_census.gd`'s dump of adra.xml with the shipped layers (TODO S-2 /"
      " R.4). **Step 1 only: nothing here is shipped.** The accepted proposals are written later into the layers"
      " (spaces.json, tools/place_by_hand specs, pandora.json, found.json through the found tool) as stated data, each"
      " with its evidence and undo; the live displaced rule keeps working as today for anything not stated.")
    p("")
    p("The user (2026-10-10): \"The displaced code should catch ANY DISPLACED rooms. No rule of 10, even rule of 1.\""
      " \"If there is an arrow - there is most likely something to fix. It should be analyzed. If it is possible to make"
      " a miniature, that fits into some place and the amount of arrows goes to 0 - win.\" \"Sometimes it might be"
      " instance instead. Or one room squash. Get rid of arrows, as much as possible.\" \"This shouldn't be a dynamic"
      " rule, this is very much desired movement.\"")
    p("")
    p("How it was made (again after any layer change): `flock /tmp/indemma-godot.lock ./run.sh --headless --script"
      " tools/arrow_census.gd -- --map=MAP.xml --out=DUMP`, then `tools/arrow_census.py --dump=DUMP"
      " --scratch-overlay=OVL`, the dump again with `--overlay=OVL --out=AFTER`, and `tools/arrow_census.py --dump=DUMP"
      " --check=AFTER --md=... --json=...`. The candidates are evaluated one by one on cells (a way meets when its"
      " rooms stand across the side, in one cell, or over and under as ExitLines.jump() allows) and then checked"
      " together in the client. `proposals.json` gives each candidate's `spec` (tools/place_by_hand form, `map:` ids,"
      " `at` the middle of the rectangle) for the apply step, its evidence and its undo.")
    p("")
    p("## 1. Arrows today")
    p("")
    p("An arrow is a way the window draws as a line with a head (ExitLines.jumps_of(), the client's defaults: same"
      " frame, the rooms do not touch). Counted per way (a two-way line is two): **%d arrows on %d lines**, all in the"
      " world's frame." % (table["arrows"], table["lines"]))
    p("")
    p("| cause | arrows |")
    p("|---|---|")
    for k, v in sorted(table["by_cause"].items(), key=lambda kv: -kv[1]):
        p("| %s | %d |" % (k, v))
    p("")
    p("Ways that draw no arrow but still join rooms that are not neighbours (counted per way):")
    p("")
    p("| class | ways |")
    p("|---|---|")
    for k, v in sorted(table["not_drawn"].items(), key=lambda kv: -kv[1]):
        p("| %s | %d |" % (k, v))
    p("")
    p("Arrows by area (the top 25):")
    p("")
    causes = sorted(table["by_cause"], key=lambda k: -table["by_cause"][k])
    p("| area | all | " + " | ".join(causes) + " |")
    p("|---|---|" + "---|" * len(causes))
    for area, counts in sorted(table["by_area"].items(), key=lambda kv: -sum(kv[1].values()))[:25]:
        p("| %s | %d | %s |" % (area, sum(counts.values()), " | ".join(str(counts.get(k, 0)) for k in causes)))
    p("")
    p("## 2. Candidates, ranked (arrows removed, least change first)")
    p("")
    chosen = found["candidates"]
    by_class = collections.Counter(x["kind"] for x in chosen)
    removed = collections.Counter()
    for x in chosen:
        removed[x["kind"]] += x["removed"]
    p("%d candidates kept of %d considered (one per room and cell, the best first). By class: %s." % (
        len(chosen), found["considered"],
        ", ".join("%s %d (%d arrows removed)" % (k, by_class[k], removed[k]) for k in by_class)))
    p("")
    if checked:
        verdicts = collections.Counter(x.get("client_after", {}).get("verdict", "") for x in chosen)
        p("**Checked in the client** (all candidates applied together in a scratch overlay, `--scratch-overlay`, then"
          " `tools/arrow_census.gd --overlay=` and `--check`; nothing written to a shipped layer): arrows %d -> %d, %d"
          " ways newly drawn as arrows, %d new cut crossings (the instances' doors, and miniatures whose door the"
          " window does not walk). Per candidate: %d as proposed, %d partial (the client keeps some arrows the finder"
          " thought removed; the column \"client\")." % (checked["arrows_before"], checked["arrows_after"],
                                                          len(checked["new_arrows"]), checked["new_crossings"],
                                                          verdicts["as proposed"], verdicts["partial"]))
        p("")
    p("| id | class | area | rooms | target | arrows before -> after | client: arrows, new cuts | breaks | touches |")
    p("|---|---|---|---|---|---|---|---|---|")
    for x in chosen:
        target = x["cells"].get("slot") if "slot" in x["cells"] else list(x["cells"].values())[:3]
        names = ", ".join("%s %s" % (i, n) for i, n in list(x["names"].items())[:3])
        if len(x["rooms"]) > 3:
            names += " (+%d)" % (len(x["rooms"]) - 3)
        ca = x.get("client_after")
        client = "%d, %d%s" % (ca["arrows"], ca["new_crossings"], "" if ca["verdict"] == "as proposed" else
                               " (partial)") if ca else "-"
        p("| %s | (%s) %s | %s | %s | %s | %d -> %d | %s | %d | %s |" % (
            x["id"], x["class"], x["kind"], x["area"], names, target if x["class"] != "b" else "own frame",
            x["arrows_before"], x["arrows_after"], client, x["breaks_touch"], "; ".join(
                "%s: %d" % (k, len(v)) for k, v in x["touches"].items()) or "-"))
    p("")
    p("## 3. Arrows no candidate removes (the to-do list), by cause")
    p("")
    for cause, entry in sorted(leftover.items(), key=lambda kv: -kv[1]["count"]):
        p("### %s: %d" % (cause, entry["count"]))
        p("")
        p(entry["reason"])
        p("")
        areas = collections.Counter(w[3] for w in entry["ways"])
        p("By area: " + ", ".join("%s %d" % kv for kv in areas.most_common(12)))
        p("")
    p("## 4. The Dunland village (the test case)")
    p("")
    p(village)
    p("")
    p("## 5. Doubtful classes for the user to rule on")
    p("")
    for k, v in doubts.items():
        p("- **%s** (%d). Examples:" % (k, v["count"]))
        for e in v["examples"]:
            p("  - %s" % e)
    p("")
    p("Questions: are the one-room jumps MMapper squeezing, to be squashed into half cells (c), or kept? Are stretched"
      " roads and rivers reshaped by hand, or left as lines? Are the cut crossings (ways into a miniature or an"
      " instance whose doors do not meet) arrows to remove too, or deliberate cuts?")
    p("")
    p("## 6. The displaced rule at cut = 2 (survey, nothing shipped)")
    p("")
    p("A Python port of S-2's cut (space_rules_frames.gd: components over the six directions, ways spanning `cut`"
      " cells or more on MMapper's grid cut; parents by the cut ways from the world, largest first). S-3's merge of"
      " split places and S-4's mazes are not run, so these are the cut's raw parts. `rule_settings.json` keeps cut 10.")
    p("")
    p("| cut | world rooms | patches (2+ rooms) | rooms in them | single rooms | cut ways | deepest nesting |")
    p("|---|---|---|---|---|---|---|")
    for r in cuts:
        p("| %d | %d | %d | %d | %d | %d | %d |" % (r["cut"], r["world"], len(r["patches"]),
                                                 sum(x["rooms"] for x in r["patches"]), r["singles"], r["cut_ways"],
                                                 max([x["depth"] or 0 for x in r["patches"]] or [0])))
    p("")
    if cuts:
        two = cuts[0]
        sizes = collections.Counter()
        for x in two["patches"]:
            n = x["rooms"]
            sizes["2" if n == 2 else "3-5" if n <= 5 else "6-20" if n <= 20 else "21-100" if n <= 100 else "100+"] += 1
        p("At cut %d, patch sizes: %s." % (two["cut"], ", ".join("%s rooms: %d" % (k, sizes[k]) for k in
                                                                 ("2", "3-5", "6-20", "21-100", "100+"))))
        depths = collections.Counter(x["depth"] for x in two["patches"])
        p("Nesting (steps from the world): %s; not joined to the world by any way: %d." % (
            ", ".join("%s: %d" % (k, v) for k, v in sorted(depths.items(), key=lambda kv: (kv[0] is None, kv[0] or 0))),
            sum(1 for x in two["patches"] if x["unjoined"])))
        p("")
        p("By area (the top 25 by patches at cut %d):" % two["cut"])
        p("")
        p("| area | patches | rooms | largest |")
        p("|---|---|---|---|")
        per = collections.defaultdict(list)
        for x in two["patches"]:
            per[x["area"]].append(x["rooms"])
        for area, ns in sorted(per.items(), key=lambda kv: -len(kv[1]))[:25]:
            p("| %s | %d | %d | %d |" % (area, len(ns), sum(ns), max(ns)))
    p("")
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(out) + "\n")


def write_stack_md(path, stacks, table):
    out = []
    p = out.append
    indoor = [s for s in stacks if s["indoor"]]
    outdoor = [s for s in stacks if not s["indoor"]]
    p("# Flattened storeys: stack proposals for review, 2026-10-11")
    p("")
    p("Made by `tools/arrow_census.py --stack-json=... --stack-md=...` over `tools/arrow_census.gd`'s dump of adra.xml"
      " with the shipped layers. **Proposals only: nothing is applied.** The user's rule (2026-10-11): \"First check is"
      " direction, then all the rest. If direction says up, it is up.\"")
    p("")
    p("A flattened storey is a way up from a lower room to an upper room that MMapper drew on the same storey, beside"
      " it, where the upper room's body along the ground does not reach the lower one's and, moved back by the pair's"
      " offset, lands on the lower body's cells: an upper floor laid out next to its ground floor. The proposal moves"
      " the upper group onto the lower group's footprint one storey up, in the lower room's frame (`at` is the cell"
      " and storey; `was` the cell today). `clashes` names rooms already in a target cell; `large` marks a group the"
      " walk stopped at %d rooms (a whole region, not a house: review with care)." % GROUP_MOST)
    p("")
    p("Ways up and down drawn beside their partner without an arrow (counted as defects now): %s; by cause %s."
      % (table.get("vertical_beside", {}), table.get("vertical_beside_by_cause", {})))
    p("")
    for title, rows in (("Indoor (%d)" % len(indoor), indoor), ("Outdoor slopes (%d), listed apart" % len(outdoor),
                                                                outdoor)):
        p("## " + title)
        p("")
        p("| id | lower -> upper | area | frame | offset | rooms moved | mirrored | clashes | large |")
        p("|---|---|---|---|---|---|---|---|---|")
        for s in rows:
            p("| %s | %s %s -> %s %s | %s | %s | %s | %d | %d | %d | %s |" % (
                s["id"], s["lower"], s["lower_name"], s["upper"], s["upper_name"], s["area"], s["frame"],
                s["offset"], len(s["rooms"]), len(s["mirrored"]), len(s["clashes"]), "yes" if s["large"] else ""))
        p("")
    p("To accept one: say its id; it is then written as a stored hand placement (tools/place_by_hand spec, evidence"
      " `stack:<lower>-<upper>`, its undo) like the arrows of S-2 step 2.")
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(out) + "\n")


def village_note(c: Census, chosen: list) -> str:
    ids = {"13789", "13788", "13787"}
    if not ids <= set(c.rooms):
        return "Not on this map."
    for x in chosen:
        if ids <= set(x["rooms"]):
            ca = x.get("client_after")
            return ("%s: (%s) %s of %s at %s, anchored %s; arrows %d -> %d; touches %s.%s" % (
                x["id"], x["class"], x["kind"], ", ".join(x["rooms"]), x["cells"].get("slot", x["cells"]),
                x.get("anchor", {}), x["arrows_before"], x["arrows_after"], x["touches"] or "nothing",
                " The client, with it in a scratch overlay: %d arrows and %d new cuts on its rooms (%s)."
                % (ca["arrows"], ca["new_crossings"], ca["verdict"]) if ca else ""))
    return "No candidate holds 13789/13788/13787."


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--dump", required=True)
    parser.add_argument("--md")
    parser.add_argument("--json")
    parser.add_argument("--cuts", default="2,10")
    parser.add_argument("--scratch-overlay", help="write the candidates as one overlay for a client check")
    parser.add_argument("--check", help="a dump made with the scratch overlay: the client's verdict on the candidates")
    parser.add_argument("--only", default="", help="with --scratch-overlay: these candidate ids only (A001,A019)")
    parser.add_argument("--apply", help="with --check: write the accepted candidates as this tools/place_by_hand spec "
                                        "(then: tools/place_by_hand.py apply SPEC)")
    parser.add_argument("--from", dest="from_", help="the published proposals (proposals.json) instead of a new "
                        "finder run: each kept only while it still holds on this dump (still_holds())")
    parser.add_argument("--hold", default="", help="with --apply: a JSON file {candidate id: why} of candidates kept "
                                                   "back besides the partial, the doubtful and the breaking")
    parser.add_argument("--stack-json", help="the flattened storeys' stack proposals, for the user's review (never "
                                             "applied by this tool)")
    parser.add_argument("--stack-md", help="the same as a short Markdown page")
    args = parser.parse_args(argv)
    if args.apply and not args.check:
        parser.error("--apply needs --check (the client's verdict)")
    dump = json.loads(_read(args.dump))
    c = Census(dump)
    table = census_table(c)
    found = c.find()
    if args.from_:
        published = json.loads(_read(args.from_))["candidates"]
        kept = []
        for cand in published:
            why = still_holds(c, cand)
            if why:
                print("arrow_census: %s no longer holds: %s" % (cand["id"], why))
            else:
                kept.append(cand)
        print("arrow_census: %d of %d published candidates still hold (%s)" % (len(kept), len(published), args.from_))
        found = {"candidates": kept, "considered": len(published)}
    leftover = left_over(c, found["candidates"])
    doubts = doubtful(c)
    cuts = [displaced(dump["rooms"], int(x)) for x in args.cuts.split(",") if x]
    for r in cuts:
        r.pop("parts")
    print("arrow_census: %d arrows on %d lines; %s" % (table["arrows"], table["lines"], table["by_cause"]))
    print("arrow_census: %d ways up or down drawn beside without an arrow %s %s; %d defects in all" % (
        sum(table["vertical_beside"].values()), table["vertical_beside"], table["vertical_beside_by_cause"],
        table["defects"]))
    if args.stack_json or args.stack_md:
        stacks = c.stack_proposals()
        indoor = [p for p in stacks if p["indoor"]]
        print("arrow_census: stack proposals: %d (%d indoor, %d outdoor)" % (len(stacks), len(indoor),
                                                                          len(stacks) - len(indoor)))
        if args.stack_json:
            with open(args.stack_json, "w", encoding="utf-8") as f:
                json.dump({"schema": 1, "made": "2026-10-11", "map": dump.get("map", ""), "class": "stack",
                           "applied": False, "proposals": stacks}, f, indent=1, sort_keys=True, ensure_ascii=False)
                f.write("\n")
        if args.stack_md:
            write_stack_md(args.stack_md, stacks, table)
    print("arrow_census: %d candidates; %d arrows left" % (len(found["candidates"]),
                                                           sum(v["count"] for v in leftover.values())))
    for r in cuts:
        print("arrow_census: cut %d: %d patches, %d rooms" % (r["cut"], len(r["patches"]),
                                                             sum(x["rooms"] for x in r["patches"])))
    checked = None
    if args.check:
        checked = check(c, found["candidates"], json.loads(_read(args.check)))
        print("arrow_census: client check: %d -> %d arrows, %d new arrows, %d new crossings" % (
            checked["arrows_before"], checked["arrows_after"], len(checked["new_arrows"]), checked["new_crossings"]))
    if args.apply:
        applied = apply_spec(c, found["candidates"], json.loads(_read(args.check)),
                             json.loads(_read(args.hold)) if args.hold else {})
        with open(args.apply, "w", encoding="utf-8") as f:
            json.dump(applied["spec"], f, indent=1, ensure_ascii=False)
            f.write("\n")
        by_kind = collections.Counter(a["kind"] for a in applied["accepted"])
        print("arrow_census: apply: %d accepted (%s), %d arrows; %d held -> %s" % (
            len(applied["accepted"]), dict(by_kind), sum(a["removed"] for a in applied["accepted"]),
            len(applied["held"]), args.apply))
        for h in applied["held"]:
            print("arrow_census: held %s %s %s: %s" % (h["id"], h["kind"], ",".join(h["rooms"][:3]), h["reason"]))
    village = village_note(c, found["candidates"])
    print("arrow_census: village: %s" % village)
    if args.scratch_overlay:
        only = set(x for x in args.only.split(",") if x) or None
        with open(args.scratch_overlay, "w", encoding="utf-8") as f:
            json.dump(scratch_overlay(c, found["candidates"], only), f, indent=1)
    if args.md:
        write_md(args.md, table, found, leftover, doubts, cuts, c, village, checked)
    if args.json:
        payload = {"schema": 1, "made": "2026-10-10", "map": dump.get("map", ""), "census": table,
                   "candidates": found["candidates"], "left": leftover, "client_check": checked, "doubtful": doubts,
                   "displaced": [{k: v for k, v in r.items()} for r in cuts],
                   "apply": "not yet: a later step writes each accepted candidate into the layers with evidence "
                            "'arrow:<id>' and its undo"}
        with open(args.json, "w", encoding="utf-8") as f:
            json.dump(payload, f, indent=1, sort_keys=True)
            f.write("\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
