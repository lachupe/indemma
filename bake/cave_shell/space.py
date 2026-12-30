"""What each room of a cave is beyond its rectangle: how high its ceiling stands and how far the cave runs on past it.

The walkable rooms stay as the map has them. A vast place (data/overlays/places_envelopes.json, the Vast Cavern of the dragon) runs on past
them: you see it and cannot go there, since only exits walk. Order of who decides a ceiling: the pilot's hand value, the vast place's
`ceiling_unseen`, the ceilings reading (data/overlays/readings_ceilings.json)."""
from __future__ import annotations

from typing import NamedTuple

import numpy as np

from bake.shared import cave_arches, keyed_table, keys
from bake.shared.grid import LEVEL_HEIGHT

PLAN_MOST = 0.95
WALK_CLEAR = 1.3       # units of hollow always kept either side of a walking line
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


DOME_PLAN_SQUARENESS = 3.0
DOME_SWELL_FULLNESS = 0.62


class ArchOpening(NamedTuple):
    room: str
    side: str
    to: str
    width: float
    spring: float
    height: float


class Dome(NamedTuple):
    """One vault over a hall of several rooms."""
    storey: int
    box: tuple
    top: float
    hole: float
    squareness: float = DOME_PLAN_SQUARENESS
    fullness: float = DOME_SWELL_FULLNESS
    inset: float = 2.0
    corner: float = 5.0
    smooth: bool = False
    snap_openings: bool = False
    arch_openings: tuple = ()

    def over(self, x, y):
        """0 at the foot of the vault and outside it, 1 at its top."""
        x0, y0, x1, y1 = self.box
        if self.smooth:
            x0, y0, x1, y1 = x0 + self.inset, y0 + self.inset, x1 - self.inset, y1 - self.inset
        u = np.abs((np.asarray(x, float) - (x0 + x1) / 2) / ((x1 - x0) / 2))
        v = np.abs((np.asarray(y, float) - (y0 + y1) / 2) / ((y1 - y0) / 2))
        out = np.minimum((u ** self.squareness + v ** self.squareness) ** (1.0 / self.squareness), 1.0)
        return (1.0 - out ** 2) ** self.fullness

    def hole_box(self):
        x, y, half = (self.box[0] + self.box[2]) / 2, (self.box[1] + self.box[3]) / 2, self.hole / 2
        return (x - half, y - half, x + half, y + half)


def joined(held, links):
    """Whether every two of the rooms `held` that share a side have a way between them: a vaulted hall's floor is one open hollow."""
    ways = {frozenset(row[:2]) for row in links}
    pairs = [(a, b) for i, a in enumerate(held) for b in held[i + 1:]
             if (abs(abs(a.centre[0] - b.centre[0]) - a.half[0] - b.half[0]) < 0.1 and abs(a.centre[1] - b.centre[1]) < a.half[1] + b.half[1] - 0.1)
             or (abs(abs(a.centre[1] - b.centre[1]) - a.half[1] - b.half[1]) < 0.1 and abs(a.centre[0] - b.centre[0]) < a.half[0] + b.half[0] - 0.1)]
    return all(frozenset((a.id, b.id)) in ways for a, b in pairs)


def domes_of(rooms, links, told):
    """The halls under one vault (cave_shell_pilot.json `domes`: name -> {rooms, height, hole}) of the frame's `rooms`. A hall is a full
    rectangle of shell rooms on one storey and one floor with no room above it."""
    out = []
    for name, row in sorted(told.items()):
        held = [rooms[k] for k in row["rooms"] if k in rooms]
        if not held:
            continue
        box = (min(r.centre[0] - r.half[0] for r in held), min(r.centre[1] - r.half[1] for r in held),
               max(r.centre[0] + r.half[0] for r in held), max(r.centre[1] + r.half[1] for r in held))
        full = abs(sum(4 * r.half[0] * r.half[1] for r in held) - (box[2] - box[0]) * (box[3] - box[1])) < 1e-3
        level = len({(r.storey, r.floor) for r in held}) == 1 and all(r.shell for r in held)
        if len(held) != len(row["rooms"]) or not full or not level:
            raise ValueError("dome %s: its rooms are no full rectangle of cave rooms on one floor" % name)
        if not joined(held, links):
            raise ValueError("dome %s: two of its rooms side by side have no way between them" % name)
        top = held[0].floor + float(row["height"])
        base = held[0].storey * LEVEL_HEIGHT
        over = [o.id for o in rooms.values() if o.storey > held[0].storey and o.storey * LEVEL_HEIGHT + o.floor < base + top
                and min(o.centre[0] + o.half[0], box[2]) > max(o.centre[0] - o.half[0], box[0])
                and min(o.centre[1] + o.half[1], box[3]) > max(o.centre[1] - o.half[1], box[1])]
        if over:
            raise ValueError("dome %s: it rises into %s" % (name, ", ".join(sorted(over))))
        squareness = float(row.get("squareness", DOME_PLAN_SQUARENESS))
        fullness = float(row.get("fullness", DOME_SWELL_FULLNESS))
        inset = float(row.get("inset", 2.0))
        corner = float(row.get("corner", 5.0))
        half_span = min(box[2] - box[0], box[3] - box[1]) / 2.0
        if squareness <= 0.0 or fullness <= 0.0 or not (0.0 <= inset < half_span) or corner < 0.0:
            raise ValueError("dome %s: invalid shape parameters" % name)
        held_ids = {r.id for r in held}
        arches = []
        raw_arches = row["arch_openings"] if "arch_openings" in row else cave_arches.for_dome(name)
        for item in raw_arches:
            rid, side, to = str(item["room"]), str(item["side"]), str(item["to"])
            width, spring, height = float(item["width"]), float(item["spring"]), float(item["height"])
            if rid not in held_ids or side not in SIDE or width <= 0.0 or not (0.0 < spring < height):
                raise ValueError("dome %s: invalid arch opening %s" % (name, item))
            arches.append(ArchOpening(rid, side, to, width, spring, height))
        out.append(Dome(
            held[0].storey,
            box,
            top,
            float(row["hole"]),
            squareness,
            fullness,
            inset,
            corner,
            bool(row.get("smooth", False)),
            bool(row.get("snap_openings", False)),
            tuple(arches),
        ))
    return out


def tunnels_of(rooms, told):
    for name, row in sorted(told.items()):
        held = [rooms[k] for k in row["rooms"] if k in rooms]
        if not held:
            continue
        width = float(row["width"])
        if len(held) != len(row["rooms"]) or not all(r.shell for r in held):
            raise ValueError("tunnel %s: not all of its rooms are cave rooms" % name)
        if width / 2 > min(min(r.half) for r in held) * PLAN_MOST:
            raise ValueError("tunnel %s: %.1f wide leaves no rock between it and its neighbour" % (name, width))
        for r in held:
            r.bore, r.bowl = width, float(row["bowl"])
            r.unseen, r.ceiling = False, float(row["height"])


def passages_of(rooms, told):
    for rid, row in sorted(told.items()):
        r = rooms.get(rid)
        if r is None:
            continue
        width = float(row["width"])
        if not r.shell:
            raise ValueError("passage %s: not a cave room" % rid)
        if width / 2 > min(r.half) * PLAN_MOST:
            raise ValueError("passage %s: %.1f wide leaves no rock round it" % (rid, width))
        r.passage = width
        r.unseen, r.ceiling = False, float(row["height"])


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
    tunnels_of(place.rooms, pilot.get("tunnels", {}))
    passages_of(place.rooms, pilot.get("passages", {}))
    for k, envelope in held.items():
        place.rooms[k].reach = reach_of(place.rooms[k], envelope, place)
    for k, told in pilot.get("reach", {}).items():
        if k in place.rooms:
            place.rooms[k].reach = {letter: float(units) for letter, units in told.items()}
