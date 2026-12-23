from __future__ import annotations

import json
import math
import os
from typing import NamedTuple

from bake.shared import keyed_table
from bake.shared.common import PROJECT

FILE = os.path.join(PROJECT, "data", "props", "gate_assembly.json")
ASSETS, MODEL = "res://assets/", ".glb"


class GatePart(NamedTuple):
    file: str
    position: tuple[float, float, float]


class GateLeaf(NamedTuple):
    hinge: tuple[float, float, float]
    axis: tuple[float, float, float]
    stretch: tuple[float, float, float]


class GateAssembly(NamedTuple):
    kit: str
    width: float
    height: float
    wall: str
    parts: tuple[GatePart, ...]
    leaf: str
    leaf_offset: tuple[float, float, float]
    leaves: tuple[GateLeaf, ...]


def read(path=FILE, pieces=None):
    with open(path, encoding="utf-8") as handle:
        doc = json.load(handle)
    return assembly_of(doc, keyed_table.load(keyed_table.path_of(keyed_table.PIECES))["pieces"] if pieces is None else pieces)


def assembly_of(doc, pieces):
    _keys(doc, "the gate", ("kit", "opening", "wall", "parts", "leaves"), ("_comment",))
    opening = _keys(doc["opening"], "opening", ("width", "height"))
    wall = _keys(doc["wall"], "wall", ("piece",))
    leaves = _keys(doc["leaves"], "leaves", ("piece", "offset", "left", "right"))
    parts = doc["parts"]
    if not isinstance(parts, dict) or not parts:
        raise ValueError("gate_assembly: parts names no part")
    laid = []
    for name, part in parts.items():
        _keys(part, "part " + name, ("piece", "position"))
        laid.append(GatePart(_file(part["piece"], pieces), _triple(part["position"], "part " + name)))
    hung = []
    for name in ("left", "right"):
        leaf = _keys(leaves[name], "leaf " + name, ("hinge", "axis", "stretch"))
        hung.append(GateLeaf(*(_triple(leaf[field], "leaf %s %s" % (name, field)) for field in ("hinge", "axis", "stretch"))))
    if not isinstance(doc["kit"], str) or not doc["kit"]:
        raise ValueError("gate_assembly: kit is no name")
    return GateAssembly(doc["kit"], _length(opening["width"], "width"), _length(opening["height"], "height"), _file(wall["piece"], pieces),
                        tuple(laid), _file(leaves["piece"], pieces), _triple(leaves["offset"], "leaves offset"), tuple(hung))


def _keys(value, what, wanted, allowed=()):
    if not isinstance(value, dict) or any(key not in value for key in wanted) or any(key not in (*wanted, *allowed) for key in value):
        raise ValueError("gate_assembly: %s is not {%s}" % (what, ", ".join(wanted)))
    return value


def _number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(float(value))


def _length(value, what):
    if not _number(value) or value <= 0.0:
        raise ValueError("gate_assembly: %s is not a length over 0" % what)
    return float(value)


def _triple(value, what):
    if not isinstance(value, list) or len(value) != 3 or not all(map(_number, value)):
        raise ValueError("gate_assembly: %s is not three numbers" % what)
    return tuple(float(v) for v in value)


def _file(name, pieces):
    path = str((pieces.get(name) or {}).get("path") or "")
    if not path.startswith(ASSETS) or not path.endswith(MODEL):
        raise ValueError("gate_assembly: %r is no installed piece" % (name,))
    return path[len(ASSETS):-len(MODEL)]
