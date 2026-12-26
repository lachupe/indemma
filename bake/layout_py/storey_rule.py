"""StoreyRule (tools/found_gd/layout/storey_rule.gd), the one owner of the rule that a world room keeps a storey off the ground only with a
reason (rock under it, a room it stacks on, its words, a decision or a hand's statement); the others stand on storey 0, and a room
dropped onto an occupied cell shares it in halves where its ways allow. settle() decides and moves the rooms of the layout state."""
from __future__ import annotations

import json
import os
import re

from bake.layout_py import godot_math as gm
from bake.layout_py import map_layout as ml
from bake.layout_py.map_layout import put
from bake.layout_py import rect_index
from bake.layout_py import room_positions
from bake.layout_py import space_schema
from bake.layout_py.godot_values import Vector2i, Vector3i
from bake.shared import hand_layer_files
from bake.shared.paths import ROOT as PROJECT

STATEMENTS = os.path.relpath(hand_layer_files.path_of("heights"), PROJECT).replace(os.sep, "/")
DECISIONS = "data/world/bake.json"
COMPASS = ("north", "east", "south", "west")
OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east"}
ROCK = ("TUNNEL", "CAVERN")
HOLDERS = ("stacked", "decided", "hand")
WAY_IN_REACH = 3
TOUCH = 1e-6
WORDS = ("(?i)\\b(flets?|talans?|tree ?houses?|platforms?|towers?|battlements?|ramparts?|wall ?walk|tree ?tops?|forest canopy|"
         "top of (?:an? |the )?(?:\\w+ ){0,2}tree)\\b|\\b(?:in|on|up) a tree\\b|\\bin the branches\\b")


class Given:
    def __init__(self, statements=None, keep=None, zero=None):
        self.statements = [] if statements is None else statements
        self.keep = [] if keep is None else keep
        self.zero = [] if zero is None else zero


class Frame:
    def __init__(self, layout):
        self.layout = layout
        self.world = {}
        self.z = {}
        self.rect = {}
        self.links = {}

    def name_of(self, id):
        return str(self.layout.rooms[id].get("name", ""))

    def text_of(self, id):
        said = self.layout.rooms[id].get("fields", {}).get("description", [])
        return str(said[0]) if said else ""

    def exits_of(self, id):
        return self.layout.rooms[id].get("exits", {})

    def targets(self, id, direction):
        return [str(target) for target in self.exits_of(id).get(direction, {}).get("outgoing", []) if str(target) in self.layout.rooms]

    def overlap(self, a, b):
        one = self.rect[a]
        two = self.rect[b]
        one_end, two_end = gm.rect_end(one), gm.rect_end(two)
        return min(one_end[0], two_end[0]) - max(one.x, two.x) > TOUCH and min(one_end[1], two_end[1]) - max(one.y, two.y) > TOUCH


class StoreyInputs(ValueError):
    pass


def _read(path):
    full = os.path.join(PROJECT, path)
    if not os.path.isfile(full):
        raise StoreyInputs("the storey rule reads %s, and it is not there" % path)
    with open(full, encoding="utf-8") as handle:
        try:
            return json.load(handle)
        except ValueError as error:
            raise StoreyInputs("the storey rule reads %s, and it is not JSON: %s" % (path, error)) from None


def given():
    read = Given()
    hand = _read(STATEMENTS)
    if isinstance(hand, dict) and isinstance(hand.get("statements"), list):
        read.statements = hand["statements"]
    recipe = _read(DECISIONS)
    if isinstance(recipe, dict) and isinstance(recipe.get("heights"), dict):
        heights = recipe["heights"]
        if isinstance(heights.get("storey_keep"), list):
            read.keep = heights["storey_keep"]
        if isinstance(heights.get("storey_zero"), list):
            read.zero = heights["storey_zero"]
    return read


def settle(layout, start=None):
    from bake.layout_py import layout_seat
    from bake.layout_py import layout_placement as placement
    decided = decide(layout, start if start is not None else given())
    moved = apply(layout, decided)
    put(layout, "storey_rule", decided)
    if moved > 0:
        put(layout, "surface_version", layout.surface_version + 1)
        if layout.frames.spaces:
            placement.stand_spaces(layout)
            layout_seat.realise(layout)
    return moved


def decide(layout, start):
    frame = _frame(layout)
    storeys = {}
    dropped = []
    statements = _valid(start.statements, frame)
    _reasons(frame, start, storeys, dropped)
    _hand(frame, statements, storeys, dropped)
    _groups(frame, start, statements, storeys)
    dropped = [entry for entry in dropped if entry["room"] not in storeys]
    squeezed = []
    occupied = []
    _squeeze(frame, storeys, dropped, squeezed, occupied)
    kept = {entry["room"]: True for entry in occupied}
    dropped = [entry for entry in dropped if entry["room"] not in kept]
    return {"storeys": storeys, "dropped": dropped, "squeezed": squeezed, "occupied": occupied}


def apply(layout, decided):
    moved = 0
    for entry in decided["dropped"]:
        moved += _stand(layout, str(entry["room"]), 0, "no reason for storey %d" % int(entry["was"]))
    for entry in decided["squeezed"]:
        moved += _halve(layout, str(entry["room"]), entry["rect"])
    storeys = decided["storeys"]
    for id in storeys:
        moved += _stand(layout, id, int(storeys[id]["storey"]), str(storeys[id]["reason"]))
    return moved


def _frame(layout):
    frame = Frame(layout)
    for key in layout.rooms:
        id = str(key)
        if ml.frame_of(layout, id) == ml.WORLD and not ml.realised(layout, id):
            frame.world[id] = True
            frame.z[id] = ml.cell_of(layout, id)[2]
            frame.rect[id] = ml.rect_of(layout, id)
    seen = {}
    for id in _sorted(frame.world.keys()):
        for direction in ml.VERTICAL:
            for other in frame.targets(id, direction):
                if other in frame.world and other != id:
                    _link(frame, seen, other if direction == "up" else id, id if direction == "up" else other)
    for id in _sorted(frame.world.keys()):
        for way in _cut_off_ways(frame, id):
            if str(way[0]) in ml.VERTICAL:
                _link(frame, seen, str(way[1]) if way[0] == "up" else id, id if way[0] == "up" else str(way[1]))
    return frame


def _link(frame, seen, upper, lower):
    key = upper + ">" + lower
    if key in seen:
        return
    seen[key] = True
    link = {"upper": upper, "lower": lower}
    for end in (upper, lower):
        frame.links.setdefault(end, []).append(link)


def _cut_off_ways(frame, id):
    ways = []
    exits = frame.exits_of(id)
    for direction in exits:
        for other in frame.targets(id, str(direction)):
            if other in frame.world and other != id:
                return []
    layout = frame.layout
    here = ml.cell_of(layout, id)
    for direction in exits:
        for other in frame.targets(id, str(direction)):
            space = ml.space_of(layout, other)
            if space == ml.WORLD or space not in layout.frames.spaces:
                continue
            front = space_schema.front_room(layout.frames.spaces[space])
            if front == "" or front == id or front not in frame.world:
                continue
            there = ml.cell_of(layout, front)
            if max(abs(there[0] - here[0]), abs(there[1] - here[1])) <= WAY_IN_REACH:
                ways.append([str(direction), front])
    return ways


_GODOT_INT = re.compile(r"\s*[-+]?\d+")


def _godot_int(text):
    if text.isdigit():
        return int(text)
    match = _GODOT_INT.match(text)
    return int(match.group(0)) if match else 0


def _sorted(ids):
    return sorted(ids, key=lambda s: (_godot_int(s), s))


def _middle(rect):
    return Vector2i(gm.floori(rect.x + rect.w / 2.0 + 0.5), gm.floori(rect.y + rect.h / 2.0 + 0.5))


def _rock(frame):
    under = {}
    layout = frame.layout
    for key in layout.rooms:
        id = str(key)
        if ml.terrain_of(layout, id) not in ROCK:
            continue
        if id in frame.world:
            at = _middle(frame.rect[id])
            storey = frame.z[id]
        else:
            drawn = layout.rooms[id]["map_position_enu"]
            at = Vector2i(int(drawn[0]), int(drawn[1]))
            storey = int(drawn[2])
        under.setdefault(at, []).append([storey, id])
    return under


def _forced(start):
    return {str(entry["room"]): True for entry in start.zero}


def _reasons(frame, start, storeys, dropped):
    kept = {str(entry["room"]): entry for entry in start.keep}
    forced = _forced(start)
    rock = _rock(frame)
    words = re.compile(WORDS, re.ASCII)
    for id in _sorted(frame.world.keys()):
        z = frame.z[id]
        if z == 0:
            continue
        below = [str(held[1]) for held in rock.get(_middle(frame.rect[id]), ()) if int(held[0]) < z and str(held[1]) != id]
        if below:
            below.sort()
            storeys[id] = {"storey": z, "reason": "rock:%s" % below[0], "origin": "bake rule", "was": z}
            continue
        if id in forced:
            dropped.append({"room": id, "was": z, "name": frame.name_of(id)})
            continue
        reason = []
        climbs_to = False
        for link in frame.links.get(id, ()):
            other = link["lower"] if link["upper"] == id else link["upper"]
            climbs_to = climbs_to or link["upper"] == id
            if not reason and frame.z[other] != z and frame.overlap(id, other):
                reason = ["stacked:%s" % other, "layout"]
        if not reason and z > 0 and climbs_to:
            for field, said in (("name", frame.name_of(id)), ("description", frame.text_of(id))):
                found = words.search(str(said))
                if found is not None:
                    reason = ["words:%s:%s" % (found.group(0).lower(), field), "bake rule"]
                    break
        if not reason and id in kept:
            reason = ["decided:%s" % str(kept[id]["reason"]), str(kept[id].get("origin", "decision"))]
        if not reason:
            dropped.append({"room": id, "was": z, "name": frame.name_of(id)})
        else:
            storeys[id] = {"storey": z, "reason": reason[0], "origin": reason[1], "was": z}


def _whole(value):
    if isinstance(value, bool):
        return False
    return isinstance(value, int) or (isinstance(value, float) and gm.is_equal_approx(value, gm.roundf(value)))


def _valid(raw, frame):
    valid = []
    for given_row in raw:
        if not isinstance(given_row, dict):
            continue
        row = given_row
        kind = str(row.get("kind", ""))
        named = [str(room) for room in (row.get("rooms", []) if isinstance(row.get("rooms"), list) else [])]
        said = True
        for field in ("reason", "author", "made"):
            said = said and row.get(field) is not None and str(row[field]).strip() != ""
        if not said or any(room not in frame.world for room in named):
            continue
        if kind == "storey" and len(named) == 1 and _whole(row.get("storey")):
            valid.append({"id": str(row.get("id", "")), "kind": "storey", "rooms": named, "to": int(row["storey"])})
        elif kind == "above" and isinstance(row.get("storey"), bool) and bool(row["storey"]) and len(named) == 2 and named[0] != named[1] \
                and (row.get("by_at_least") is None or (isinstance(row["by_at_least"], (int, float)) and not isinstance(row["by_at_least"], bool))):
            valid.append({"id": str(row.get("id", "")), "kind": "above", "rooms": named})
    return valid


def _hand(frame, statements, storeys, dropped):
    for statement in statements:
        if statement["kind"] == "above":
            upper = statement["rooms"][0]
            lower = statement["rooms"][1]
            base = int(storeys[lower]["storey"]) if lower in storeys else 0
            storeys[upper] = {"storey": base + 1, "reason": "hand:%s" % statement["id"], "origin": "hand", "was": frame.z[upper]}
    for statement in statements:
        if statement["kind"] != "storey":
            continue
        room = statement["rooms"][0]
        to = statement["to"]
        for at in range(len(dropped) - 1, -1, -1):
            if dropped[at]["room"] == room:
                del dropped[at]
        storeys.pop(room, None)
        if to != 0:
            storeys[room] = {"storey": to, "reason": "hand:%s" % statement["id"], "origin": "hand", "was": frame.z[room]}
        elif frame.z[room] != 0:
            dropped.append({"room": room, "was": frame.z[room], "name": frame.name_of(room)})


def _groups(frame, start, statements, storeys):
    out = _forced(start)
    for statement in statements:
        if statement["kind"] == "storey" and int(statement["to"]) == 0:
            out[statement["rooms"][0]] = True
    off = {}
    for id in frame.world:
        if frame.z[id] != 0 and id not in out:
            off[id] = True
    joined = {}
    for id in off:
        for direction in COMPASS:
            for other in frame.targets(id, direction):
                if other in off and other != id and frame.z[other] == frame.z[id]:
                    for one, two in ((id, other), (other, id)):
                        joined.setdefault(one, {})[two] = True
    seen = {}
    for begin in _sorted(off.keys()):
        if begin in seen:
            continue
        group = []
        todo = [begin]
        seen[begin] = True
        while todo:
            at = todo.pop()
            group.append(at)
            for other in joined.get(at, {}):
                if other not in seen:
                    seen[other] = True
                    todo.append(other)
        holders = [id for id in group if id in storeys and int(storeys[id]["was"]) == frame.z[id]
                   and str(storeys[id]["reason"]).split(":")[0] in HOLDERS]
        if not holders:
            continue

        def before(a, b):
            stacked_a = str(storeys[a]["reason"]).startswith("stacked:")
            stacked_b = str(storeys[b]["reason"]).startswith("stacked:")
            return stacked_a if stacked_a != stacked_b else _godot_int(a) < _godot_int(b)

        holders = gm.sorted_by(holders, before)
        for id in group:
            if id not in storeys:
                storeys[id] = {"storey": frame.z[id], "reason": "group:%s" % holders[0], "origin": "bake rule", "was": frame.z[id]}


def _cells(rect):
    return [Vector2i(x, y)
            for x in range(gm.floori(rect.x + 0.5), gm.floori(rect.x + rect.w - 1e-9 + 0.5) + 1)
            for y in range(gm.floori(rect.y + 0.5), gm.floori(rect.y + rect.h - 1e-9 + 0.5) + 1)]


def _one_cell(rect):
    return abs(rect.w - 1.0) < 1e-9 and abs(rect.h - 1.0) < 1e-9 \
        and abs(rect.x + 0.5 - gm.roundf(rect.x + 0.5)) < 1e-9 and abs(rect.y + 0.5 - gm.roundf(rect.y + 0.5)) < 1e-9


def _compass(frame, id):
    from bake.shared import exit_rule
    found = {"north": 0, "east": 0, "south": 0, "west": 0}
    exits = frame.exits_of(id)
    for direction in COMPASS:
        if exit_rule.exit_of(exits.get(direction, {})):
            found[direction] = len(frame.targets(id, direction))
    return found


def _rect_equal_approx(a, b):
    return all(gm.is_equal_approx32(p, q) for p, q in zip(a, b))


def _squeeze(frame, storeys, dropped, squeezed, occupied):
    going = {entry["room"]: True for entry in dropped}
    held = {}
    for id in frame.world:
        if id in going or frame.z[id] != 0:
            continue
        for cell in _cells(frame.rect[id]):
            held.setdefault(cell, []).append(id)
    order = gm.sorted_by(list(dropped), lambda a, b: len(a["room"]) < len(b["room"]) if len(a["room"]) != len(b["room"]) else a["room"] < b["room"])
    for entry in order:
        id = entry["room"]
        mine = frame.rect[id]
        cells = _cells(mine)
        there = []
        for cell in cells:
            for other in held.get(cell, ()):
                if other not in there and frame.overlap(id, other):
                    there.append(other)
        there = _sorted(there)
        if not there:
            for cell in cells:
                held.setdefault(cell, []).append(id)
            continue
        occupant = there[0]
        fit = ""
        if len(there) == 1 and _one_cell(mine) and _one_cell(frame.rect[occupant]) and _rect_equal_approx(mine, frame.rect[occupant]):
            wants = _compass(frame, id)
            theirs = _compass(frame, occupant)
            sides = gm.sorted_by(list(COMPASS), lambda a, b: int(wants[a]) > int(wants[b]) if int(wants[a]) != int(wants[b])
                                 else COMPASS.index(a) < COMPASS.index(b))
            for side in sides:
                if int(wants[OPPOSITE[side]]) == 0 and int(theirs[side]) == 0:
                    fit = side
                    break
        if fit == "":
            storeys[id] = {"storey": int(entry["was"]), "reason": "occupied:%s" % occupant, "origin": "bake rule", "was": int(entry["was"])}
            occupied.append({"room": id, "storey": int(entry["was"]), "with": occupant, "name": frame.name_of(id)})
            continue
        west = mine.x
        south = mine.y
        halves = {
            "north": [gm.rect2((west, south + 0.5), (1.0, 0.5)), gm.rect2((west, south), (1.0, 0.5))],
            "south": [gm.rect2((west, south), (1.0, 0.5)), gm.rect2((west, south + 0.5), (1.0, 0.5))],
            "east": [gm.rect2((west + 0.5, south), (0.5, 1.0)), gm.rect2((west, south), (0.5, 1.0))],
            "west": [gm.rect2((west, south), (0.5, 1.0)), gm.rect2((west + 0.5, south), (0.5, 1.0))]}
        frame.rect[id] = halves[fit][0]
        frame.rect[occupant] = halves[fit][1]
        squeezed.append({"room": id, "rect": _listed(halves[fit][0]), "with": occupant, "side": fit})
        squeezed.append({"room": occupant, "rect": _listed(halves[fit][1]), "with": id, "side": OPPOSITE[fit]})


def _listed(rect):
    return [rect.x, rect.y, rect.w, rect.h]


def _stand(layout, id, storey, evidence):
    cell = ml.cell_of(layout, id)
    if cell[2] == storey:
        return 0
    room_positions.move_world_room(layout, id, Vector3i(cell[0], cell[1], storey),
                                   {"by": "rule", "rule": "storeys", "evidence": evidence, "from": cell, "anchor": ""},
                                   layout.rects.centres.get(id, gm.INF2))
    return 1


def _halve(layout, id, rect):
    size = gm.v2(float(rect[2]), float(rect[3]))
    before = ml.cells_under(layout, id)
    layout.rects.sizes[id] = size
    layout.rects.centres[id] = gm.v2(float(rect[0]) + size[0] * 0.5, float(rect[1]) + size[1] * 0.5)
    cells = ml.own_world_cells(layout)
    now = ml.cells_under(layout, id)
    rect_index.leave(cells, id, [cell for cell in before if cell not in now])
    rect_index.enter(cells, id, now)
    return 1
