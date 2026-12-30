"""The receipts of the hand layers' house lines (bake/inputs/hand_receipts.py, FIX.1295), noted at release step 8w from the finished records.

`house_model`, `house_in_place`, `house_stands`, `house_inside`, `building` and `elven_roof` are compared with the room_fact, `built_floor` with the room's plate
of the surface. A model the house stage could not seat carries `moved` on its pad row (bake/surface/house_pads.py)."""
from __future__ import annotations

import json

from bake.inputs import hand_receipts
from bake.shared import world_io

STAGE = "world"
TAKEN = ("taken", "")
BUILT_KINDS = ("built", "floor")


def house_model(value, room, pad, plate):
    stands = str(room.get("house_model", ""))
    if stands != value:
        return "moved", "the room stands %s, the line states %s" % (stands or "no model", value)
    return _seated(pad)


def house_group(value, room, pad, plate, expected=None):
    if not room.get("house_model"):
        return "moved", "no model stands for house_group %s" % value
    if pad is None:
        return "moved", "no seated house pad for house_group %s" % value
    pad_rooms = {str(r) for r in (pad.get("rooms") or ())}
    if expected is not None:
        want = {str(r) for r in expected}
        if len(want) < 2 or pad_rooms != want:
            return "moved", "house_group %s pad has %s, expected %s" % (value, sorted(pad_rooms), sorted(want))
    elif len(pad_rooms) < 2:
        return "moved", "house_group %s did not join multiple rooms" % value
    return _seated(pad)


def house_in_place(value, room, pad, plate):
    if not room.get("house_model"):
        return "moved", "no model stands in place of the icon"
    return _seated(pad)


def _seated(pad):
    if pad and pad.get("moved"):
        return "moved", pad["moved"]
    return TAKEN


def house_stands(value, room, pad, plate):
    if not room.get("house_model"):
        return "moved", "no model stands on the room"
    return _seated(pad)


def house_inside(value, room, pad, plate):
    if bool(room.get("house_inside")) != bool(value):
        return "moved", "the room's inside is %s, the line states %s" % (bool(room.get("house_inside")), bool(value))
    if value and not room.get("house_model"):
        return "moved", "no model stands to keep the room inside of"
    return TAKEN


def building(value, room, pad, plate):
    if bool(room.get("encloses")) == bool(value):
        return TAKEN
    return "moved", "the room is %s a building, the line states otherwise" % ("" if room.get("encloses") else "not")


def built_floor(value, room, pad, plate):
    if plate is None:
        return "waiting", "the surface holds no plate of the room"
    if bool(plate.get("built_floor") or plate.get("kind") in BUILT_KINDS) == bool(value):
        return TAKEN
    return "moved", "the surface's plate of the room has %s built floor" % ("no" if value else "a")


def elven_roof(value, room, pad, plate):
    stands = (room.get("look") or {}).get("elven_roof")
    if stands == value:
        return TAKEN
    return "moved", "the room's roof is %s, the line states %s" % (stands or "unsaid", value)


def complex_(value, room, pad, plate):
    return "moved", "the complex is read from the room's area line alone"


FIELDS = {"house_model": house_model, "house_group": house_group, "house_in_place": house_in_place, "house_inside": house_inside,
          "house_stands": house_stands, "building": building,
          "built_floor": built_floor, "elven_roof": elven_roof, "complex": complex_}


def note_lines(book, layers, rooms, surface):
    """`rooms`: hand_receipts.rooms_of(); `surface`: surface.json's document (`plates`, `house_pads`)."""
    pads = {str(rid): row for row in (surface.get("house_pads") or {}).get("list") or () for rid in row["rooms"]}
    plates = surface.get("plates") or {}
    group_members = {}
    for name, key in hand_receipts.room_field_rows(layers, "house_group"):
        group_name = str(layers[name]["rooms"][key]["house_group"])
        member = str(rooms[key][1]["id"]) if key in rooms else str(key)
        group_members.setdefault(group_name, set()).add(member)
    for field, read in FIELDS.items():
        for name, key in sorted(hand_receipts.room_field_rows(layers, field)):
            if key not in rooms:
                verdict, why = "waiting", "the map has no room %s" % key
            else:
                room = rooms[key][1]
                rid = str(room["id"])
                value = layers[name]["rooms"][key][field]
                if field == "house_group":
                    verdict, why = read(value, room, pads.get(rid), plates.get(rid), expected=group_members.get(str(value)))
                else:
                    verdict, why = read(value, room, pads.get(rid), plates.get(rid))
            hand_receipts.note(book, name, key, field, verdict, why)
    return book


def carry(reader, book):
    layers = hand_receipts.room_layers()
    wanted = {key for field in FIELDS for _name, key in hand_receipts.room_field_rows(layers, field)}
    surface = json.loads(world_io.file_of(reader, world_io.SURFACE, STAGE))
    return note_lines(book, layers, hand_receipts.rooms_of(reader, wanted), surface)
