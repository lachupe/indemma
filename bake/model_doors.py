"""FIX.934 (fact model.face_leaf): which face of which model a way's seat meets, and whether the model carries the way's door there.

The table is tools/model_doors.py's (data/model_doors.json: each model's own door leaves per face, measured on its mesh); this module only
reads it. The side stage (side_pieces.face_walls()) asks face_model() for every face it answers "model:<space>", and way_records.set_walls()
writes the drawer from the answer: "model:<space>" only where own_leaf() is true (the model's leaves are the way's door, HouseDoor), else
WayObject keeps the leaf, in the opening the way already has (a doorway piece's, the side stage's cut).

A house model is stood with its door wall (+Z, "front") toward one way out of its rooms (MapRoof.entrance(), the one decider of the turn);
house_front() reads only where the rooms force that way (its ways out through a door all leave one room), and a way there meets "front"; its other
walls "back", "right" or "left". Where the turn is not forced ("unsure") no way of the house is given to the model's leaf. A way through a way-in model's portal (edge.portal.model, PortalIcon stands it facing the way) meets its
front.
"""
from __future__ import annotations

import json
import os

from bake import vocab

TABLE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "model_doors.json")
SIDES = ("west", "north", "east", "south")          # MapPresentation.SIDES
BACK = vocab.opposite(4)                         # directions.json's (bake/vocab.py)
_table = {}


def table():
    """data/model_doors.json `models`: file key -> {size, faces: {face: {leaves, opening}}}."""
    if not _table:
        with open(TABLE, encoding="utf-8") as handle:
            _table.update(json.load(handle).get("models") or {})
    return _table


def key_of(file):
    """The table's key of a model file as the records name it ("res://assets/x/y.glb")."""
    name = str(file or "").replace("res://assets/", "")
    return name[:-4] if name.endswith(".glb") else name


def houses(models, edges):
    """{room: (its house's rooms sorted by id)} of the rooms a building model stands over (`models` {room: file}, the edge table's), one
    house the rooms of one model a way joins (MapBuildings.key_of(), house_pads.groups())."""
    parent = {r: r for r in models}

    def find(r):
        while parent[r] != r:
            parent[r] = parent[parent[r]]
            r = parent[r]
        return r

    for e in edges:
        a, b = e.get("a"), e.get("b")
        if a in parent and b in parent and models[a] == models[b] and (e.get("exit_a") or e.get("exit_b")):
            parent[find(a)] = find(b)
    groups = {}
    for r in parent:
        groups.setdefault(find(r), []).append(r)
    return {r: tuple(sorted(g, key=lambda x: (len(x), x))) for g in groups.values() for r in g}


def house_front(members, edges_of):
    """(room, side) the house's model faces (its +Z) where the rooms force it: MapRoof.entrance() turns a hand's house model to a way out of
    its rooms to a room not in them, a way through a door first, in the lid's order of its rooms and SIDES' order of a room's sides; where
    every way out with a door leaves one room, the front is the first of them in SIDES' order, whatever order the lid holds its rooms in.
    UNSURE where ways out with a door leave two or more rooms (the lid's order picks one at run time: the bake cannot say which, so no way
    of that house is given to the model's leaf); None where no way out has a door. `edges_of` {room: [edge]}."""
    inside, doors = set(members), []
    for room in members:
        for e in edges_of.get(room, ()):
            mine = "a" if e.get("a") == room else "b"
            other = e.get("b" if mine == "a" else "a")
            side = e.get("dir_" + mine)
            if side in SIDES and e.get("exit_" + mine) and other and other not in inside and e.get("door"):
                doors.append((room, side))
    if len({room for room, _side in doors}) == 1:      # one room's ways: entrance() takes them in SIDES' order, the first with a door
        return min(doors, key=lambda d: SIDES.index(d[1]))
    return UNSURE if doors else None


UNSURE = ("", "")


def model_face(front_side, side):
    """The model's face (tools/model_doors.FACES) a way out of its room on `side` meets, the model's front toward `front_side`."""
    if side == front_side:
        return "front"
    if side == BACK.get(front_side):
        return "back"
    turn = SIDES.index(side) - SIDES.index(front_side)
    return "right" if turn % 4 == 1 else "left"      # +X of a model facing north is east, the side after it in SIDES


class Faces:
    """The per-face model answers of one world: built once over the edge table (`edge_table` its `models` and `edges`)."""

    def __init__(self, edge_table):
        self.models = {str(k): v for k, v in (edge_table.get("models") or {}).items() if v}
        edges = edge_table.get("edges") or []
        self.by_key = {e["key"]: e for e in edges}
        self.house = houses(self.models, edges)
        self.edges_of = {}
        for e in edges:
            for r in (e.get("a"), e.get("b")):
                if r:
                    self.edges_of.setdefault(r, []).append(e)
        self._fronts = {}

    def front(self, room):
        members = self.house.get(room)
        if members not in self._fronts:
            self._fronts[members] = house_front(members, self.edges_of) if members else None
        return self._fronts[members]

    def of(self, key, face):
        """{file, face, leaf} of the model whose wall way `key`'s `face` ({room, dir}) stands in: the building model over the face's room
        (the way leaves the house there), else the one over the far face's room (the way enters it), else the way's portal model (its
        front); `leaf` the table's own leaf on that face (own_leaf()). None where no model is known."""
        room, side = str(face.get("room", "")), str(face.get("dir", ""))
        e = self.by_key.get(key) or {}
        other = e.get("b") if e.get("a") == room else e.get("a")
        for r, s in ((room, side), (other, BACK.get(side, ""))):
            if r in self.models and s in SIDES:
                front = self.front(r)
                if r == room and other in self.house.get(r, ()):
                    named = "inside"        # a way between two rooms of one house: inside the model, no face of it
                elif front is None:
                    named = ""              # no way out of the house has a door: the model's front is not this way's
                elif front == UNSURE:
                    named = "unsure"        # house_front(): more than one door out, the front is the lid's order's
                elif (r, s) == front:
                    named = "front"
                elif s == front[1]:
                    named = "side"          # the front wall, another room's stretch of it: not the door
                else:
                    named = model_face(front[1], s)
                return {"file": self.models[r], "face": named, "leaf": own_leaf(self.models[r], named)}
        portal = e.get("portal") or {}
        if portal.get("model"):
            return {"file": portal["model"], "face": "front", "leaf": own_leaf(portal["model"], "front")}
        return None


def own_leaf(file, face):
    """Whether model `file` carries door leaves of its own on `face` (the table's)."""
    return bool(((table().get(key_of(file)) or {}).get("faces") or {}).get(face))


def opening(file, face):
    """The doorway the model's own leaves stand in on `face` (the table's, model units), {} where none."""
    return dict((((table().get(key_of(file)) or {}).get("faces") or {}).get(face) or {}).get("opening") or {})
