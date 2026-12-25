from __future__ import annotations

from bake.inputs import hand_receipts
from bake.layout import baked_layout
from bake.ways.way_receipts import SEAT_FIELD

LAND = "layout/land"
ELEVATION, CLIMB = "elevation", "climb"
TAKEN = ("taken", "")


def climb(asked, stands):
    if stands is None:
        return "moved", "no way up from the room to a room of the map: no pair stands"
    if abs(stands - float(asked["rise"])) <= hand_receipts.TOLERANCE:
        return TAKEN
    return "moved", "the pair stands %.2f up, the line asks %.2f" % (stands, float(asked["rise"]))


def elevation(asked, stands):
    if stands is None:
        return "moved", "no frame lifts the room: the layout's elevation solve applies no line to it, it keeps its level"
    if abs(stands - float(asked)) <= hand_receipts.TOLERANCE:
        return TAKEN
    return "moved", "its frame lifts it %.2f, the line asks %.2f" % (stands, float(asked))


def note_lines(book, layers, rooms, stands):
    waiting = {(entry["file"], entry["row"]) for entry in book.values() if entry["field"] == ELEVATION and entry["verdict"] == "waiting"}
    for field, told in ((CLIMB, climb), (ELEVATION, elevation)):
        for name, key in sorted(hand_receipts.room_field_rows(layers, field)):
            if field == ELEVATION and (name, key) not in waiting:
                continue
            room = rooms.get(key)
            if room is None:
                verdict, why = "waiting", "the map has no room %s" % key
            else:
                verdict, why = told(layers[name]["rooms"][key][field], (stands.get(str(room["id"])) or {}).get(field))
            hand_receipts.note(book, name, key, field, verdict, why)
    return book


def stands_of(tx):
    held = tx.get(SEAT_FIELD, LAND)
    if held is None:
        raise LookupError("no %s piece %s in the store: the ways' seat has not laid its layout" % (SEAT_FIELD, LAND))
    return baked_layout.plain(held["v"]["hand_stands"])


def carry(tx, book):
    layers = hand_receipts.room_layers()
    wanted = {key for field in (CLIMB, ELEVATION) for _name, key in hand_receipts.room_field_rows(layers, field)}
    rooms = {key: room for key, (_held, room) in hand_receipts.rooms_of(tx, wanted).items()}
    return note_lines(book, layers, rooms, stands_of(tx))
