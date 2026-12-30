"""The ways into the spaces (SpaceDoors, src/shared/map/space_doors.gd), as SpaceEntries.place_side_doors() and list_portals()
(tools/found_gd/layout/space_entries.gd) write them: the models at a portal's other ways in, the ways up and down into a place, the legend
homes' doors and every space's Portals; with the crossings of a space (SpaceRead.crossings_of())."""
from __future__ import annotations

import re

import math

from bake.layout_py import godot_math as gm
from bake.layout_py import map_layout as ml
from bake.layout_py import overlay_schema
from bake.layout_py import rect_index
from bake.layout_py import space_schema
from bake.layout_py.godot_values import Vector2
from bake.shared import exit_rule, grid, vocab

SIDE_DOOR_TERRAINS = vocab.terrain("indoor")
SIDE_DOOR_GROUNDS = ("FIELD", "FOREST", "HILLS", "MOUNTAINS", "BRUSH", "ROAD", "SHALLOW", "CITY", "WATER", "RAPIDS")
OPPOSITE = {"north": "south", "south": "north", "east": "west", "west": "east"}
MARKER = "waymark"
WALKED = "path"
WALKED_INTO = ("village",)
WALKED_GROUNDS = ("FIELD", "FOREST", "HILLS", "MOUNTAINS", "BRUSH", "ROAD")
WALL_WORDS = re.compile(r"\b(?:breach(?:es|ed)?|walls?)\b", re.IGNORECASE)
ONE_BUILDING = 2
HALF_CELL = 0.5
EDGE = 1e-4


def mark_of(icon, ground, doored, words):
    walled = WALL_WORDS.search(words) is not None
    return WALKED if icon in WALKED_INTO and ground in WALKED_GROUNDS and not doored and not walled else MARKER


def _doored(layout, ends):
    return any("DOOR" in layout.rooms.get(room, {}).get("exits", {}).get(direction, {}).get("flags", ()) for room, direction in ends)


def _words(layout, room):
    said = layout.rooms.get(room, {})
    return " ".join([str(said.get("name", ""))] + [str(line) for line in said.get("fields", {}).get("description", ())])


def _find(values, value):
    return values.index(value) if value in values else -1


def crossings_of(layout, frame):
    found = []
    record = layout.frames.spaces.get(frame, {})
    if not record:
        return found
    ml.build_incoming(layout)
    rooms = layout.rooms
    own = {room: True for room in record["claimed"]}
    for room in record["members"]:
        for direction in rooms[room]["exits"]:
            for target in ml.of_room(layout, room, direction):
                if target not in own:
                    found.append([room, direction, target])
        for source in layout.frames.incoming.get(room, ()):
            if source in own:
                continue
            for direction in rooms[source]["exits"]:
                if room in ml.of_room(layout, source, direction):
                    found.append([source, direction, room])
    main_room = space_schema.front_room(record)
    main_into = space_schema.front_into(record)

    def before(a, b):
        main_a = a[0] == main_room and a[2] == main_into
        main_b = b[0] == main_room and b[2] == main_into
        if main_a != main_b:
            return main_a
        return gm.text(a) < gm.text(b)

    return gm.sorted_by(found, before)


def stated_ways(layout, record):
    return {"%s|%s" % (ml.resolve_key(layout, str(hand.get("room", ""))), gm.text(hand.get("side", ""))): hand
            for hand in record.get("hand_ways", []) if isinstance(hand, dict)}


def unmapped_ways(layout, record):
    said = [key.rsplit("|", 1) for key, hand in stated_ways(layout, record).items() if overlay_schema.entrance_display(hand) == "portal"]
    return [[room, direction, ""] for room, direction in said
            if room in layout.rooms and exit_rule.exit_of(layout.rooms[room]["exits"].get(direction)) and not ml.of_room(layout, room, direction)]


def fronts_from(layout, id):
    return list(layout.frames.fronts_from.get(id, ()))


def inner_footprint(layout, id, side):
    if id not in layout.frames.fronts_from:
        return {}
    for space in fronts_from(layout, id):
        record = layout.frames.spaces[space]
        if space_schema.front_side(record) == side and bool(record.get("inside", False)) and record["display"] != "hidden" \
                and not space_schema.door_only(record):
            return {"space": space}
    return {}


def in_room_units(into, centre, own, at, size):
    placed = gm.transform_xform(into, gm.v3(at[0] * grid.CELL_UNITS, 0.0, -at[1] * grid.CELL_UNITS))
    basis = gm.transform_basis(into)
    east = gm.basis_xform(basis, gm.v3(size[0], 0.0, 0.0))
    north = gm.basis_xform(basis, gm.v3(0.0, 0.0, -size[1]))
    return {"at": gm.v2((placed[0] - centre[0] * grid.CELL_UNITS) / own[0], (-placed[2] - centre[1] * grid.CELL_UNITS) / own[1]),
            "size": gm.v2((abs(east[0]) + abs(north[0])) * grid.CELL_UNITS / own[0], (abs(east[2]) + abs(north[2])) * grid.CELL_UNITS / own[1])}


def drawn_fit(layout, record):
    fit = record["front_fit"]
    frame = ml.drawn_frame(layout, record["parent"])
    into = rect_index.frame_in(layout, record["parent"], frame)
    at = gm.transform_xform(into, gm.v3(fit["at"].x * grid.CELL_UNITS, 0.0, -fit["at"].y * grid.CELL_UNITS))
    basis = gm.transform_basis(into)
    east = gm.basis_xform(basis, gm.v3(fit["size"].x, 0.0, 0.0))
    north = gm.basis_xform(basis, gm.v3(0.0, 0.0, -fit["size"].y))
    return frame, {"at": gm.v2(at[0] / grid.CELL_UNITS, -at[2] / grid.CELL_UNITS),
                   "size": gm.v2(abs(east[0]) + abs(north[0]), abs(east[2]) + abs(north[2]))}


def stands_before(layout, outside, side, fit):
    towards = ml.OFFSETS[side]
    rel = gm.sub2(fit["at"], ml.centre_of(layout, outside))
    size, room = fit["size"], ml.dims_of(layout, outside)
    out = rel.x * towards.x + rel.y * towards.y
    along, depth, width, own = (rel.y, size.x, size.y, room.x) if towards.x else (rel.x, size.y, size.x, room.y)
    near = out - depth * 0.5
    return out > EDGE and -own * 0.5 - EDGE < near < HALF_CELL - EDGE and abs(along) < width * 0.5 - EDGE


def ways_in(layout, space, record):
    front = ml.front_way(layout, space)
    yield str(front.get("room", "")), str(front.get("dir", ""))
    own = set(record["claimed"])
    for outside, direction, member in crossings_of(layout, space) + unmapped_ways(layout, record):
        if outside not in own and (not member or member in own):
            yield outside, str(direction)


def write_way_fronts(layout):
    spaces = layout.frames.spaces
    for space in layout.frames.order:
        record = spaces.get(space, {})
        fit = record.get("front_fit", {})
        if not record or record["display"] == "hidden" or space_schema.door_only(record) or record.get("footprint_by") == "own cells" \
                or "at" not in fit or "size" not in fit:
            continue
        frame, shown = drawn_fit(layout, record)
        for outside, direction in ways_in(layout, space, record):
            side = _find(ml.HORIZONTAL, direction)
            if side < 0 or outside not in layout.rooms or ml.frame_of(layout, outside) != frame \
                    or not stands_before(layout, outside, side, shown):
                continue
            own = gm.mul2(ml.dims_of(layout, outside), rect_index.relief_scale(layout, outside))
            entry = {"space": space, **in_room_units(gm.IDENTITY, ml.centre_of(layout, outside), own, shown["at"], shown["size"])}
            layout.doors.way_fronts.setdefault(outside, {}).setdefault(side, entry)


def outer_portal(layout, id, side):
    for space in fronts_from(layout, id):
        record = layout.frames.spaces[space]
        if space_schema.front_side(record) == side and not bool(record.get("inside", False)) and record["display"] == "portal" \
                and space_schema.front_stair(record) == "" and not space_schema.door_only(record) \
                and str(record.get("outside", "")) != "none":
            return space
    return ""


def front_look(record):
    display = str(record.get("display", ""))
    if display == "miniature":
        return "window"
    if display == space_schema.LEGEND_HOME:
        return space_schema.LOOK_UNSEEN if space_schema.said_unseen(record.get("entry", {})) else "door"
    if display == "hidden" or str(record.get("outside", "")) == "none":
        return "none"
    return "stairwell" if space_schema.front_stair(record) != "" else "model"


def drawn_look(layout, record, portal, hand):
    from_water = ml.terrain_of(layout, str(portal["room"])) in space_schema.WATER_GROUNDS
    if str(record.get("display", "")) == "hidden" or (hand and overlay_schema.entrance_display(hand) == "plain" and not from_water):
        return "none"
    if str(portal["dir"]) in ml.VERTICAL:
        return "stairwell"
    if str(record.get("display", "")) == "miniature" or ml.terrain_of(layout, str(portal["room"])) not in SIDE_DOOR_GROUNDS:
        return "door"
    return "none"


def hand_front(direction, at, size, over_line=None):
    side = _find(ml.HORIZONTAL, direction)
    out = {}
    if side < 0:
        return out
    normal = Vector2(float(ml.OFFSETS[side][0]), float(ml.OFFSETS[side][1]))
    across_x = gm.is_zero_approx32(normal[0])
    if isinstance(at, Vector2):
        out["along"] = gm.snappedf(at[0] if across_x else at[1], 0.01)
    if isinstance(size, Vector2):
        width = size[0] if across_x else size[1]
        depth = size[1] if across_x else size[0]
        if width > 0.0 and depth > 0.0:
            out["width"] = gm.snappedf(width, 0.01)
            out["depth"] = gm.snappedf(depth, 0.01)
    if over_line is not None:
        out["over_line"] = float(over_line)
    return out


def clear_doors(layout):
    doors = layout.doors
    doors.side_doors.clear()
    doors.side_cells.clear()
    doors.way_doors.clear()
    doors.door_only.clear()
    doors.way_fronts.clear()


def place_side_doors(layout):
    doors = layout.doors
    clear_doors(layout)
    spaces = layout.frames.spaces
    for space, entered in spaces.items():
        if str(entered["display"]) not in ("portal", space_schema.LEGEND_HOME):
            continue
        for crossing in crossings_of(layout, space):
            from_room = crossing[0]
            into = crossing[2]
            if str(crossing[1]) not in ("up", "down") or ml.frame_of(layout, into) != space or ml.frame_of(layout, from_room) == space:
                continue
            if from_room == space_schema.front_room(entered) and into == space_schema.front_into(entered):
                continue
            doors.way_doors.setdefault(from_room, {})[str(crossing[1])] = {"space": space, "member": into}
    for space, record in spaces.items():
        if str(record["display"]) not in ("portal", space_schema.LEGEND_HOME) or space_schema.front_room(record) == "":
            continue
        parent = record["parent"]
        if space_schema.door_only(record):
            for crossing in crossings_of(layout, space):
                side_of = _find(ml.HORIZONTAL, str(crossing[1]))
                if side_of < 0 or ml.frame_of(layout, str(crossing[0])) == space or ml.frame_of(layout, str(crossing[2])) != space:
                    continue
                doors.door_only.setdefault(str(crossing[0]), {})[side_of] = space
            continue
        said = {}
        plain = {}
        placed = {}
        for hand_outside in record.get("hand_ways", []):
            if isinstance(hand_outside, dict):
                said_key = "%s|%s" % (ml.resolve_key(layout, str(hand_outside.get("room", ""))), gm.text(hand_outside.get("side", "")))
                if "at" in hand_outside or "facing" in hand_outside:
                    placed[said_key] = hand_outside
                shown = overlay_schema.entrance_display(hand_outside)
                if shown == "plain":
                    plain[said_key] = True
                elif shown != "rule":
                    said[said_key] = hand_outside
        for crossing in crossings_of(layout, space) + unmapped_ways(layout, record):
            outside = crossing[0]
            member = crossing[2]
            key = "%s|%s" % (outside, crossing[1])
            side = _find(ml.HORIZONTAL, str(crossing[1]))
            hand = said.get(key, {})
            if not member and (not hand or ml.frame_of(layout, outside) == space):
                continue
            from_water = ml.terrain_of(layout, outside) in space_schema.WATER_GROUNDS
            if key in plain and not from_water:
                continue
            start = ml.frame_of(layout, outside)
            drawn_beside = bool(hand) and start != ml.WORLD and ml.miniature_space(layout, start) \
                and ml.space(layout, start).get("parent", "") == parent
            stands_in = parent if start == parent or start == ml.WORLD or drawn_beside else start
            if side < 0 or (member and ml.frame_of(layout, member) != space):
                continue
            if start != parent and start != ml.WORLD and space_schema.front_room(ml.space(layout, start)) == member \
                    and space_schema.front_into(ml.space(layout, start)) == outside:
                continue
            if not hand and ml.terrain_of(layout, outside) not in SIDE_DOOR_GROUNDS:
                continue
            if outside == space_schema.front_room(record) and side == space_schema.front_side(record):
                continue
            if side in ml.side_models_of(layout, outside) or outer_portal(layout, outside, side) != "" \
                    or inner_footprint(layout, outside, side):
                continue
            cell = gm.add3i(ml.cell_of(layout, outside), ml.OFFSETS[side])
            one_building = len(record.get("members", [])) <= ONE_BUILDING and str(record.get("icon", "")) in space_schema.HOUSE_ICONS
            marker = not hand and (from_water or ml.terrain_of(layout, member) not in SIDE_DOOR_TERRAINS or one_building)
            inside = marker or not (ml.cell_free(layout, stands_in, cell) and ml.in_miniature(layout, stands_in, cell))
            if not inside:
                doors.side_cells.setdefault(stands_in, {})[cell] = space
            door = {"space": space, "member": member, "inside": inside, "cell": cell}
            if marker:
                ends = ((outside, str(crossing[1])), (member, OPPOSITE.get(str(crossing[1]), "")))
                door["icon"] = mark_of(str(record.get("icon", "")), ml.terrain_of(layout, outside), _doored(layout, ends), _words(layout, member))
                door["marker"] = True
            if hand:
                door["icon"] = str(hand.get("icon", record.get("icon", "town")))
                door["model"] = str(hand.get("model", ""))
                door["by"] = "hand"
                if "size" in hand:
                    door["size"] = float(hand["size"])
                if "front" in hand:
                    door["front"] = float(hand["front"])
                if "sink" in hand:
                    door["sink"] = float(hand["sink"])
            stood = placed.get(key, {})
            if isinstance(stood.get("at"), list):
                door["hand_at"] = gm.v2(float(stood["at"][0]), float(stood["at"][1]))
            if "facing" in stood:
                door["hand_facing"] = float(stood["facing"])
            doors.side_doors.setdefault(outside, {})[side] = door
    list_portals(layout)


def list_portals(layout, only=()):
    from bake.layout_py import layout_placement as placement
    from bake.layout_py import room_positions
    doors = layout.doors
    if not only:
        doors.portals.clear()
    for space, record in layout.frames.spaces.items():
        if only and space not in only:
            continue
        own = {room: True for room in record["claimed"]}
        hand_of = stated_ways(layout, record)
        found = []
        seen = {}
        front_way = ml.front_way(layout, space)
        main_room = str(front_way.get("room", ""))
        front_dir = str(front_way.get("dir", ""))
        for crossing in crossings_of(layout, space) + unmapped_ways(layout, record):
            outside, direction, member = crossing[0], crossing[1], crossing[2]
            if outside in own or (member and member not in own):
                continue
            key = "%s|%s" % (outside, direction)
            if key in seen:
                continue
            seen[key] = True
            side = _find(ml.HORIZONTAL, direction)
            middle = ml.centre_of(layout, outside)
            if side >= 0:
                middle = gm.add2(middle, gm.mul2(gm.mulv2(Vector2(float(ml.OFFSETS[side][0]), float(ml.OFFSETS[side][1])),
                                                          ml.dims_of(layout, outside)), 0.5))
            portal = {"key": "%s %s" % (outside, direction), "space": space, "room": outside, "dir": direction, "to": member, "front": False,
                      "look": "none", "at": middle, "size": gm.ZERO2, "storey": ml.storey_of(layout, outside),
                      "facing": ml.BEARINGS[(side + 2) % 4] if side >= 0 else 0.0, "cell": None, "inside": False, "icon": "",
                      "model": "", "evidence": ""}
            door = ml.side_models_of(layout, outside).get(side, {}) if side >= 0 else {}
            if outside == main_room and direction == front_dir:
                fit = record["front_fit"]
                portal.update({"front": True, "look": front_look(record), "icon": str(record.get("icon", "")), "model": str(record.get("model", "")),
                               "by": "front", "to": str(front_way["to"]) if str(front_way["to"]) != "" else member,
                               "at": fit["at"], "size": fit["size"], "facing": float(fit["facing"]), "toward": fit["toward"],
                               "inside": bool(record.get("inside", False))})
                if str(record.get("footprint_by", "")) == "hand":
                    stated = placement.stated_fit(layout, record.get("entry", {}), outside)
                    said_at = None
                    said_size = None
                    if "at" in stated:
                        said_at = gm.mul2(gm.sub2(fit["at"], ml.centre_of(layout, outside)), grid.CELL_UNITS)
                    if "size" in stated and not bool(stated.get("claim", False)):
                        said_size = gm.mul2(fit["size"], grid.CELL_UNITS)
                    said_front = hand_front(direction, said_at, said_size, stated.get("over_line"))
                    if said_front:
                        portal["hand_front"] = said_front
                elif space_schema.door_only(record):
                    entry = record.get("entry", {})
                    stated = placement.stated_fit(layout, entry, outside) if space_schema.legend_house(record) else space_schema.said_fit(entry)
                    offset = stated.get("at")
                    if offset is not None and side >= 0:
                        portal["hand_front"] = hand_front(direction, gm.v2_of(offset), None)
            elif door and str(door["space"]) == space:
                cell = door["cell"]
                portal.update({"look": "model", "icon": str(door.get("icon", "")), "model": str(door.get("model", "")),
                               "by": str(door.get("by", "rule")), "inside": bool(door["inside"]),
                               "cell": None if bool(door["inside"]) else cell,
                               "at": ml.centre_of(layout, outside) if bool(door["inside"]) else Vector2(float(cell[0]), float(cell[1])),
                               "size": gm.ZERO2 if bool(door["inside"]) else gm.ONE2})
                for source, target in (("size", "sized"), ("front", "sized_front"), ("sink", "sink")):
                    if source in door:
                        portal[target] = float(door[source])
                if "hand_at" in door:
                    portal["hand_at"] = door["hand_at"]
                    portal["at"] = door["hand_at"]
                if "hand_facing" in door:
                    portal["hand_facing"] = door["hand_facing"]
                    portal["facing"] = door["hand_facing"]
                door_size = None
                if "hand_at" in door:
                    door_at = gm.mul2(gm.sub2(door["hand_at"], ml.centre_of(layout, outside)), grid.CELL_UNITS)
                else:
                    door_at = room_positions.hand_exit_at(layout, outside, direction)
                if "size" in door:
                    door_size = gm.mul2(gm.ONE2, float(door["size"]))
                side_front = hand_front(direction, door_at, door_size)
                if side_front:
                    portal["hand_front"] = side_front
            elif direction in ml.VERTICAL and ml.way_door(layout, outside, direction):
                portal["by"] = "way"
            else:
                portal["by"] = "hand" if key in hand_of else "plain"
                if side >= 0 and ml.door_only(layout, outside, side) == space:
                    portal["look"] = "door"
            if str(portal["look"]) == "none" and not bool(portal["front"]):
                portal["look"] = drawn_look(layout, record, portal, hand_of.get(key, {}))
            if key in hand_of:
                portal["evidence"] = str(hand_of[key].get("evidence", ""))
                if not bool(portal["front"]) and str(hand_of[key].get("stands", "")) == "room":
                    portal["stands"] = "room"
            found.append(portal)

        def before(a, b):
            if bool(a["front"]) != bool(b["front"]):
                return bool(a["front"])
            return "%s|%s" % (a["room"], a["dir"]) < "%s|%s" % (b["room"], b["dir"])

        doors.portals[space] = gm.sorted_by(found, before)
    doors.portals_from.clear()
    for space in layout.frames.spaces:
        for portal in ml.portals_of(layout, space):
            doors.portals_from.setdefault(str(portal["room"]), []).append(portal)
