"""The receipts of the hand layers' prop and place lines (bake/inputs/hand_receipts.py, FIX.1300), noted at release step 8w from the finished
records: an incremental bake decides only the woken rooms, the book answers every line.

A room's props are asked of the one decision of which props it shows (bake/room_rules/room_facts/props_shown.py), made over its `props_room`
piece with the room hand layers laid over it in the game's order. A `place` line of a way up or down is compared with the end of the way
records; one of a level exit or a spot, an `accents` line and a `landmark` line wait, naming who reads them."""
from __future__ import annotations

import os

from bake.inputs import hand_receipts
from bake.inputs.hand_receipts import ROOM_FACT
from bake.props import kinds
from bake.room_rules.room_facts import props_shown
from bake.room_rules.room_facts.overlay import merge_patch
from bake.shared.overlay_defaults import DEFAULTS

INPUTS = (ROOM_FACT, kinds.ROOM, hand_receipts.book_kind(hand_receipts.SIDES))
TAKEN = ("taken", "")
PATCH_FIELDS = ("props", "add", "baked_props", "remove", "place", "suppress", "hand", "note", "fingerprints")
FIELDS = ("props", "add", "baked_props", "remove", "place", "accents", "landmark")
UNBAKED = {
    "accents": "the game scatters the room's accents as it draws (src/runtime/rooms/room_seeding.gd)",
    "landmark": "no bake step or game reader takes a landmark line yet",
}
LEVEL_EXIT = "release step 8 lays the room by the exit's point and the game anchors the exit there (src/shared/map/room_spots.gd)"
PLAYER_SPOT = "the game stands the player there (src/shared/rooms/active_area.gd)"
SPOT = "the game anchors the spot there as it draws (src/shared/map/room_spots.gd)"
SEEDED_PLACE = "the game places the seeded prop as it draws (src/runtime/rooms/room_seeding.gd)"


def _turn(a, b):
    return abs((float(a) - float(b) + 180.0) % 360.0 - 180.0)


def _way_place(direction, asked, ends):
    end = ends.get(direction)
    if end is None:
        return "moved", "no way %s stands" % direction
    at, stands = asked.get("at"), end.get("at") or ()
    if at is not None and (len(stands) < 2 or any(abs(float(a) - float(s)) > hand_receipts.TOLERANCE for a, s in zip(at, stands))):
        return "moved", "the way %s stands at %s, the line asks %s" % (direction, list(stands), list(at))
    facing = asked.get("facing")
    if facing is not None:
        wanted = round(float(facing) / 90.0) * 90.0 if direction == "down" else float(facing)
        if _turn(wanted, end.get("facing", 0.0)) > hand_receipts.TOLERANCE:
            return "moved", "the way %s faces %s, the line asks %s" % (direction, end.get("facing", 0.0), facing)
    return TAKEN


def _stale(item, patch):
    prints = patch.get("fingerprints") or {}
    return item["id"] in prints and str(prints[item["id"]]) != str(item.get("print", ""))


def place_key(key, asked, rid, patch, ends):
    group, _, name = key.partition(":")
    if group == "exit":
        return _way_place(name, asked, ends) if name in ("up", "down") else ("waiting", LEVEL_EXIT)
    if group == "spot":
        return "waiting", PLAYER_SPOT if name == "player" else SPOT
    if group == "slot":
        return "waiting", SPOT
    if group == "seed":
        return "waiting", SEEDED_PLACE
    item = {one["id"]: one for one in props_shown.shown_items(rid, patch)}.get(key)
    if item is None:
        return "moved", "no prop %s is shown" % key
    if item["authored"]:
        return "moved", "%s is a listed prop: it stands where its listing says" % key
    if _stale(item, patch):
        return "moved", "%s changed since the line was written" % key
    return TAKEN


def removal(value, rid, patch):
    held = {item["id"]: item for item in props_shown.collect_items(rid, patch)}
    for ident in value:
        item = held.get(ident)
        if item is None:
            return "moved", "no prop %s stands in the room to remove" % ident
        if item.get("origin") == "hand":
            return "moved", "%s is the hand's own prop: a removal does not reach it" % ident
        if _stale(item, patch):
            return "moved", "%s changed since the line was written: it stands" % ident
    return TAKEN


def listing(field, value, rid, patch):
    if field == "baked_props":
        asked = props_shown.baked_items(rid, {field: value}, None)
    else:
        asked = props_shown.listed_items("list" if field == "props" else "reading", value, field)
    shown = {item["id"] for item in props_shown.shown_items(rid, patch)}
    gone = [item["id"] for item in asked if item["id"] not in shown]
    if gone:
        return "moved", "not shown, removed, suppressed or replaced: %s" % ", ".join(gone)
    return TAKEN


def answer(field, value, rid, patch, ends):
    if field in UNBAKED:
        return "waiting", UNBAKED[field]
    if not value:
        return "waiting", "the line names nothing"
    if field == "place":
        laid = patch.get("place") or {}
        answers = [place_key(key, asked, rid, patch, ends) if laid.get(key) == asked
                   else ("moved", "a higher hand layer places %s otherwise" % key) for key, asked in sorted(value.items())]
        return next((one for one in answers if one[0] != "taken"), TAKEN)
    if patch.get(field) != value:
        return "moved", "a higher hand layer's %s line of the room stands over it" % field
    if field == "remove":
        return removal(value, rid, patch)
    return listing(field, value, rid, patch)


def patches(layers, rooms, pieces):
    out = {held: dict(pieces.get(held) or {}) for held, _room in rooms.values()}
    for name in (os.path.basename(path) for path in DEFAULTS):
        for key, entry in ((layers.get(name) or {}).get("rooms") or {}).items():
            if key in rooms and isinstance(entry, dict):
                merge_patch(out[rooms[key][0]], {field: entry[field] for field in PATCH_FIELDS if field in entry})
    return out


def note_lines(book, layers, rooms, pieces, ends):
    """`rooms`: hand_receipts.rooms_of(); `pieces`: {room key: props_room piece}; `ends`: {room id: {direction: end of the way records}}."""
    laid = patches(layers, rooms, pieces)
    for field in FIELDS:
        for name, key in sorted(hand_receipts.room_field_rows(layers, field)):
            if key not in rooms:
                verdict, why = "waiting", "the map has no room %s" % key
            else:
                held, room = rooms[key]
                verdict, why = answer(field, layers[name]["rooms"][key][field], held, laid[held], ends.get(str(room["id"])) or {})
            hand_receipts.note(book, name, key, field, verdict, why)
    return book


def carry(tx, ends, book):
    layers = hand_receipts.room_layers()
    wanted = {key for field in PATCH_FIELDS for _name, key in hand_receipts.room_field_rows(layers, field)}
    rooms = hand_receipts.rooms_of(tx, wanted)
    pieces = {held: tx.get(kinds.ROOM, held) for held, _room in rooms.values()}
    return note_lines(book, layers, rooms, pieces, ends)
