"""The shape of a way up or down for the Python way rules: data/props/way_shapes.json read once, and the geometry of
WayShape (src/shared/map/way_shape.gd) the rules need, as Godot computes it: a Vector2, Vector3 or Rect2 is a tuple of
single-precision numbers, a rectangle (x, y, width, depth). No number of a shape is written here: the table holds them all."""
from __future__ import annotations

import ctypes
import ctypes.util
import json
import math
import os
import struct

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TABLE = "data/props/way_shapes.json"

_single = struct.Struct("<f")
_libm = ctypes.CDLL(ctypes.util.find_library("m"))
_libm.sinf.restype = _libm.cosf.restype = ctypes.c_float
_libm.sinf.argtypes = _libm.cosf.argtypes = [ctypes.c_float]
_held = {}


def single(value):
    """`value` as a Godot Vector's component holds it."""
    return _single.unpack(_single.pack(value))[0]


def read(path=None):
    """The table of `path` (the project's own without one), read once a path."""
    path = path or os.path.join(ROOT, TABLE)
    if path not in _held:
        with open(path, encoding="utf-8") as handle:
            _held[path] = json.load(handle)
    return _held[path]


def number(name, table=None):
    return float((table or read())["numbers"][name])


def vector2(pair):
    return (single(float(pair[0])), single(float(pair[1])))


def rect(four):
    return tuple(single(float(value)) for value in four)


def arrow_only(anchor):
    return str(anchor.get("facing_way", "")) == "arrow"


def size_of(anchor, table=None):
    size = anchor.get("size", [])
    if len(size) == 2:
        return vector2(size)
    sizes = (table or read())["sizes"]
    return vector2(sizes.get(str(anchor.get("way", "stairs")), sizes["stairs"]))


def whole(size):
    return (single(-size[0] / 2.0), single(-size[1] / 2.0), size[0], size[1])


def footprint(anchor, table=None):
    return whole(size_of(anchor, table))


def hole(anchor, table=None):
    table = table or read()
    size = size_of(anchor, table)
    back = size[1] / 2.0
    row = table["holes"].get(str(anchor.get("way", "")))
    cut = row["cut"] if row else "whole"
    if cut == "back":
        return rect((row["x"], back - row["from_back"], row["width"], row["depth"]))
    if cut == "sides":
        return rect((-size[0] / 2.0 + row["side"], back - row["from_back"], size[0] - row["side"] * 2.0, row["depth"]))
    if cut == "middle":
        rim = number("hole_rim", table)
        return whole(vector2((min(size[0] - rim, row["most"]), min(size[1] - rim, row["most"]))))
    if cut == "rect":
        return rect(row["rect"])
    if cut == "front":
        return rect((-size[0] / 2.0, -back + row["front"], size[0], size[1] - row["front"]))
    if cut == "none":
        return rect((0.0, 0.0, 0.0, 0.0))
    return whole(size)


def mouth(anchor, table=None):
    return (0.0, 0.0, single(-size_of(anchor, table)[1] / 2.0 - number("mouth", table)))


def point(anchor):
    at = anchor.get("at", [0.0, 0.0])
    return (single(float(at[0])), single(float(at[2])) if len(at) > 2 else 0.0, single(-float(at[1])))


def exit_turn(direction, anchor, table=None):
    facing = float((table or read())["exits"][direction]["facing"])
    return math.radians(facing - float(anchor.get("facing", facing)))


def turned(turn, local):
    """`local` turned about the upright axis by `turn`, as Basis(Vector3.UP, turn) * local."""
    angle = single(turn)
    cosine = float(_libm.cosf(angle))
    sine = float(_libm.sinf(angle))
    x, y, z = local
    return (single(single(single(cosine * x) + single(0.0 * y)) + single(sine * z)), y,
            single(single(single(-sine * x) + single(0.0 * y)) + single(cosine * z)))


def add(a, b):
    return tuple(single(p + q) for p, q in zip(a, b))


def in_room(direction, anchor, local, table=None):
    return add(point(anchor), turned(exit_turn(direction, anchor, table), local))


def turned_rect(offsets, pivot, turn):
    x, y, width, depth = offsets
    end = (single(x + width), single(y + depth))
    low = size = None
    for corner in ((x, y), (end[0], y), end, (x, end[1])):
        at = add(pivot, turned(turn, (corner[0], 0.0, corner[1])))
        flat = (at[0], at[2])
        if low is None:
            low, size = flat, (0.0, 0.0)
            continue
        high = (single(low[0] + size[0]), single(low[1] + size[1]))
        low = (min(low[0], flat[0]), min(low[1], flat[1]))
        high = (max(high[0], flat[0]), max(high[1], flat[1]))
        size = (single(high[0] - low[0]), single(high[1] - low[1]))
    return (low[0], low[1], size[0], size[1])


def stairwell_rect(direction, anchor, table=None):
    table = table or read()
    reach = footprint(anchor, table) if "way" in anchor else rect(table["stairwell"][direction])
    return turned_rect(reach, point(anchor), exit_turn(direction, anchor, table))
