"""What each room of a cave is beyond its rectangle: how high its ceiling stands and how far the cave runs on past it.

The walkable rooms stay as the map has them. A vast place (data/overlays/places_envelopes.json, the Vast Cavern of the dragon) runs on past
them: you see it and cannot go there, since only exits walk. Order of who decides a ceiling: the pilot's hand value, the vast place's
`ceiling_unseen`, the ceilings reading (data/overlays/readings_ceilings.json)."""
from __future__ import annotations

from bake.shared import keyed_table, keys

UNSEEN = "unseen"
CEILING_LAYER = "data/overlays/readings_ceilings.json"
ENVELOPE_LAYER = "data/overlays/places_envelopes.json"
SIDE = {"north": "n", "east": "e", "south": "s", "west": "w"}
ACROSS = {"n": (0, 1), "e": (1, 0), "s": (0, -1), "w": (-1, 0)}
NOT_REACHED = ("wall",)        # a side the words close: the cave stops at the room


def read_ceilings():
    return keyed_table.columns(keyed_table.load(CEILING_LAYER)["rooms"], "ceiling_unseen", "ceiling_rise")


def read_envelopes():
    return keyed_table.columns(keyed_table.load(ENVELOPE_LAYER)["rooms"], "ceiling_unseen", "envelope")


def apply_ceiling(room, value):
    if value == UNSEEN:
        room.unseen = True
    elif value:
        room.ceiling = float(value)


def reach_of(room, envelope, place):
    """The sides the vast place runs on past `room`: {letter: units}. Not across a room of the same place, nor a side its words wall."""
    reach = float(envelope.get("reach", 0.0))
    sides = envelope.get("sides", {})
    out = {}
    for word, letter in SIDE.items():
        if sides.get(word, {}).get("edge") in NOT_REACHED:
            continue
        dx, dy = ACROSS[letter]
        x, y = room.west + room.width / 2 + dx, room.south + room.height / 2 + dy
        taken = any(o.hall == room.hall and o.id != room.id and o.storey == room.storey
                    and o.west <= x < o.west + o.width and o.south <= y < o.south + o.height for o in place.rooms.values())
        if not taken:
            out[letter] = reach
    return out


def fill(place, names, pilot, ceilings=None, envelopes=None):
    """Sets each shell room's ceiling, unseen, hall and reach."""
    ceilings = read_ceilings() if ceilings is None else ceilings
    envelopes = read_envelopes() if envelopes is None else envelopes
    hand = pilot.get("ceiling", {})
    held = {}
    for room in place.rooms.values():
        server = names.get(room.id, {}).get("server", "")
        key = keys.room_key(room.id, server)
        said = ceilings.get(key, {})
        if said.get("ceiling_unseen"):
            room.unseen = True
        if said.get("ceiling_rise"):
            room.ceiling = 0.0 - float(said["ceiling_rise"])    # negative: over the room's kind (mesh.room_height())
        entry = envelopes.get(key, {})
        if isinstance(entry.get("envelope"), dict):
            room.hall = str(entry["envelope"].get("place", ""))
            held[room.id] = entry["envelope"]
            if entry.get("ceiling_unseen"):
                room.unseen = True
        if room.id in hand:
            room.unseen, room.ceiling = False, 0.0
            apply_ceiling(room, hand[room.id])
    for k, envelope in held.items():
        place.rooms[k].reach = reach_of(place.rooms[k], envelope, place)
    for k, told in pilot.get("reach", {}).items():
        if k in place.rooms:
            place.rooms[k].reach = {letter: float(units) for letter, units in told.items()}
