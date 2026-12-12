"""Godot's Vector2/Vector3 maths in float32 (real_t), as the ground ways' GDScript ran it: every component is a float32 value held in a
Python float, every operation rounded back to float32 as the engine's float arithmetic does (one rounding of an exact double result)."""
from __future__ import annotations

import math
import struct

_PACK = struct.Struct("<f")


def r(value):
    value = float(value)
    if math.isnan(value) or math.isinf(value):
        return value
    try:
        return _PACK.unpack(_PACK.pack(value))[0]
    except OverflowError:
        return math.copysign(math.inf, value)


def v3(x, y, z):
    return r(x), r(y), r(z)


def v2(x, y):
    return r(x), r(y)


def add(a, b):
    return tuple(r(p + q) for p, q in zip(a, b))


def sub(a, b):
    return tuple(r(p - q) for p, q in zip(a, b))


def mul(a, scalar):
    s = r(scalar)
    return tuple(r(p * s) for p in a)


def div(a, scalar):
    s = r(scalar)
    return tuple(r(p / s) for p in a)


def neg(a):
    return tuple(-p for p in a)


def lerp(a, b, weight):
    w = r(weight)
    return tuple(r(p + r(r(q - p) * w)) for p, q in zip(a, b))


def dot(a, b):
    total = 0.0
    for p, q in zip(a, b):
        total = r(total + r(p * q))
    return total


def length(a):
    return r(math.sqrt(dot(a, a)))


def distance(a, b):
    return length(sub(a, b))


def normalized(a):
    size = dot(a, a)
    if size == 0.0:
        return tuple(a)
    size = r(math.sqrt(size))
    return tuple(r(p / size) for p in a)


def with_y(a, y):
    return a[0], r(y), a[2]


def rect(values):
    return tuple(r(v) for v in values)


def center(rect2):
    return r(rect2[0] + r(rect2[2] * 0.5)), r(rect2[1] + r(rect2[3] * 0.5))


def end(rect2):
    return r(rect2[0] + rect2[2]), r(rect2[1] + rect2[3])


def has_point(rect2, point):
    ex, ey = end(rect2)
    return rect2[0] <= point[0] < ex and rect2[1] <= point[1] < ey


def grow(rect2, by):
    b = r(by)
    return r(rect2[0] - b), r(rect2[1] - b), r(rect2[2] + r(b * 2.0)), r(rect2[3] + r(b * 2.0))


def merge(a, b):
    ax, ay = end(a)
    bx, by = end(b)
    left, top = min(a[0], b[0]), min(a[1], b[1])
    right, bottom = max(ax, bx), max(ay, by)
    return left, top, r(right - left), r(bottom - top)


def intersects(a, b):
    ax, ay = end(a)
    bx, by = end(b)
    return not (a[0] >= bx or ax <= b[0] or a[1] >= by or ay <= b[1])
