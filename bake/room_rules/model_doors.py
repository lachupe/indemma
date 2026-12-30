"""FIX.934 (fact model.face_leaf): which face of which model a way's seat meets, and whether the model carries the way's door there.

The table is tools/model_doors.py's (data/model_doors.json: each model's own door leaves per face, measured on its mesh); this module only
reads it. The side stage (side_pieces.face_walls()) asks face_model() for every face it answers "model:<space>", and way_records.set_walls()
writes the drawer from the answer: "model:<space>" only where own_leaf() is true (the model's leaves are the way's door, HouseDoor), else
WayObject keeps the leaf, in the opening the way already has (a doorway piece's, the side stage's cut).

A house model is stood with its door wall (+Z, "front") toward one way out of its rooms. Which, and which model stands, is the house record's
(DoorLook.house_record(), fact house.front): the edge step writes it (edges.json.gz `houses`: {rooms, model, front {room, dir, to,
door}}) and the window turns the model by the same record (MapRoof.entrance()); a way there meets "front", its other walls "back", "right"
or "left". A way through a way-in model's portal (edge.portal.model, PortalIcon stands it facing the way) meets its front.
"""
from __future__ import annotations

import json
import os

from bake.shared import vocab
from bake.shared import code_ran
from bake.shared import outer_crowns
from bake.room_rules import model_pool

TABLE = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "data", "model_doors.json")
SHELLS = "res://data/house_kit/shells/"
PLAIN = "res://data/house_kit/plain/"
HOBBIT = "res://data/house_kit/hobbit/"
PLANS = (PLAIN, HOBBIT)
STANDING = (("res://src/runtime/houses/", ".tscn"), (PLAIN, ".json"), (HOBBIT, ".json"), (SHELLS, ".json"))
SIDES = ("west", "north", "east", "south")          # MapPresentation.SIDES
BACK = vocab.opposite(4)                         # directions.json's (bake/shared/vocab.py)
@code_ran.memo()
def table():
    """data/model_doors.json `models`: file key -> {size, faces: {face: {leaves, opening}}}."""
    with open(TABLE, encoding="utf-8") as handle:
        return json.load(handle).get("models") or {}


def key_of(file):
    """The table's key of a model file as the records name it ("res://assets/x/y.glb")."""
    name = str(file or "").replace("res://assets/", "")
    return name[:-4] if name.endswith(".glb") else name


def has_inside(file):
    """Whether one can be inside model `file`: it has places to stand and fewer than half of them lie inside its solid (the table's
    `inside`, tools/model_doors.py inside_of()); a model the table has no such row of keeps its inside."""
    said = (table().get(key_of(file)) or {}).get("inside")
    return said is None or 2 * said["solid"] < said["places"]


def standing_house(file):
    if not any(str(file).startswith(folder) and str(file).endswith(end) for folder, end in STANDING):
        return {}
    return table().get(key_of(file)) or {}


def doorways(file):
    """The faces of model `file` that offer a way through (the table's `doorways`, tools/model_doors.py)."""
    return (table().get(key_of(file)) or {}).get("doorways") or []


def standing_opening(model):
    """The doorway a registered standing house was built round on face `model` ({file, face}), {} for any other model."""
    if not standing_house(model["file"]):
        return {}
    cut = opening(model["file"], model.get("face", ""))
    return {k: cut[k] for k in ("width", "height", "depth", "shape")} if cut else {}


def model_face(front_side, side):
    """The model's face (tools/model_doors.FACES) a way out of its room on `side` meets, the model's front toward `front_side`."""
    if side == front_side:
        return "front"
    if side == BACK.get(front_side):
        return "back"
    turn = SIDES.index(side) - SIDES.index(front_side)
    return "left" if turn % 4 == 1 else "right"


class Faces:

    def __init__(self, edge_table, gem_doors=()):
        self.gem_doors = frozenset(gem_doors)
        self.models = {str(k): v for k, v in (edge_table.get("models") or {}).items() if v}
        self.by_key = {e["key"]: e for e in edge_table.get("edges") or []}
        self.house = {str(r): h for h in edge_table.get("houses") or [] for r in h["rooms"]}

    def of(self, key, face):
        room, side = str(face.get("room", "")), str(face.get("dir", ""))
        e = self.by_key.get(key) or {}
        other = e.get("b") if e.get("a") == room else e.get("a")
        for r, s in ((room, side), (other, BACK.get(side, ""))):
            house = self.house.get(r)
            if r in self.models and house and s in SIDES and r in house.get("house_stands", house["rooms"]):
                front = house.get("front") or {}
                if r == room and other in house["rooms"]:
                    named = "inside"
                elif not front:
                    named = ""
                elif (r, s) == (front["room"], front["dir"]):
                    named = "front"
                elif s == front["dir"]:
                    named = "front" if hangs_apart(house["model"], "front") else "side"
                else:
                    named = model_face(front["dir"], s)
                return {"file": house["model"], "face": named, "leaf": own_leaf(house["model"], named)}
        portal = e.get("portal") or {}
        if portal.get("model"):
            return {"file": portal["model"], "face": "front", "leaf": own_leaf(portal["model"], "front")}
        return None

    def has_own_door(self, key, room, space, outside):
        at, side = str(outside.get("room", "")), str(outside.get("dir", ""))
        if space in outer_crowns.crowned() or (at, side) in self.gem_doors or (at, "") in self.gem_doors:
            return True
        e = self.by_key.get(key) or {}
        portal = e.get("portal") or {}
        if outer_crowns.hangs_leaf(space, "%s:%s" % (at, side), key, portal.get("icon") != "waymark"):
            return True
        piece = model_pool.records().get(str(portal.get("entrance_piece") or "")) or {}
        file = self.models.get(str(room)) or portal.get("model") or piece.get("path")
        if file:
            return own_leaf(file, "front") or shown_door(file, "front")
        return True if portal.get("hole") or e.get("home") else None

    def asks_gate(self, key):
        return ((self.by_key.get(key) or {}).get("door") or {}).get("read") == "gate"


def own_leaf(file, face):
    """Whether model `file` carries door leaves of its own on `face` (the table's)."""
    return bool(((table().get(key_of(file)) or {}).get("faces") or {}).get(face))


def hangs_apart(file, face):
    leaves = (((table().get(key_of(file)) or {}).get("faces") or {}).get(face) or {}).get("leaves") or ()
    return str(file).startswith(PLANS) and len(leaves) > 1


def shown_door(file, face):
    return face in ((table().get(key_of(file)) or {}).get("shown") or ())


def opening(file, face):
    """The doorway the model's own leaves stand in on `face` (the table's, model units), {} where none."""
    return dict((((table().get(key_of(file)) or {}).get("faces") or {}).get(face) or {}).get("opening") or {})
