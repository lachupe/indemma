from __future__ import annotations

import json
import math
import os
import re

from bake.layout_py import godot_math as gm
from bake.shared import exit_rule, paths

STATEMENTS_REL = os.path.join("data", "overlays", "heights_hand.json")
DECISIONS_REL = os.path.join("data", "world", "bake.json")
COMPASS = ("north", "east", "south", "west")
OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east"}
VERTICAL = ("up", "down")
ROCK = frozenset(("TUNNEL", "CAVERN"))
HOLDERS = frozenset(("stacked", "decided", "hand"))
WAY_IN_REACH = 3
TOUCH = 1e-6
WORDS = re.compile(
    r"\b(flets?|talans?|tree ?houses?|platforms?|towers?|battlements?|ramparts?|wall ?walk|tree ?tops?|forest canopy|"
    r"top of (?:an? |the )?(?:\w+ ){0,2}tree)\b|\b(?:in|on|up) a tree\b|\bin the branches\b",
    re.IGNORECASE | re.ASCII,
)


class Given:
    def __init__(self, statements=None, keep=None, zero=None):
        self.statements = list(statements or ())
        self.keep = list(keep or ())
        self.zero = list(zero or ())


class Frame:
    def __init__(self, rooms, world, z, rect, space_of=None, space_front=None, cells=None):
        self.rooms = rooms
        self.world = world
        self.z = z
        self.rect = rect
        self.cells = cells if cells is not None else {rid: (*_middle(rect[rid]), z[rid]) for rid in world}
        self.space_of = space_of or {}
        self.space_front = space_front or {}
        self.links = {}

    def name_of(self, rid):
        return str(self.rooms[rid].get("name", ""))

    def text_of(self, rid):
        said = self.rooms[rid].get("fields", {}).get("description", ())
        if isinstance(said, str):
            return said
        return str(said[0]) if said else ""

    def terrain_of(self, rid):
        fields = self.rooms[rid].get("fields", {})
        terrain = fields.get("terrain")
        if isinstance(terrain, str):
            return terrain or "FIELD"
        return str(terrain[0]) if terrain else "FIELD"

    def exits_of(self, rid):
        return self.rooms[rid].get("exits", {})

    def targets(self, rid, direction):
        entry = self.exits_of(rid).get(direction) or {}
        return [str(target) for target in entry.get("outgoing", ()) if str(target) in self.rooms]

    def overlap(self, a, b):
        ax, ay, aw, ah = self.rect[a]
        bx, by, bw, bh = self.rect[b]
        return min(gm.r(ax + aw), gm.r(bx + bw)) - max(ax, bx) > TOUCH and min(gm.r(ay + ah), gm.r(by + bh)) - max(ay, by) > TOUCH


def given(project=None):
    root = project or paths.ROOT
    statements, keep, zero = [], [], []
    hand_path = os.path.join(root, STATEMENTS_REL)
    if os.path.exists(hand_path):
        with open(hand_path, encoding="utf-8") as handle:
            hand = json.load(handle)
        if isinstance(hand, dict) and isinstance(hand.get("statements"), list):
            statements = hand["statements"]
    recipe_path = os.path.join(root, DECISIONS_REL)
    if os.path.exists(recipe_path):
        with open(recipe_path, encoding="utf-8") as handle:
            recipe = json.load(handle)
        heights = recipe.get("heights") if isinstance(recipe, dict) else None
        if isinstance(heights, dict):
            if isinstance(heights.get("storey_keep"), list):
                keep = heights["storey_keep"]
            if isinstance(heights.get("storey_zero"), list):
                zero = heights["storey_zero"]
    return Given(statements, keep, zero)


def _sorted_ids(ids):
    return sorted(ids, key=lambda rid: (int(rid), rid))


def _middle(rect):
    return (math.floor(rect[0] + rect[2] / 2.0 + 0.5), math.floor(rect[1] + rect[3] / 2.0 + 0.5))


def _cut_off_ways(frame, rid):
    exits = frame.exits_of(rid)
    for direction in exits:
        for other in frame.targets(rid, str(direction)):
            if other in frame.world and other != rid:
                return []
    hx, hy = frame.cells[rid][0], frame.cells[rid][1]
    ways = []
    for direction in exits:
        for other in frame.targets(rid, str(direction)):
            space = frame.space_of.get(other, "")
            if not space or space not in frame.space_front:
                continue
            front = frame.space_front[space]
            if not front or front == rid or front not in frame.world:
                continue
            tx, ty = frame.cells[front][0], frame.cells[front][1]
            if max(abs(tx - hx), abs(ty - hy)) <= WAY_IN_REACH:
                ways.append((str(direction), front))
    return ways


def _build_links(frame):
    seen = set()

    def link(upper, lower):
        key = upper + ">" + lower
        if key in seen:
            return
        seen.add(key)
        entry = {"upper": upper, "lower": lower}
        frame.links.setdefault(upper, []).append(entry)
        frame.links.setdefault(lower, []).append(entry)

    ordered = _sorted_ids(frame.world)
    for rid in ordered:
        for direction in VERTICAL:
            for other in frame.targets(rid, direction):
                if other in frame.world and other != rid:
                    link(other if direction == "up" else rid, rid if direction == "up" else other)
    for rid in ordered:
        for direction, front in _cut_off_ways(frame, rid):
            if direction in VERTICAL:
                link(front if direction == "up" else rid, rid if direction == "up" else front)


def _rock(frame):
    under = {}
    for rid in frame.rooms:
        if frame.terrain_of(rid) not in ROCK:
            continue
        if rid in frame.world:
            at = _middle(frame.rect[rid])
            storey = frame.z[rid]
        else:
            room = frame.rooms[rid]
            drawn = room.get("map_position_enu") or room["coord"]
            at = (int(drawn[0]), int(drawn[1]))
            storey = int(drawn[2])
        under.setdefault(at, []).append((storey, rid))
    return under


def _forced(from_given):
    return {str(entry["room"]) for entry in from_given.zero}


def _whole(value):
    if isinstance(value, bool):
        return False
    if isinstance(value, int):
        return True
    return isinstance(value, float) and gm.is_equal_approx(value, gm.roundf(value))


def _valid(raw, frame):
    valid = []
    for row in raw:
        if not isinstance(row, dict):
            continue
        kind = str(row.get("kind", ""))
        rooms = row.get("rooms")
        named = [str(room) for room in rooms] if isinstance(rooms, list) else []
        said = all(row.get(field) is not None and str(row[field]).strip() != "" for field in ("reason", "author", "made"))
        if not said or any(room not in frame.world for room in named):
            continue
        if kind == "storey" and len(named) == 1 and _whole(row.get("storey")):
            valid.append({"id": str(row.get("id", "")), "kind": "storey", "rooms": named, "to": int(row["storey"])})
        elif (
            kind == "above"
            and isinstance(row.get("storey"), bool)
            and row.get("storey")
            and len(named) == 2
            and named[0] != named[1]
            and (row.get("by_at_least") is None or (isinstance(row.get("by_at_least"), (int, float)) and not isinstance(row.get("by_at_least"), bool)))
        ):
            valid.append({"id": str(row.get("id", "")), "kind": "above", "rooms": named})
    return valid


def _reasons(frame, from_given, storeys, dropped):
    kept = {str(entry["room"]): entry for entry in from_given.keep}
    forced = _forced(from_given)
    rock = _rock(frame)
    for rid in _sorted_ids(frame.world):
        z = frame.z[rid]
        if z == 0:
            continue
        below = sorted(other for storey, other in rock.get(_middle(frame.rect[rid]), ()) if storey < z and other != rid)
        if below:
            storeys[rid] = {"storey": z, "reason": "rock:%s" % below[0], "origin": "bake rule", "was": z}
            continue
        if rid in forced:
            dropped.append({"room": rid, "was": z, "name": frame.name_of(rid)})
            continue
        reason = None
        climbs_to = False
        for link in frame.links.get(rid, ()):
            other = link["lower"] if link["upper"] == rid else link["upper"]
            climbs_to = climbs_to or link["upper"] == rid
            if reason is None and frame.z[other] != z and frame.overlap(rid, other):
                reason = ("stacked:%s" % other, "layout")
        if reason is None and z > 0 and climbs_to:
            for field, text in (("name", frame.name_of(rid)), ("description", frame.text_of(rid))):
                found = WORDS.search(text)
                if found is not None:
                    reason = ("words:%s:%s" % (found.group(0).lower(), field), "bake rule")
                    break
        if reason is None and rid in kept:
            reason = ("decided:%s" % str(kept[rid]["reason"]), str(kept[rid].get("origin", "decision")))
        if reason is None:
            dropped.append({"room": rid, "was": z, "name": frame.name_of(rid)})
        else:
            storeys[rid] = {"storey": z, "reason": reason[0], "origin": reason[1], "was": z}


def _hand(frame, statements, storeys, dropped):
    for statement in statements:
        if statement["kind"] == "above":
            upper, lower = statement["rooms"][0], statement["rooms"][1]
            base = int(storeys[lower]["storey"]) if lower in storeys else 0
            storeys[upper] = {"storey": base + 1, "reason": "hand:%s" % statement["id"], "origin": "hand", "was": frame.z[upper]}
    for statement in statements:
        if statement["kind"] != "storey":
            continue
        room = statement["rooms"][0]
        to = statement["to"]
        dropped[:] = [entry for entry in dropped if entry["room"] != room]
        storeys.pop(room, None)
        if to != 0:
            storeys[room] = {"storey": to, "reason": "hand:%s" % statement["id"], "origin": "hand", "was": frame.z[room]}
        elif frame.z[room] != 0:
            dropped.append({"room": room, "was": frame.z[room], "name": frame.name_of(room)})


def _groups(frame, from_given, statements, storeys):
    out = _forced(from_given)
    for statement in statements:
        if statement["kind"] == "storey" and int(statement["to"]) == 0:
            out.add(statement["rooms"][0])
    off = {rid: True for rid in frame.world if frame.z[rid] != 0 and rid not in out}
    joined = {}
    for rid in off:
        for direction in COMPASS:
            for other in frame.targets(rid, direction):
                if other in off and other != rid and frame.z[other] == frame.z[rid]:
                    joined.setdefault(rid, {})[other] = True
                    joined.setdefault(other, {})[rid] = True
    seen = set()
    for start in _sorted_ids(off):
        if start in seen:
            continue
        group = []
        todo = [start]
        seen.add(start)
        while todo:
            at = todo.pop()
            group.append(at)
            for other in joined.get(at, ()):
                if other not in seen:
                    seen.add(other)
                    todo.append(other)
        holders = [
            rid for rid in group
            if rid in storeys and int(storeys[rid]["was"]) == frame.z[rid] and str(storeys[rid]["reason"]).split(":", 1)[0] in HOLDERS
        ]
        if not holders:
            continue
        holders.sort(key=lambda rid: (0 if str(storeys[rid]["reason"]).startswith("stacked:") else 1, int(rid)))
        for rid in group:
            if rid not in storeys:
                storeys[rid] = {"storey": frame.z[rid], "reason": "group:%s" % holders[0], "origin": "bake rule", "was": frame.z[rid]}


def _cells(rect):
    x0 = math.floor(rect[0] + 0.5)
    x1 = math.floor(rect[0] + rect[2] - 1e-9 + 0.5)
    y0 = math.floor(rect[1] + 0.5)
    y1 = math.floor(rect[1] + rect[3] - 1e-9 + 0.5)
    return [(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)]


def _one_cell(rect):
    return (
        abs(rect[2] - 1.0) < 1e-9
        and abs(rect[3] - 1.0) < 1e-9
        and abs(rect[0] + 0.5 - gm.roundf(rect[0] + 0.5)) < 1e-9
        and abs(rect[1] + 0.5 - gm.roundf(rect[1] + 0.5)) < 1e-9
    )


def _rect_equal_approx(a, b):
    return all(gm.is_equal_approx32(x, y) for x, y in zip(a, b))


def _compass(frame, rid):
    found = {"north": 0, "east": 0, "south": 0, "west": 0}
    exits = frame.exits_of(rid)
    for direction in COMPASS:
        entry = exits.get(direction) or {}
        if exit_rule.is_exit(entry.get("flags", ())):
            found[direction] = len(frame.targets(rid, direction))
    return found


def _squeeze(frame, storeys, dropped, squeezed, occupied):
    going = {entry["room"] for entry in dropped}
    held = {}
    for rid in frame.world:
        if rid in going or frame.z[rid] != 0:
            continue
        for cell in _cells(frame.rect[rid]):
            held.setdefault(cell, []).append(rid)
    order = sorted(dropped, key=lambda entry: (len(entry["room"]), entry["room"]))
    for entry in order:
        rid = entry["room"]
        mine = frame.rect[rid]
        cells = _cells(mine)
        there = []
        for cell in cells:
            for other in held.get(cell, ()):
                if other not in there and frame.overlap(rid, other):
                    there.append(other)
        there = _sorted_ids(there)
        if not there:
            for cell in cells:
                held.setdefault(cell, []).append(rid)
            continue
        occupant = there[0]
        fit = ""
        if len(there) == 1 and _one_cell(mine) and _one_cell(frame.rect[occupant]) and _rect_equal_approx(mine, frame.rect[occupant]):
            wants = _compass(frame, rid)
            theirs = _compass(frame, occupant)
            sides = sorted(COMPASS, key=lambda side: (-wants[side], COMPASS.index(side)))
            for side in sides:
                if wants[OPPOSITE[side]] == 0 and theirs[side] == 0:
                    fit = side
                    break
        if not fit:
            storeys[rid] = {"storey": int(entry["was"]), "reason": "occupied:%s" % occupant, "origin": "bake rule", "was": int(entry["was"])}
            occupied.append({"room": rid, "storey": int(entry["was"]), "with": occupant, "name": frame.name_of(rid)})
            continue
        west, south = mine[0], mine[1]
        halves = {
            "north": ([west, gm.r(south + 0.5), 1.0, 0.5], [west, south, 1.0, 0.5]),
            "south": ([west, south, 1.0, 0.5], [west, gm.r(south + 0.5), 1.0, 0.5]),
            "east": ([gm.r(west + 0.5), south, 0.5, 1.0], [west, south, 0.5, 1.0]),
            "west": ([west, south, 0.5, 1.0], [gm.r(west + 0.5), south, 0.5, 1.0]),
        }
        frame.rect[rid] = halves[fit][0]
        frame.rect[occupant] = halves[fit][1]
        squeezed.append({"room": rid, "rect": list(halves[fit][0]), "with": occupant, "side": fit})
        squeezed.append({"room": occupant, "rect": list(halves[fit][1]), "with": rid, "side": OPPOSITE[fit]})


def decide(frame, from_given=None):
    source = from_given if from_given is not None else given()
    _build_links(frame)
    storeys = {}
    dropped = []
    statements = _valid(source.statements, frame)
    _reasons(frame, source, storeys, dropped)
    _hand(frame, statements, storeys, dropped)
    _groups(frame, source, statements, storeys)
    dropped = [entry for entry in dropped if entry["room"] not in storeys]
    squeezed = []
    occupied = []
    _squeeze(frame, storeys, dropped, squeezed, occupied)
    kept = {entry["room"] for entry in occupied}
    dropped = [entry for entry in dropped if entry["room"] not in kept]
    return {"storeys": storeys, "dropped": dropped, "squeezed": squeezed, "occupied": occupied}


def layout_frame(layout):
    from bake.layout_py import map_layout as ml
    from bake.layout_py import space_schema
    world, z, rect, cells = {}, {}, {}, {}
    for rid in layout.rooms:
        if ml.frame_of(layout, rid) == ml.WORLD and not ml.realised(layout, rid):
            world[rid] = True
            cells[rid] = ml.cell_of(layout, rid)
            z[rid] = cells[rid][2]
            rect[rid] = ml.rect_of(layout, rid)
    spaces = layout.frames.spaces
    space_front = {space: space_schema.front_room(record) for space, record in spaces.items()}
    return Frame(layout.rooms, world, z, rect, layout.frames.frame_of, space_front, cells)


def settle(layout, from_given=None):
    from bake.layout_py import layout_placement
    from bake.layout_py import layout_seat
    from bake.layout_py.map_layout import put
    decided = decide(layout_frame(layout), from_given)
    moved = apply(layout, decided)
    put(layout, "storey_rule", decided)
    if moved > 0:
        put(layout, "surface_version", layout.surface_version + 1)
        if layout.frames.spaces:
            layout_placement.stand_spaces(layout)
            layout_seat.realise(layout)
    return moved


def apply(layout, decided):
    moved = 0
    for entry in decided["dropped"]:
        moved += _stand(layout, str(entry["room"]), 0, "no reason for storey %d" % int(entry["was"]))
    for entry in decided["squeezed"]:
        moved += _halve(layout, str(entry["room"]), entry["rect"])
    storeys = decided["storeys"]
    for rid in storeys:
        moved += _stand(layout, rid, int(storeys[rid]["storey"]), str(storeys[rid]["reason"]))
    return moved


def _stand(layout, rid, storey, evidence):
    from bake.layout_py import map_layout as ml
    from bake.layout_py import room_positions
    from bake.layout_py.godot_values import Vector3i
    cell = ml.cell_of(layout, rid)
    if cell[2] == storey:
        return 0
    room_positions.move_world_room(layout, rid, Vector3i(cell[0], cell[1], storey),
                                   {"by": "rule", "rule": "storeys", "evidence": evidence, "from": cell, "anchor": ""},
                                   layout.rects.centres.get(rid, gm.INF2))
    return 1


def _halve(layout, rid, rect):
    from bake.layout_py import map_layout as ml
    from bake.layout_py import rect_index
    size = gm.v2(float(rect[2]), float(rect[3]))
    before = ml.cells_under(layout, rid)
    layout.rects.sizes[rid] = size
    layout.rects.centres[rid] = gm.v2(float(rect[0]) + size[0] * 0.5, float(rect[1]) + size[1] * 0.5)
    cells = ml.own_world_cells(layout)
    now = ml.cells_under(layout, rid)
    rect_index.leave(cells, rid, [cell for cell in before if cell not in now])
    rect_index.enter(cells, rid, now)
    return 1
