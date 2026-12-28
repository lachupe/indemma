"""The receipts of the hand layers' land, water and plant lines (bake/inputs/hand_receipts.py, FIX.1299), noted at release step 8w from the
finished room facts: an incremental bake decides only the woken rooms, the book answers every line.

A line is `taken` where the look its room_fact holds says what it states and its reader takes that value (bake/shared/hand_values.py)."""
from __future__ import annotations

import json

from bake.inputs import hand_receipts
from bake.inputs.hand_receipts import ROOM_FACT
from bake.shared import hand_values

INPUTS = (ROOM_FACT, hand_receipts.book_kind(hand_receipts.SIDES))
TAKEN = ("taken", "")
FIELDS = ("tree_scale", "vegetation", "variant", "canopy", "tree_height", "dead_trees", "filler", "snow", "land", "relief_scale", "scale",
          "water_pace", "waterfall", "waterfront", "stands_on", "town_edge", "envelope")


def _said(value):
    return "nothing" if value is None else json.dumps(value, sort_keys=True)


def water_pace(value, room):
    taken = hand_values.water_pace(value)
    stated = value.get("pace") if isinstance(value, dict) else value
    if taken is None or taken != stated:
        return "moved", "the flow takes %s, the line states %s" % (_said(taken), _said(stated))
    if not room.get("watery"):
        return "moved", "the room holds no water, no flow shows the pace"
    return TAKEN


def scale(value, room):
    if hand_values.seat_scale(value) is None:
        return "moved", "the seats take a scale over 0 up to 1, the line states %s" % _said(value)
    return TAKEN


def relief_scale(value, room):
    taken = hand_values.relief_scale(value)
    if taken is None or taken != value:
        return "moved", "the relief takes %s, the line states %s" % (_said(taken), _said(value))
    return TAKEN


READ_AS = {"water_pace": water_pace, "scale": scale, "relief_scale": relief_scale}


def answer(field, value, room):
    stands = (room.get("look") or {}).get(field)
    if stands != value:
        return "moved", "the room holds %s, the line states %s" % (_said(stands), _said(value))
    return READ_AS[field](value, room) if field in READ_AS else TAKEN


def note_lines(book, layers, rooms):
    for field in FIELDS:
        for name, key in sorted(hand_receipts.room_field_rows(layers, field)):
            if key not in rooms:
                verdict, why = "waiting", "the map has no room %s" % key
            else:
                verdict, why = answer(field, layers[name]["rooms"][key][field], rooms[key][1])
            hand_receipts.note(book, name, key, field, verdict, why)
    return book


def carry(tx, book):
    layers = hand_receipts.room_layers()
    wanted = {key for field in FIELDS for _name, key in hand_receipts.room_field_rows(layers, field)}
    return note_lines(book, layers, hand_receipts.rooms_of(tx, wanted))
