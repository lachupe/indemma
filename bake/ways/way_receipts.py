from __future__ import annotations

from bake.inputs import hand_receipts
from bake.inputs.hand_receipts import ROOM_FACT
from bake.inputs.tree_flag import UP_A_TREE
from bake.layout import baked_layout
from bake.room_rules.room_facts.catalogue import SIDES
from bake.shared import relief_height as rh
from bake.ways import hill_lane, way_encode
from bake.ways.ground_piece import HAND_PIECES

SEAT_FIELD = baked_layout.kind_of(baked_layout.FIELD, baked_layout.SEAT)
PATHS = "layout/paths"
SEAT_GROUND = baked_layout.kind_of(baked_layout.GROUND, baked_layout.SEAT)
INPUTS = (ROOM_FACT, SEAT_FIELD, SEAT_GROUND, hand_receipts.book_kind(hand_receipts.SIDES))
STREET, PAVED, COBBLES, STRAIGHT = "CITY", "paved", "cobbles", "straight"
TAKEN = ("taken", "")
LANE_OFF = 0.05
MODEL_TAKEN = ("taken", "the way stands and carries the line; whether its model is drawn is the game's choice")
NO_ROAD = "no side of the room is a road"


def _ground(end, direction):
    return way_encode.decode(end, direction).get("ground_way") or {}


def _look(room):
    return room.get("look") or {}


def _exit_road(room, direction):
    entry = (room.get("exits") or {}).get(direction)
    return None if entry is None else entry.get("road") or {}


def way(asked, direction, room, ends, paths):
    if direction in SIDES and asked == "stairs":
        relief = room.get("stair_relief", [])
        for k in range(rh.LIFT_AT + 10, len(relief) - 5, 6):
            if relief[k] >= rh.RAMP_CODE and int(relief[k]) % rh.ABUTMENT_CODE == SIDES.index(direction) and rh.stair_gap(relief[k + 3]):
                return TAKEN
        return "moved", "no stair rises to the %s" % direction
    end = ends.get(direction)
    if end is None:
        return "moved", "no way %s stands" % direction
    place = way_encode.decode(end, direction)
    ground = place.get("ground_way")
    if ground:
        stands, by, wanted = str(ground.get("piece", "")), str(ground.get("chosen_by", "")), HAND_PIECES.get(asked, asked)
    else:
        stands, by, wanted = str(place.get("way", "")), str(place.get("way_origin", "")), asked
    if stands == wanted and by in ("hand", ""):
        return TAKEN
    return "moved", "%s: %s stands, the line asks %s%s" % (direction, stands or "nothing", asked, ", chosen by: %s" % by if by else "")


def way_model(asked, direction, room, ends, paths):
    end = ends.get(direction)
    if end is None:
        return "moved", "no way %s stands" % direction
    carried = (_look(room).get("way_models") or {}).get(direction)
    if carried != asked:
        return "moved", "%s: the room carries %s, the line asks %s" % (direction, carried or "no model", asked)
    if end.get("arrow") and _ground(end, direction).get("model") != asked:
        return "moved", "%s: only an arrow stands" % direction
    return MODEL_TAKEN


def hill_course(asked, direction, ends):
    end = ends.get(direction)
    ground = _ground(end, direction) if end else {}
    if ground.get("piece") != hill_lane.PIECE:
        return "moved", "%s: no lane is laid, %s stands" % (direction, ground.get("piece", "nothing"))
    off = hill_lane.off_course(asked, ground["profile"])
    return TAKEN if off <= LANE_OFF else ("moved", "%s: the lane runs %.2f off the points" % (direction, off))


def path_course(asked, direction, room, ends, paths):
    if direction == "up":
        return hill_course(asked, direction, ends)
    record = paths.get("%s|%s" % (room["id"], direction))
    if record is None:
        return "waiting", "no path is drawn %s" % direction
    if asked == STRAIGHT:
        if all(float(crossing["offset"]) == 0.0 for crossing in record["crossings"]):
            return TAKEN
        return "moved", "%s: the path winds, the line asks it straight" % direction
    cells = [[float(part) for part in cell] for cell in record["cells"]]
    if str(record["from"]) != str(room["id"]):
        cells.reverse()
    if cells == [[float(part) for part in cell] for cell in asked]:
        return TAKEN
    return "moved", "%s: the path runs over the cells %s" % (direction, cells)


def trodden(asked, direction, room, ends, paths):
    road = _exit_road(room, direction)
    if not road:
        return "waiting", "the room has no way %s" % direction if road is None else "the way %s is not seen" % direction
    if road["style"] == asked:
        return TAKEN
    return "moved", "%s: the way stands %s, the line asks %s" % (direction, road["style"], asked)


def road_style(asked, room):
    own = _look(room).get("trodden") or {}
    roads = {direction: _exit_road(room, direction) for direction in room.get("exits") or {}}
    roads = {direction: road["style"] for direction, road in sorted(roads.items()) if road}
    if not roads:
        return "waiting", NO_ROAD
    plain = {direction: style for direction, style in roads.items() if direction not in own}
    if not plain:
        return "waiting", "every road of the room has a trodden line of its own"
    for direction, style in plain.items():
        if style != asked:
            return "moved", "%s: the road stands %s, the line asks %s" % (direction, style, asked)
    return TAKEN


def streets(asked, room):
    if room.get("floor_terrain") != STREET:
        return "waiting", "the room is no street: its ground is %s" % room.get("floor_terrain")
    stands = str(_look(room).get("street_floor") or PAVED)
    if stands == asked or (asked == PAVED and stands == COBBLES):
        return TAKEN
    return "moved", "the street stands %s, the line asks %s" % (stands, asked)


def up_a_tree(asked, room):
    if bool(room.get("aloft")) == bool(asked):
        return TAKEN
    return "moved", "the room stands %s" % ("up a tree" if room.get("aloft") else "on no tree: indoors or on a span")


BY_DIRECTION = {"ways": way, "way_models": way_model, "path_course": path_course, "trodden": trodden}
BY_ROOM = {
    "road_style": road_style,
    "streets": streets,
    UP_A_TREE: up_a_tree,
}
FIELDS = tuple(BY_DIRECTION) + tuple(BY_ROOM)


def answer(field, value, room, ends, paths):
    if field in BY_ROOM:
        return BY_ROOM[field](value, room)
    if not value:
        return "waiting", "the line names no way"
    answers = [BY_DIRECTION[field](asked, str(direction), room, ends, paths) for direction, asked in sorted(value.items())]
    return next((one for one in answers if one[0] != "taken"), answers[0])


def note_lines(book, layers, rooms, ends, paths):
    for field in FIELDS:
        for name, key in sorted(hand_receipts.room_field_rows(layers, field)):
            room = rooms.get(key)
            if room is None:
                verdict, why = "waiting", "the map has no room %s" % key
            else:
                verdict, why = answer(field, layers[name]["rooms"][key][field], room, ends.get(str(room["id"])) or {}, paths)
            hand_receipts.note(book, name, key, field, verdict, why)
    return book


def paths_of(tx):
    held = tx.get(SEAT_FIELD, PATHS)
    if held is None:
        raise LookupError("no %s piece %s in the store: the ways' seat has not laid its layout" % (SEAT_FIELD, PATHS))
    return baked_layout.plain(held)


def carry(tx, ends, book):
    layers = hand_receipts.room_layers()
    wanted = {key for field in FIELDS for _name, key in hand_receipts.room_field_rows(layers, field)}
    rooms = {key: room for key, (_held, room) in hand_receipts.rooms_of(tx, wanted).items()}
    for name, key in hand_receipts.room_field_rows(layers, "ways"):
        if key in rooms and any(side in layers[name]["rooms"][key]["ways"] for side in SIDES):
            ground = baked_layout.plain(tx.get(SEAT_GROUND, str(rooms[key]["id"])) or {})
            rooms[key] = dict(rooms[key], stair_relief=ground.get("rl", []))
    return note_lines(book, layers, rooms, ends, paths_of(tx))
