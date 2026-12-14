"""RoomPositions (tools/found_gd/layout/room_positions.gd): rooms placed by hand, by the found layer's stored moves or by the detached rule, and
their hand sizes."""
from __future__ import annotations

import hashlib
import math

from bake.layout_py import godot_math as gm
from bake.layout_py import map_layout as ml
from bake.layout_py import rect_index, rule_settings
from bake.layout_py import space_schema
from bake.layout_py.godot_values import Rect2, Vector2, Vector3i, stringify

BUILDING_TERRAIN = "INDOORS"
MEET_SIDES = (1, 2)
LINE_SEED = "pandora"
DETACHED_RULE = "L-4"
UNDER_RULE = "L-2b"
INPUT_FIELDS = ("position", "local", "size", "scale")


def inputs_fingerprint(data):
    """RoomPositions.inputs_fingerprint(): the hash of the hand positions, sizes and spaces of the merged layers `data` the layout's
    moves read; found.json's header `layers.layout_inputs` and its `bake` section's stamp."""
    lines = []
    rooms = data.get("rooms") or {}
    for id, room in rooms.items():
        if not isinstance(room, dict):
            continue
        for field in INPUT_FIELDS:
            if field in room:
                lines.append("r|%s|%s=%s" % (id, field, stringify(room[field], numbers_as_float=True)))
    for id, space in (data.get("spaces") or {}).items():
        lines.append("s|%s=%s" % (id, stringify(space, numbers_as_float=True)))
    lines.sort()
    return hashlib.md5("|".join(lines).encode("utf-8")).hexdigest()[:12]


def hand_size_line(layout, id, frame):
    entry = layout.places.hand.get(id)
    size = entry.get("size") if isinstance(entry, dict) else None
    if not isinstance(size, dict) or not isinstance(size.get("cells"), list) or len(size["cells"]) != 2:
        return {}
    if space_schema.size_frame(entry) != ("" if frame == ml.WORLD else str(frame)):
        return {}
    return size


def hand_size(layout, id, frame):
    size = hand_size_line(layout, id, frame)
    if not size:
        return gm.ONE2
    cells = size["cells"]
    return gm.v2(gm.clampf(float(cells[0]), ml.ROOM_SIZE_MIN, ml.ROOM_SIZE_MAX), gm.clampf(float(cells[1]), ml.ROOM_SIZE_MIN, ml.ROOM_SIZE_MAX))


def hand_exit_at(layout, id, direction):
    entry = layout.places.hand.get(id)
    exits = entry.get("exits_at") if isinstance(entry, dict) else None
    return exits.get(direction) if isinstance(exits, dict) else None


def hand_shift(layout, id, frame):
    size = hand_size_line(layout, id, frame)
    if not size or str(size.get("grow", "")) != "ne":
        return gm.ZERO2
    return gm.mul2(gm.sub2(hand_size(layout, id, frame), gm.ONE2), 0.5)


def hand_scale(layout, id):
    entry = layout.places.hand.get(id)
    scale = entry.get("scale") if isinstance(entry, dict) else None
    if isinstance(scale, (int, float)) and not isinstance(scale, bool) and 0.0 < float(scale) <= 1.0:
        return float(scale)
    return math.nan


def covered_cells(layout, id):
    return ml.cells_under(layout, id)


def meet_neighbours(layout, members, held):
    by_cell = {}
    built = []
    placed = []
    for room in members:
        id = str(room)
        if id not in layout.rooms or id in layout.rects.realised:
            continue
        placed.append(id)
        if ml.terrain_of(layout, id) != BUILDING_TERRAIN:
            continue
        built.append(id)
        by_cell.setdefault(ml.cell_of(layout, id), []).append(id)
    for id in built:
        for side in MEET_SIDES:
            for other in list(by_cell.get(gm.add3i(ml.cell_of(layout, id), ml.OFFSETS[side]), ())):
                meet(layout, id, str(other), side, placed, held)


def _axis(vector, axis):
    return vector[axis]


def meet(layout, low, high, side, placed, held):
    if low in held and high in held:
        return
    axis = 0 if side == 2 else 1
    across = 1 - axis
    low_rect = ml.rect_of(layout, low)
    high_rect = ml.rect_of(layout, high)
    low_end, high_end = gm.rect_end(low_rect), gm.rect_end(high_rect)
    low_pos, high_pos = gm.rect_position(low_rect), gm.rect_position(high_rect)
    if min(low_end[across], high_end[across]) - max(low_pos[across], high_pos[across]) <= ml.RECT_EPSILON:
        return
    near = low_end[axis]
    far = high_pos[axis]
    if far - near <= ml.RECT_EPSILON:
        return
    line = float(ml.cell_of(layout, low)[axis]) + 0.5
    low_to = near
    high_from = far
    if low in held:
        high_from = near
    elif high in held:
        low_to = far
    elif near >= line - ml.RECT_EPSILON:
        low_to = far
    elif far <= line + ml.RECT_EPSILON:
        high_from = near
    else:
        low_to = line
        high_from = line
    grown_low = stretched(low_rect, axis, low_pos[axis], low_to)
    grown_high = stretched(high_rect, axis, high_from, high_end[axis])
    if not keeps_cell(layout, low, grown_low) or not keeps_cell(layout, high, grown_high):
        return
    storey = ml.storey_of(layout, low)
    for other in placed:
        if other == low or other == high or ml.storey_of(layout, other) != storey:
            continue
        there = ml.rect_of(layout, other)
        if rect_index.rects_overlap(grown_low, there) or rect_index.rects_overlap(grown_high, there):
            return
    take_rect(layout, low, grown_low)
    take_rect(layout, high, grown_high)


def stretched(rect, axis, start, to):
    begin = list(gm.rect_position(rect))
    end = list(gm.rect_end(rect))
    begin[axis] = gm.r(start)
    end[axis] = gm.r(to)
    begin = Vector2(*begin)
    end = Vector2(*end)
    return gm.rect2(begin, gm.sub2(end, begin))


def keeps_cell(layout, id, rect):
    cell = ml.cell_of(layout, id)
    return rect_index.centre_cell(gm.rect_center(rect), cell[2]) == cell


def take_rect(layout, id, rect):
    cell = ml.cell_of(layout, id)
    centre = gm.rect_center(rect)
    size = gm.rect_size(rect)
    if gm.equal_approx2(size, gm.ONE2):
        layout.rects.sizes.pop(id, None)
    else:
        layout.rects.sizes[id] = size
    if gm.equal_approx2(centre, gm.v2_of(cell)):
        layout.rects.centres.pop(id, None)
    else:
        layout.rects.centres[id] = centre


def take_hand_rect(layout, id, frame, cell, exact):
    size = hand_size(layout, id, frame)
    if size != gm.ONE2:
        layout.rects.sizes[id] = size
    scale = hand_scale(layout, id)
    if not math.isnan(scale):
        layout.rects.scales[id] = scale
    base = Vector2(exact[0], exact[1]) if exact is not None else gm.v2_of(cell)
    centre = gm.add2(base, hand_shift(layout, id, frame))
    at = rect_index.centre_cell(centre, cell[2])
    if gm.equal_approx2(centre, gm.v2_of(at)):
        layout.rects.centres.pop(id, None)
    else:
        layout.rects.centres[id] = centre
    return at


def apply_world_sizes(layout):
    for key in list(layout.places.hand):
        id = str(key)
        if id not in layout.rooms or ml.frame_of(layout, id) != ml.WORLD:
            continue
        size = hand_size(layout, id, ml.WORLD)
        scale = hand_scale(layout, id)
        if not math.isnan(scale):
            layout.rects.scales[id] = scale
        shift = hand_shift(layout, id, ml.WORLD)
        if size == gm.ONE2 and shift == gm.ZERO2:
            continue
        before = ml.cells_under(layout, id)
        layout.rects.sizes[id] = size
        if shift != gm.ZERO2:
            centre = gm.add2(ml.centre_of(layout, id), shift)
            at = rect_index.centre_cell(centre, ml.storey_of(layout, id))
            if at != ml.cell_of(layout, id):
                layout.places.local[id] = at
            layout.rects.centres[id] = centre
        cells = ml.own_world_cells(layout)
        now = ml.cells_under(layout, id)
        rect_index.leave(cells, id, [cell for cell in before if cell not in now])
        rect_index.enter(cells, id, now)


def stale_text(entry):
    frame = str(entry.get("frame", ""))
    named = "the world" if frame == "" else frame
    now_in = "the world" if str(entry.get("in", "")) == "" else str(entry.get("in", ""))
    line = {"size": "size", "local": "place in its space"}.get(str(entry.get("field", "position")), "position")
    reason = str(entry.get("reason", ""))
    if reason == "frame_rejected":
        return "its %s was made in %s, which is turned down; it is in %s now" % (line, named, now_in)
    if reason == "frame_undefined":
        return "its %s was made in %s, which no layer or rule makes now; it is in %s now" % (line, named, now_in)
    if reason == "room_not_in_frame":
        return "its %s was made in %s; it is in %s now" % (line, named, now_in)
    if reason == "moved_by_map":
        return "the base of the room moved from %s to %s in %s; the hand's position still applies" % (
            gm.text(entry.get("was")), gm.text(entry.get("now")), now_in)
    return "its %s no longer matches" % line


def stale_entry(layout, id, hand, reason, now, now_in):
    entry = {"room": id, "frame": str(hand["frame"]), "reason": reason, "was": hand["was"], "now": now, "in": str(now_in),
             "entry": layout.places.hand[id]}
    if str(hand.get("field", "")) == "local":
        entry["field"] = "local"
    entry["text"] = stale_text(entry)
    return entry


def seed_answered(entry, field, reason):
    if reason != "frame_rejected" or not isinstance(entry, dict):
        return False
    line = entry.get(field)
    return isinstance(line, dict) and str(line.get("origin", "")) == LINE_SEED


def note_stale(layout, id, hand, reason, now, now_in):
    if not seed_answered(layout.places.hand.get(id), str(hand.get("field", "position")), reason):
        layout.places.stale.append(stale_entry(layout, id, hand, reason, now, now_in))


def frame_reason(layout, frame):
    if frame == "":
        return "room_not_in_frame"
    if frame in layout.rejected:
        return "frame_rejected"
    if not ml.space(layout, frame):
        return "frame_undefined"
    return "room_not_in_frame"


def place_by_hand(layout):
    for key in sorted(layout.places.hand.keys()):
        id = str(key)
        if id not in layout.rooms or ml.frame_of(layout, id) != ml.WORLD:
            continue
        local = ml.hand_local(layout, id)
        if local:
            note_stale(layout, id, local, frame_reason(layout, str(local["frame"])), ml.mmapper_cell(layout, id), ml.WORLD)
        hand = ml.hand_position(layout, id)
        if not hand or bool(hand["keep"]):
            continue
        base = ml.mmapper_cell(layout, id)
        if hand["was"] is not None and hand["was"] != base:
            layout.places.base_moved.append(stale_entry(layout, id, hand, "moved_by_map", base, ml.WORLD))
        if gm.equal_approx3(hand["exact"], gm.v3_of(base)):
            continue
        move_world_room(layout, id, hand["at"], {"by": "hand", "rule": "", "evidence": "put here by hand", "from": base, "anchor": ""},
                        Vector2(hand["exact"][0], hand["exact"][1]))


def move_world_room(layout, id, to, why, centre=gm.INF2):
    cells = ml.own_world_cells(layout)
    rect_index.leave(cells, id, ml.cells_under(layout, id))
    layout.places.local[id] = to
    if centre == gm.INF2 or gm.equal_approx2(centre, gm.v2_of(to)):
        layout.rects.centres.pop(id, None)
    else:
        layout.rects.centres[id] = centre
    rect_index.enter(cells, id, ml.cells_under(layout, id))
    layout.places.moved[id] = why


def stored_detached_holds(layout, stored):
    seen = {}
    cells = {}
    for move in stored:
        if not isinstance(move, list) or len(move) != 3:
            return False
        room = str(move[0])
        why = move[2]
        anchor = str(why.get("anchor", ""))
        if room in seen or move[1] in cells or room not in layout.rooms or anchor not in layout.rooms:
            return False
        seen[room] = True
        cells[move[1]] = True
        if ml.frame_of(layout, room) != ml.WORLD or ml.frame_of(layout, anchor) != ml.WORLD or room in layout.places.moved \
                or ml.kept(layout, room) or ml.deathtrap(layout, room) or ml.cell_of(layout, room) != why["from"]:
            return False
    return True


def place_detached(layout):
    stored = layout.found_moves.get("detached")
    if isinstance(stored, list):
        if stored_detached_holds(layout, stored):
            for move in stored:
                move_world_room(layout, move[0], move[1], dict(move[2]))
            place_cellars(layout)
            place_treetops(layout)
            return
        layout.found_moves["refused"] = "detached"
    reserved = {}
    incoming_ready = False
    settings = rule_settings.of(layout)
    for exit in misplaced_exits(layout):
        anchor, direction, target = exit[0], exit[1], exit[2]
        side = ml.HORIZONTAL.index(direction) if direction in ml.HORIZONTAL else -1
        vertical = side < 0
        if ml.frame_of(layout, anchor) != ml.WORLD or ml.frame_of(layout, target) != ml.WORLD:
            continue
        step = gm.sub3i(ml.cell_of(layout, target), ml.cell_of(layout, anchor))
        if vertical:
            rise = 1 if direction == "up" else -1
            if step == Vector3i(0, 0, rise):
                continue
            if step[2] == 0 and max(abs(step[0]), abs(step[1])) <= settings.raised_reach:
                continue
        elif step == ml.OFFSETS[side]:
            continue
        if target in layout.places.moved or ml.kept(layout, target) or ml.deathtrap(layout, target) or ml.deathtrap(layout, anchor):
            continue
        wanted = belongs_at(layout, anchor, direction, target)
        if not wanted:
            continue
        if not incoming_ready:
            ml.build_incoming(layout)
            incoming_ready = True
        group = detached_group(layout, target, anchor)
        if not group:
            continue
        if detached_group(layout, anchor, target, len(group)):
            continue
        own = {room: True for room in group}
        for cell in wanted:
            offset = gm.sub3i(cell, ml.cell_of(layout, target))
            if not group_fits(layout, group, own, offset, reserved):
                continue
            stacked = cell[2] != ml.cell_of(layout, anchor)[2]
            rule = "across the side it opens onto"
            if vertical:
                rule = ("over its way up" if direction == "up" else "under its way down") if stacked \
                    else ("beside its way up, raised" if direction == "up" else "beside its way down, sunk")
            distance = abs(offset[0]) + abs(offset[1]) + abs(offset[2])
            evidence = "%s (%s) leads %s to %s, which MMapper drew %d cell%s from there" % (
                str(layout.rooms[anchor].get("name", "")), anchor, direction, "it" if len(group) == 1 else "this group of %d" % len(group),
                distance, "" if distance == 1 else "s")
            starts = {room: ml.cell_of(layout, room) for room in group}
            for room in group:
                move_world_room(layout, room, gm.add3i(starts[room], offset), {"by": "rule", "rule": rule, "evidence": evidence,
                                                                               "from": starts[room], "anchor": anchor})
                reserved[gm.add3i(starts[room], offset)] = True
            break
    place_cellars(layout)
    place_treetops(layout)


def place_cellars(layout):
    for key in sorted(layout.rooms.keys()):
        room = str(key)
        anchor = cellar_anchor(layout, room)
        if anchor == "":
            continue
        exits = layout.rooms[room]["exits"]
        rise = -1 if "up" in exits else 1
        to = gm.add3i(ml.cell_of(layout, anchor), Vector3i(0, 0, rise))
        start = ml.cell_of(layout, room)
        if to == start:
            continue
        if any(str(other) != room for other in ml.rooms_at(layout, ml.WORLD, to)):
            continue
        move_world_room(layout, room, to, {"by": "rule", "rule": "under its way up" if rise < 0 else "over its way down",
                                           "evidence": "%s (%s) is INDOORS and leads only %s, to %s (%s): a cellar or a hollow %s it" % (
                                               str(layout.rooms[room].get("name", "")), room, "up" if rise < 0 else "down",
                                               str(layout.rooms[anchor].get("name", "")), anchor, "under" if rise < 0 else "over"),
                                           "from": start, "anchor": anchor})


def cellar_anchor(layout, room):
    if ml.terrain_of(layout, room) != "INDOORS":
        return ""
    return only_way_anchor(layout, room)


def place_treetops(layout):
    from bake.room_rules.room_facts import words
    pattern = words.rx("room_positions.TREETOP_WORDS")
    for key in sorted(layout.rooms.keys()):
        room = str(key)
        exits = layout.rooms[room]["exits"]
        if "down" not in exits or not treetop_words(layout, room, pattern):
            continue
        anchor = only_way_anchor(layout, room)
        if anchor == "":
            continue
        to = gm.add3i(ml.cell_of(layout, anchor), Vector3i(0, 0, 1))
        start = ml.cell_of(layout, room)
        if to == start:
            continue
        if any(str(other) != room for other in ml.rooms_at(layout, ml.WORLD, to)):
            continue
        move_world_room(layout, room, to, {"by": "rule", "rule": "over its way down, up its tree",
                                           "evidence": "%s (%s) leads only down, to %s (%s), and its words put it up a tree: the tree's crown over its foot" % (
                                               str(layout.rooms[room].get("name", "")), room, str(layout.rooms[anchor].get("name", "")), anchor),
                                           "from": start, "anchor": anchor})


def treetop_words(layout, room, pattern):
    text = str(layout.rooms[room].get("name", ""))
    fields = layout.rooms[room].get("fields", {})
    if "description" in fields and fields["description"]:
        text += " " + str(fields["description"][0])
    return pattern.search(text) is not None


def only_way_anchor(layout, room):
    if ml.frame_of(layout, room) != ml.WORLD or room in layout.places.moved or ml.kept(layout, room) or ml.deathtrap(layout, room):
        return ""
    exits = layout.rooms[room]["exits"]
    anchor = ""
    ways = 0
    for direction, entry in exits.items():
        if "EXIT" not in entry["flags"]:
            continue
        if direction not in ml.VERTICAL:
            return ""
        ways += 1
        for target in entry["outgoing"]:
            if target == room or target not in layout.rooms:
                continue
            if anchor != "" and anchor != target:
                return ""
            anchor = target
    if anchor == "" or ways != 1 or ml.frame_of(layout, anchor) != ml.WORLD or ml.deathtrap(layout, anchor):
        return ""
    ml.build_incoming(layout)
    for other in layout.frames.incoming.get(room, ()):
        if str(other) != anchor and str(other) != room:
            return ""
    return anchor


def misplaced_exits(layout):
    places = layout.places
    if places.misplaced_rooms == len(layout.rooms):
        return places.misplaced
    misplaced = []
    places.props["misplaced"] = misplaced
    places.props["misplaced_rooms"] = len(layout.rooms)
    for key in sorted(layout.rooms.keys()):
        anchor = str(key)
        room = layout.rooms[anchor]
        here = room["map_position_enu"]
        for direction, entry in room["exits"].items():
            side = ml.HORIZONTAL.index(direction) if direction in ml.HORIZONTAL else -1
            if side < 0 and direction != "up" and direction != "down":
                continue
            if "EXIT" not in entry["flags"]:
                continue
            offset = ml.OFFSETS[side] if side >= 0 else Vector3i(0, 0, 1 if direction == "up" else -1)
            for target in entry["outgoing"]:
                if target == anchor or target not in layout.rooms:
                    continue
                there = layout.rooms[target]["map_position_enu"]
                if int(there[0]) - int(here[0]) != offset[0] or int(there[1]) - int(here[1]) != offset[1] or int(there[2]) - int(here[2]) != offset[2]:
                    misplaced.append([anchor, direction, target])
    return misplaced


def group_fits(layout, group, own, offset, reserved):
    for room in group:
        to = gm.add3i(ml.cell_of(layout, room), offset)
        if to in reserved:
            return False
        for other in ml.rooms_at(layout, ml.WORLD, to):
            if str(other) not in own:
                return False
    return True


def stacks(layout, target):
    from bake.room_rules.room_facts import words
    from bake.shared import vocab
    if ml.terrain_of(layout, target) in ("CITY", "INDOORS", "TUNNEL", "CAVERN", "UNDERWATER") \
            or ml.terrain_of(layout, target) in vocab.terrain("water_and_under"):
        return True
    return words.compiled(rule_settings.of(layout).stacked_words).search(str(layout.rooms[target].get("name", "")).lower()) is not None


OPPOSITE = {"west": "east", "east": "west", "north": "south", "south": "north", "up": "down", "down": "up"}


def belongs_at(layout, anchor, direction, target):
    found = []
    start = ml.cell_of(layout, anchor)
    there = ml.cell_of(layout, target)
    if direction in ml.VERTICAL:
        if stacks(layout, target):
            found.append(gm.add3i(start, Vector3i(0, 0, 1 if direction == "up" else -1)))
            return found
        toward = gm.v2(there[0] - start[0], there[1] - start[1])

        def score(side):
            return gm.r(gm.r(ml.OFFSETS[side][0] * toward[0]) + gm.r(ml.OFFSETS[side][1] * toward[1]))

        sides = gm.sorted_by([0, 1, 2, 3], lambda a, b: score(a) > score(b) or (gm.is_equal_approx(score(a), score(b)) and a < b))
        for side in sides:
            beside_cell = gm.add3i(start, ml.OFFSETS[side])
            through = any(other != target for other in ml.of_room(layout, anchor, ml.HORIZONTAL[side]))
            if not through:
                found.append(beside_cell)
        return found
    side = ml.HORIZONTAL.index(direction)
    for back in ml.HORIZONTAL + ml.VERTICAL:
        if anchor in ml.of_room(layout, target, back) and back != OPPOSITE.get(direction, ""):
            return found
    found.append(gm.add3i(start, ml.OFFSETS[side]))
    return found


def detached_group(layout, start, anchor, most=-1):
    if most < 0:
        most = rule_settings.of(layout).detached_rooms
    group = [start]
    seen = {start: True, anchor: True}
    head = 0
    while head < len(group):
        room = group[head]
        head += 1
        if ml.water(layout, room) or room in layout.places.moved or ml.kept(layout, room):
            return []
        near_rooms = []
        for direction in layout.rooms[room]["exits"]:
            near_rooms.extend(ml.of_room(layout, room, direction))
        near_rooms.extend(str(other) for other in layout.frames.incoming.get(room, ()))
        for other in near_rooms:
            if other in seen or ml.frame_of(layout, other) != ml.WORLD:
                continue
            seen[other] = True
            if ml.deathtrap(layout, other):
                continue
            group.append(other)
            if len(group) > most:
                return []
    return group
