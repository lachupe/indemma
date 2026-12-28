"""The receipts of the hand layers' look lines (bake/inputs/hand_receipts.py): the doors and walls (FIX.1296), and the sky, light, look and
ceiling fields (FIX.1298), noted at release step 8w from the finished records: an incremental bake decides only the woken rooms, the book
answers every line.

`masonry` and `materials` are compared with the look its room_fact holds, `door_looks`, `door_sizes` and `door_leaves` with the door piece of the
room's face, `one_sided_doors` with the discovery of the edge record on that face. `sky` and `look_sky` are compared with what its room_fact
stands under, `environment` with whether it stands indoors. A CARRIED field is taken where the look the game reads holds it as written; what
the game draws of it is the game's."""
from __future__ import annotations

from bake.inputs import hand_receipts
from bake.inputs.hand_receipts import ROOM_FACT

DOOR, EDGE = "door", "edge"
INPUTS = (ROOM_FACT, DOOR, EDGE, hand_receipts.book_kind(hand_receipts.SIDES))
TAKEN = ("taken", "")
HEWN, STONE, NO_LEAF = "hewn", "stone", "none"
MATERIAL_NOTES = ("evidence", "how")
INTERIOR, OUTDOOR = "interior", "outdoor"
CARRIED = ("lamp", "culture", "region", "biome", "ground_color", "palette", "saturation", "mist", "particles", "ground_cover", "looks_out",
           "gloom", "eyes", "cobwebs", "curated", "ceiling_rise", "ceiling_hall", "ceiling_unseen", "dome", "daylight")


def _ruled(look):
    why = str((look.get("dressing") or {}).get("why", ""))
    return " (%s)" % why if why else ""


def masonry(asked, look):
    stands = HEWN if look.get("hewn") else str(look.get("masonry", ""))
    if stands == asked:
        return TAKEN
    return "moved", "the room stands %s, the line states %s%s" % (stands or "with no masonry stated", asked, _ruled(look))


def materials(asked, look):
    held = look.get("materials") or {}
    other = ["%s stands %s, the line states %s" % (part, held.get(part) or "unsaid", said)
             for part, said in sorted(asked.items()) if part not in MATERIAL_NOTES and held.get(part) != said]
    if other:
        return "moved", "%s%s" % ("; ".join(other), _ruled(look))
    return TAKEN


def door_looks(asked, door, face):
    stands = str(door.get("look", ""))
    if stands == ("" if asked == STONE else asked):
        return TAKEN
    return "moved", "the door wears %s, the line states %s" % (stands or STONE, asked)


def door_sizes(asked, door, face):
    stands = float(door.get("size", 1.0))
    if stands == float(asked):
        return TAKEN
    return "moved", "the door's size is %s, the line states %s" % (stands, asked)


def door_leaves(asked, door, face):
    said, leaf = str(door.get("leaf_said", "")), str(door.get("leaf", ""))
    if said != asked:
        return "moved", "the door is read as %s, the line states %s" % (said or "no stated leaf", asked)
    if leaf == NO_LEAF and asked != NO_LEAF:
        return "moved", "no leaf hangs there, the line states %s" % asked
    return TAKEN


def one_sided_doors(asked, door, face):
    if face is None:
        return "moved", "no edge record has the face"
    letter, record = face
    found = record.get("discovery") or {}
    if not found.get("secret_" + letter):
        return "moved", "the door is not secret on this face"
    if found.get("secret_" + ("b" if letter == "a" else "a")):
        return "moved", "the door is secret on the far face too"
    return TAKEN


def sky(asked, room):
    return _stands("the room's sky", room.get("sky"), asked)


def look_sky(asked, room):
    return _stands("the room's look_sky", room.get("look_sky"), asked)


def environment(asked, room):
    stands = INTERIOR if room.get("indoor") else OUTDOOR
    return _stands("the room's environment", stands, asked)


def carried(field, asked, look):
    return _stands("the look's %s" % field, look.get(field), asked)


def _stands(what, stands, asked):
    if stands == asked:
        return TAKEN
    if isinstance(asked, dict) and isinstance(stands, dict):
        other = sorted(key for key in set(asked) | set(stands) if asked.get(key) != stands.get(key))
        return "moved", "%s differs from the line in %s" % (what, ", ".join(other))
    return "moved", "%s is %s, the line states %s" % (what, "unsaid" if stands is None else stands, asked)


BY_FACT = {"sky": sky, "look_sky": look_sky, "environment": environment}
BY_ROOM = {"masonry": masonry, "materials": materials}
BY_SIDE = {"door_looks": door_looks, "door_sizes": door_sizes, "door_leaves": door_leaves, "one_sided_doors": one_sided_doors}
FIELDS = tuple(BY_ROOM) + tuple(BY_SIDE) + tuple(BY_FACT) + CARRIED


def answer(field, value, held, room, doors, faces):
    if field in BY_ROOM:
        return BY_ROOM[field](value, room.get("look") or {})
    if field in BY_FACT:
        return BY_FACT[field](value, room)
    if field in CARRIED:
        return carried(field, value, room.get("look") or {})
    if not value:
        return "waiting", "the line names no side"
    for direction, asked in sorted(value.items()):
        face = "%s:%s" % (held, direction)
        if face not in doors:
            return "moved", "%s: no door stands" % direction
        verdict, why = BY_SIDE[field](asked, doors[face], faces.get(face))
        if verdict != "taken":
            return verdict, "%s: %s" % (direction, why)
    return TAKEN


def note_lines(book, layers, rooms, doors, faces):
    """`rooms`: hand_receipts.rooms_of(); `doors`: {`room key:side`: door piece}; `faces`: {`room key:side`: (a or b, edge record)}."""
    for field in FIELDS:
        for name, key in sorted(hand_receipts.room_field_rows(layers, field)):
            if key not in rooms:
                verdict, why = "waiting", "the map has no room %s" % key
            else:
                held, room = rooms[key]
                verdict, why = answer(field, layers[name]["rooms"][key][field], held, room, doors, faces)
            hand_receipts.note(book, name, key, field, verdict, why)
    return book


def faces_of(edges):
    return {face: (letter, record) for key, record in edges.items() for letter, face in zip("ab", key.split("|"), strict=False) if face}


def carry(tx, book):
    layers = hand_receipts.room_layers()
    wanted = {key for field in FIELDS for _name, key in hand_receipts.room_field_rows(layers, field)}
    return note_lines(book, layers, hand_receipts.rooms_of(tx, wanted), tx.all(DOOR), faces_of(tx.all(EDGE)))
