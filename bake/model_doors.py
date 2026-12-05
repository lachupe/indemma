"""FIX.934 (fact model.face_leaf): which face of which model a way's seat meets, and whether the model carries the way's door there.

The table is tools/model_doors.py's (data/model_doors.json: each model's own door leaves per face, measured on its mesh); this module only
reads it. The side stage (side_pieces.face_walls()) asks face_model() for every face it answers "model:<space>", and way_records.set_walls()
writes the drawer from the answer: "model:<space>" only where own_leaf() is true (the model's leaves are the way's door, HouseDoor), else
WayObject keeps the leaf, in the opening the way already has (a doorway piece's, the side stage's cut).

A house model is stood with its door wall (+Z, "front") toward one way out of its rooms. Which, and which model stands, is the house record's
(MapBuildings.house_record(), fact house.front): the edge step writes it (edges.json.gz `houses`: {rooms, model, front {room, dir, to,
door}}) and the window turns the model by the same record (MapRoof.entrance()); a way there meets "front", its other walls "back", "right"
or "left". A way through a way-in model's portal (edge.portal.model, PortalIcon stands it facing the way) meets its front.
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


def model_face(front_side, side):
    """The model's face (tools/model_doors.FACES) a way out of its room on `side` meets, the model's front toward `front_side`."""
    if side == front_side:
        return "front"
    if side == BACK.get(front_side):
        return "back"
    turn = SIDES.index(side) - SIDES.index(front_side)
    return "right" if turn % 4 == 1 else "left"      # +X of a model facing north is east, the side after it in SIDES


class Faces:
    """The per-face model answers of one world: built once over the edge table (`edge_table` its `models`, `houses` and `edges`)."""

    def __init__(self, edge_table):
        self.models = {str(k): v for k, v in (edge_table.get("models") or {}).items() if v}
        self.by_key = {e["key"]: e for e in edge_table.get("edges") or []}
        self.house = {str(r): h for h in edge_table.get("houses") or [] for r in h["rooms"]}

    def of(self, key, face):
        """{file, face, leaf} of the model whose wall way `key`'s `face` ({room, dir}) stands in: the house model over the face's room
        (the way leaves the house there), else the one over the far face's room (the way enters it), else the way's portal model (its
        front); the house's model, and its face from the house record's front; `leaf` the table's own leaf on that face (own_leaf()).
        None where no model is known."""
        room, side = str(face.get("room", "")), str(face.get("dir", ""))
        e = self.by_key.get(key) or {}
        other = e.get("b") if e.get("a") == room else e.get("a")
        for r, s in ((room, side), (other, BACK.get(side, ""))):
            house = self.house.get(r)
            if r in self.models and house and s in SIDES:
                front = house.get("front") or {}
                if r == room and other in house["rooms"]:
                    named = "inside"        # a way between two rooms of one house: inside the model, no face of it
                elif not front:
                    named = ""              # no way leads out of the house on a side: the model's front is no way's
                elif (r, s) == (front["room"], front["dir"]):
                    named = "front"
                elif s == front["dir"]:
                    named = "side"          # the front wall, another room's stretch of it: not the door
                else:
                    named = model_face(front["dir"], s)
                return {"file": house["model"], "face": named, "leaf": own_leaf(house["model"], named)}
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
