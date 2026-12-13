"""Godot 4.7.2's scalar and vector maths as GDScript runs it, over the value model of godot_values: int maths as GDScript's (division
toward zero, posmod, round half away from zero), Vector2/Vector3/Rect2/Basis/Transform3D in float32 (each step rounded, bake/ways/vec32.py),
and the text str() gives a value. A GDScript `float` is a double: a component read out of a vector is a double from there on."""
from __future__ import annotations

import functools
import math

from bake.layout_py.godot_values import Basis, Rect2, Transform3D, Vector2, Vector2i, Vector3, Vector3i
from bake.shared import vec32

r = vec32.r
CMP_EPSILON = 0.00001
INF = math.inf

ZERO2 = Vector2(0.0, 0.0)
ONE2 = Vector2(1.0, 1.0)
INF2 = Vector2(INF, INF)
ZERO3 = Vector3(0.0, 0.0, 0.0)
INF3 = Vector3(INF, INF, INF)
UP = Vector3(0.0, 1.0, 0.0)
ZERO3I = Vector3i(0, 0, 0)
ONE3I = Vector3i(1, 1, 1)
MAX3I = Vector3i(2147483647, 2147483647, 2147483647)
IDENTITY_BASIS = Basis(*vec32.IDENTITY)
IDENTITY = Transform3D(*vec32.IDENTITY, 0.0, 0.0, 0.0)


def idiv(a, b):
    q = abs(a) // abs(b)
    return q if (a >= 0) == (b >= 0) else -q


def posmod(a, b):
    value = a % b
    if value != 0 and (value < 0) != (b < 0):
        value += b
    return value


def roundf(x):
    if math.isnan(x) or math.isinf(x):
        return x
    return float(math.floor(x + 0.5)) if x >= 0 else -float(math.floor(-x + 0.5))


def roundi(x):
    return int(roundf(x))


def floori(x):
    return int(math.floor(x))


def ceili(x):
    return int(math.ceil(x))


def clampf(value, low, high):
    return low if value < low else high if value > high else value


def clampi(value, low, high):
    return low if value < low else high if value > high else value


def minf(a, b):
    return a if a < b else b


def maxf(a, b):
    return a if a > b else b


def is_equal_approx(a, b, epsilon=CMP_EPSILON):
    if a == b:
        return True
    tolerance = epsilon * abs(a)
    if tolerance < epsilon:
        tolerance = epsilon
    return abs(a - b) < tolerance


def is_equal_approx32(a, b):
    if a == b:
        return True
    tolerance = r(r(CMP_EPSILON) * abs(a))
    if tolerance < r(CMP_EPSILON):
        tolerance = r(CMP_EPSILON)
    return abs(r(a - b)) < tolerance


def is_zero_approx32(a):
    return abs(a) < r(CMP_EPSILON)


def sorted_by(items, before):
    def cmp(a, b):
        if before(a, b):
            return -1
        if before(b, a):
            return 1
        return 0
    return sorted(items, key=functools.cmp_to_key(cmp))


def v2(x, y):
    return Vector2(r(x), r(y))


def v3(x, y, z):
    return Vector3(r(x), r(y), r(z))


def v2_of(cell):
    return Vector2(float(cell[0]), float(cell[1]))


def v3_of(cell):
    return Vector3(float(cell[0]), float(cell[1]), float(cell[2]))


def add2(a, b):
    return Vector2(r(a[0] + b[0]), r(a[1] + b[1]))


def sub2(a, b):
    return Vector2(r(a[0] - b[0]), r(a[1] - b[1]))


def mul2(a, s):
    s = r(s)
    return Vector2(r(a[0] * s), r(a[1] * s))


def div2(a, s):
    s = r(s)
    return Vector2(r(a[0] / s), r(a[1] / s))


def mulv2(a, b):
    return Vector2(r(a[0] * b[0]), r(a[1] * b[1]))


def neg2(a):
    return Vector2(-a[0], -a[1])


def equal_approx2(a, b):
    return is_equal_approx32(a[0], b[0]) and is_equal_approx32(a[1], b[1])


def zero_approx2(a):
    return is_zero_approx32(a[0]) and is_zero_approx32(a[1])


def length2(a):
    return r(math.sqrt(r(r(a[0] * a[0]) + r(a[1] * a[1]))))


def add3(a, b):
    return Vector3(r(a[0] + b[0]), r(a[1] + b[1]), r(a[2] + b[2]))


def sub3(a, b):
    return Vector3(r(a[0] - b[0]), r(a[1] - b[1]), r(a[2] - b[2]))


def mul3(a, s):
    s = r(s)
    return Vector3(r(a[0] * s), r(a[1] * s), r(a[2] * s))


def dot3(a, b):
    return vec32.dot(a, b)


def equal_approx3(a, b):
    return all(is_equal_approx32(p, q) for p, q in zip(a, b))


def add3i(a, b):
    return Vector3i(a[0] + b[0], a[1] + b[1], a[2] + b[2])


def sub3i(a, b):
    return Vector3i(a[0] - b[0], a[1] - b[1], a[2] - b[2])


def mul3i(a, k):
    return Vector3i(a[0] * k, a[1] * k, a[2] * k)


def div3i(a, k):
    return Vector3i(idiv(a[0], k), idiv(a[1], k), idiv(a[2], k))


def neg3i(a):
    return Vector3i(-a[0], -a[1], -a[2])


def min3i(a, b):
    return Vector3i(min(a[0], b[0]), min(a[1], b[1]), min(a[2], b[2]))


def max3i(a, b):
    return Vector3i(max(a[0], b[0]), max(a[1], b[1]), max(a[2], b[2]))


def min2i(a, b):
    return Vector2i(min(a[0], b[0]), min(a[1], b[1]))


def max2i(a, b):
    return Vector2i(max(a[0], b[0]), max(a[1], b[1]))


def distance_squared3i(a, b):
    return (a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2 + (a[2] - b[2]) ** 2


def rect2(position, size):
    return Rect2(r(position[0]), r(position[1]), r(size[0]), r(size[1]))


def rect_end(rect):
    return Vector2(r(rect.x + rect.w), r(rect.y + rect.h))


def rect_position(rect):
    return Vector2(rect.x, rect.y)


def rect_size(rect):
    return Vector2(rect.w, rect.h)


def rect_center(rect):
    return Vector2(*vec32.center(rect))


def rect_grow(rect, by):
    return Rect2(*vec32.grow(rect, by))


def rect_intersects(a, b):
    return vec32.intersects(a, b)


def rect_has_point(rect, point):
    if point[0] < rect.x or point[1] < rect.y:
        return False
    end = rect_end(rect)
    return point[0] < end[0] and point[1] < end[1]


def rect_merge(a, b):
    return Rect2(*vec32.merge(a, b))


def rect_intersection(a, b):
    if not rect_intersects(a, b):
        return Rect2(0.0, 0.0, 0.0, 0.0)
    a_end, b_end = rect_end(a), rect_end(b)
    x, y = max(a.x, b.x), max(a.y, b.y)
    return Rect2(x, y, r(min(a_end[0], b_end[0]) - x), r(min(a_end[1], b_end[1]) - y))


def rect_area(rect):
    return r(rect.w * rect.h)


def basis_scale(scale):
    return Basis(*vec32.basis_scale(scale))


def basis_axis_angle(axis, angle):
    return Basis(*vec32.basis_axis_angle(axis, angle))


def basis_mul(a, b):
    return Basis(*vec32.basis_mul(a, b))


def basis_xform(basis, vector):
    return Vector3(*vec32.basis_xform(basis, vector))


def basis_get_scale(basis):
    rows = [(basis[i], basis[3 + i], basis[6 + i]) for i in range(3)]
    columns = [vec32.length((rows[0][j], rows[1][j], rows[2][j])) for j in range(3)]
    det = basis_determinant(rows)
    sign = 1.0 if det > 0 else -1.0 if det < 0 else 0.0
    return Vector3(*(r(c * sign) for c in columns))


def basis_determinant(rows):
    m = rows
    a = r(m[0][0] * r(r(m[1][1] * m[2][2]) - r(m[2][1] * m[1][2])))
    b = r(m[1][0] * r(r(m[0][1] * m[2][2]) - r(m[2][1] * m[0][2])))
    c = r(m[2][0] * r(r(m[0][1] * m[1][2]) - r(m[1][1] * m[0][2])))
    return r(r(a - b) + c)


def transform(basis, origin):
    return Transform3D(*basis, r(origin[0]), r(origin[1]), r(origin[2]))


def transform_basis(t):
    return Basis(*t[:9])


def transform_origin(t):
    return Vector3(*t[9:])


def transform_mul(a, b):
    return Transform3D(*vec32.transform_mul(a, b))


def transform_xform(t, vector):
    return Vector3(*vec32.transform_xform(t, vector))


def transform_affine_inverse(t):
    return Transform3D(*vec32.transform_affine_inverse(t))


def deg_to_rad(degrees):
    return vec32.deg_to_rad(degrees)


def text(value):
    if isinstance(value, bool):
        return "true" if value else "false"
    if value is None:
        return "<null>"
    if isinstance(value, (Vector3i, Vector2i)):
        return "(" + ", ".join(str(v) for v in value) + ")"
    if isinstance(value, (Vector2, Vector3)):
        return "(" + ", ".join(real_text(v) for v in value) + ")"
    if isinstance(value, float):
        return real_text(value)
    if isinstance(value, list):
        return "[" + ", ".join(quoted(v) for v in value) + "]"
    return str(value)


def quoted(value):
    if isinstance(value, str):
        return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'
    return text(value)


def real_text(value):
    if math.isnan(value):
        return "nan"
    if math.isinf(value):
        return "inf" if value > 0 else "-inf"
    if value == int(value) and abs(value) < 1e15:
        return ("%d.0" % int(value)) if value != 0 or math.copysign(1.0, value) > 0 else "-0.0"
    return "%.14g" % value
