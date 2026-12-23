from __future__ import annotations

import json
import math
import os
from typing import NamedTuple

from bake.shared import keyed_table
from bake.shared.common import PROJECT

FILE = os.path.join(PROJECT, "data", "props", "gate_assembly.json")
ASSETS, MODEL = "res://assets/", ".glb"
HANDED = ("plain", "alternate", "from_gate")
CORNERS = ("outer", "all")
EPS = 1e-6


class GatePart(NamedTuple):
    file: str
    position: tuple[float, float, float]


class GateLeaf(NamedTuple):
    hinge: tuple[float, float, float]
    axis: tuple[float, float, float]
    stretch: tuple[float, float, float]


class GateJoint(NamedTuple):
    file: str
    every: int
    forward: float


class GateAssembly(NamedTuple):
    name: str
    width: float
    height: float
    wall: str
    wall_length: float
    handed: str
    joint: GateJoint | None
    tower: str | None
    corners: str
    parts: tuple[GatePart, ...]
    leaf: str
    leaf_offset: tuple[float, float, float]
    leaves: tuple[GateLeaf, ...]
    others: tuple[str, ...] = ()

    @property
    def whole(self):
        """Whether a side of its wall is whole runs only: a turned or jointed run has ends that must meet their neighbour's, so none is cut."""
        return self.handed != "plain" or self.joint is not None


def read(box, path=FILE, pieces=None):
    """Every assembly of the table, by name: {name: GateAssembly}."""
    return table_of(*_loaded(path, pieces), box)


def files(path=FILE, pieces=None):
    doc, pieces = _loaded(path, pieces)
    return laid_files({name: _parsed(name, row, pieces) for name, row in _rows(doc).items()})


def _loaded(path, pieces):
    with open(path, encoding="utf-8") as handle:
        doc = json.load(handle)
    return doc, keyed_table.load(keyed_table.path_of(keyed_table.PIECES))["pieces"] if pieces is None else pieces


def laid_files(table):
    """The files the town ring lays of the assemblies of `table`, sorted: every piece but the leaves, which the way hangs."""
    return sorted({file for a in table.values() for file in (a.wall, *a.others, a.tower, a.joint and a.joint.file, *(part.file for part in a.parts)) if file})


def table_of(doc, pieces, box):
    return {name: row_of(name, row, pieces, box) for name, row in _rows(doc).items()}


def row_of(name, row, pieces, box):
    got = _parsed(name, row, pieces)
    closing_half(got, got.wall_length, box)
    return got


def _rows(doc):
    _keys(doc, "", "the table", ("assemblies",), ("_comment",))
    rows = doc["assemblies"]
    if not isinstance(rows, dict) or not rows:
        raise ValueError("gate_assembly: assemblies names no assembly")
    return rows


def _parsed(name, row, pieces):
    if not isinstance(name, str) or not name:
        raise ValueError("gate_assembly: an assembly has no name")
    _keys(row, name, "the assembly", ("opening", "wall", "parts", "leaves"), ("joint", "tower", "corners"))
    opening = _keys(row["opening"], name, "opening", ("width", "height"))
    wall = _keys(row["wall"], name, "wall", ("piece", "length", "handed"), ("others",))
    others = wall.get("others", [])
    if not isinstance(others, list):
        raise ValueError("gate_assembly %s: wall others is no list of pieces" % name)
    leaves = _keys(row["leaves"], name, "leaves", ("piece", "offset", "left", "right"))
    parts = row["parts"]
    if not isinstance(parts, dict) or not parts:
        raise ValueError("gate_assembly %s: parts names no part" % name)
    if wall["handed"] not in HANDED:
        raise ValueError("gate_assembly %s: wall handed is none of %s" % (name, ", ".join(HANDED)))
    corners = row.get("corners", CORNERS[0])
    if corners not in CORNERS:
        raise ValueError("gate_assembly %s: corners is none of %s" % (name, ", ".join(CORNERS)))
    joint = None
    if "joint" in row:
        said = _keys(row["joint"], name, "joint", ("piece", "every", "forward"))
        every = said["every"]
        if not isinstance(every, int) or isinstance(every, bool) or every < 1:
            raise ValueError("gate_assembly %s: joint every is not a whole number over 0" % name)
        joint = GateJoint(_file(name, said["piece"], pieces), every, _distance(name, said["forward"], "joint forward"))
    tower = _file(name, _keys(row["tower"], name, "tower", ("piece",))["piece"], pieces) if "tower" in row else None
    laid = []
    for part_name, part in parts.items():
        _keys(part, name, "part " + part_name, ("piece", "position"))
        laid.append(GatePart(_file(name, part["piece"], pieces), _triple(name, part["position"], "part " + part_name)))
    hung = []
    for side in ("left", "right"):
        leaf = _keys(leaves[side], name, "leaf " + side, ("hinge", "axis", "stretch"))
        hung.append(GateLeaf(*(_triple(name, leaf[field], "leaf %s %s" % (side, field)) for field in ("hinge", "axis", "stretch"))))
    width = _length(name, opening["width"], "width")
    return GateAssembly(name, width, _length(name, opening["height"], "height"), _file(name, wall["piece"], pieces),
                        _length(name, wall["length"], "wall length"), wall["handed"], joint,
                        tower, corners, tuple(laid), _file(name, leaves["piece"], pieces), _triple(name, leaves["offset"], "leaves offset"), tuple(hung),
                        tuple(_file(name, piece, pieces) for piece in others))


def closing_half(assembly, module, box):
    """Half the gap the wall's whole runs leave round the opening: a wall cut at its sides' ends has a run's middle on the gate's, a wall of whole runs
    only a joint. It raises when no run end of that gap lies in a piece of the gate outside the opening."""
    half = math.ceil(assembly.width / 2.0 / module - EPS) * module if assembly.whole else math.ceil(assembly.width / module - EPS) * module / 2.0
    spans = []
    for part in assembly.parts:
        if part.position[1] <= EPS:
            lo, hi = box(part.file)
            spans.append((part.position[0] + float(lo[0]), part.position[0] + float(hi[0])))
    for end in (-half, half):
        if not any(lo <= end <= hi for lo, hi in spans) or abs(end) <= assembly.width / 2.0 + EPS:
            raise ValueError("gate_assembly %s: a run of its wall ends %.2f from the gate's middle, inside none of its towers" % (assembly.name, end))
    return half


def _keys(value, name, what, wanted, allowed=()):
    if not isinstance(value, dict) or any(key not in value for key in wanted) or any(key not in (*wanted, *allowed) for key in value):
        raise ValueError("gate_assembly%s: %s is not {%s}" % (" " + name if name else "", what, ", ".join(wanted + tuple(k + "?" for k in allowed if k != "_comment"))))
    return value


def _number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(float(value))


def _length(name, value, what):
    if not _number(value) or value <= 0.0:
        raise ValueError("gate_assembly %s: %s is not a length over 0" % (name, what))
    return float(value)


def _distance(name, value, what):
    if not _number(value):
        raise ValueError("gate_assembly %s: %s is not a number" % (name, what))
    return float(value)


def _triple(name, value, what):
    if not isinstance(value, list) or len(value) != 3 or not all(map(_number, value)):
        raise ValueError("gate_assembly %s: %s is not three numbers" % (name, what))
    return tuple(float(v) for v in value)


def _file(name, piece, pieces):
    path = str((pieces.get(piece) or {}).get("path") or "") if isinstance(piece, str) else ""
    if not path.startswith(ASSETS) or not path.endswith(MODEL):
        raise ValueError("gate_assembly %s: %r is no installed piece" % (name, piece))
    return path[len(ASSETS):-len(MODEL)]
