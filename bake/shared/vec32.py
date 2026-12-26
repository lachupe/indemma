"""Godot's Vector2/Vector3 maths in float32 (real_t), as the ground ways' GDScript ran it: every component is a float32 value held in a
Python float, every operation rounded back to float32 as the engine's float arithmetic does (one rounding of an exact double result);
and Math::round (std::round: half away from zero, exact) and Math::snapped on doubles, as GDScript's round() and snappedf() run."""
from __future__ import annotations

import math
import struct

_PACK = struct.Struct("<f")
_TO, _FROM = _PACK.pack, _PACK.unpack


def r(value):
    try:
        rounded = _FROM(_TO(value))[0]
    except OverflowError:
        return math.copysign(math.inf, value)
    return rounded if rounded == rounded else float(value)


def roundf(x):
    if math.isnan(x) or math.isinf(x):
        return x
    size = abs(x)
    whole = math.floor(size)
    return math.copysign(float(whole + 1 if size - whole >= 0.5 else whole), x)


def roundi(x):
    return int(roundf(x))


def snappedf(value, step):
    return math.floor(value / step + 0.5) * step if step != 0 else value


def v3(x, y, z):
    return r(x), r(y), r(z)


def v2(x, y):
    return r(x), r(y)


def add(a, b):
    if len(a) == 3:
        return r(a[0] + b[0]), r(a[1] + b[1]), r(a[2] + b[2])
    if len(a) == 2:
        return r(a[0] + b[0]), r(a[1] + b[1])
    return tuple(r(p + q) for p, q in zip(a, b, strict=True))


def sub(a, b):
    if len(a) == 3:
        return r(a[0] - b[0]), r(a[1] - b[1]), r(a[2] - b[2])
    if len(a) == 2:
        return r(a[0] - b[0]), r(a[1] - b[1])
    return tuple(r(p - q) for p, q in zip(a, b, strict=True))


def mul(a, scalar):
    s = r(scalar)
    if len(a) == 3:
        return r(a[0] * s), r(a[1] * s), r(a[2] * s)
    if len(a) == 2:
        return r(a[0] * s), r(a[1] * s)
    return tuple(r(p * s) for p in a)


def div(a, scalar):
    s = r(scalar)
    if len(a) == 3:
        return r(a[0] / s), r(a[1] / s), r(a[2] / s)
    if len(a) == 2:
        return r(a[0] / s), r(a[1] / s)
    return tuple(r(p / s) for p in a)


def neg(a):
    return tuple(-p for p in a)


def lerp(a, b, weight):
    w = r(weight)
    return tuple(r(p + r(r(q - p) * w)) for p, q in zip(a, b))


def dot(a, b):
    products = [r(p * q) for p, q in zip(a, b)]
    total = products[0]
    for product in products[1:]:
        total = r(total + product)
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


def expand(rect2, point):
    ex, ey = end(rect2)
    left, top = min(rect2[0], point[0]), min(rect2[1], point[1])
    right, bottom = max(ex, point[0]), max(ey, point[1])
    return left, top, r(right - left), r(bottom - top)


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


_LIBM = []


def _libm():
    if not _LIBM:
        import ctypes
        import ctypes.util
        lib = ctypes.CDLL(ctypes.util.find_library("m") or "libm.so.6")
        for name in ("cosf", "sinf"):
            getattr(lib, name).restype = ctypes.c_float
            getattr(lib, name).argtypes = (ctypes.c_float,)
        _LIBM.append(lib)
    return _LIBM[0]


def cosf(value):
    return float(_libm().cosf(r(value)))


def sinf(value):
    return float(_libm().sinf(r(value)))


def deg_to_rad(degrees):
    return degrees * (math.pi / 180.0)


IDENTITY = (1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0)


def _row(basis, i):
    return basis[i], basis[3 + i], basis[6 + i]


def _from_rows(rows):
    return tuple(rows[i][j] for j in range(3) for i in range(3))


def basis_scale(scale):
    x, y, z = (r(v) for v in scale)
    return x, 0.0, 0.0, 0.0, y, 0.0, 0.0, 0.0, z


def basis_axis_angle(axis, angle):
    ax, ay, az = (r(v) for v in axis)
    sx, sy, sz = r(ax * ax), r(ay * ay), r(az * az)
    cosine = cosf(angle)
    rows = [[0.0] * 3 for _ in range(3)]
    rows[0][0] = r(sx + r(cosine * r(1.0 - sx)))
    rows[1][1] = r(sy + r(cosine * r(1.0 - sy)))
    rows[2][2] = r(sz + r(cosine * r(1.0 - sz)))
    sine = sinf(angle)
    t = r(1.0 - cosine)
    xyzt, zyxs = r(r(ax * ay) * t), r(az * sine)
    rows[0][1], rows[1][0] = r(xyzt - zyxs), r(xyzt + zyxs)
    xyzt, zyxs = r(r(ax * az) * t), r(ay * sine)
    rows[0][2], rows[2][0] = r(xyzt + zyxs), r(xyzt - zyxs)
    xyzt, zyxs = r(r(ay * az) * t), r(ax * sine)
    rows[1][2], rows[2][1] = r(xyzt - zyxs), r(xyzt + zyxs)
    return _from_rows(rows)


def basis_xform(basis, vector):
    return tuple(dot(_row(basis, i), vector) for i in range(3))


def basis_mul(a, b):
    rows = [[0.0] * 3 for _ in range(3)]
    for i in range(3):
        left = _row(a, i)
        for j in range(3):
            column = b[3 * j:3 * j + 3]
            rows[i][j] = r(r(r(column[0] * left[0]) + r(column[1] * left[1])) + r(column[2] * left[2]))
    return _from_rows(rows)


def basis_inverse(basis):
    m = [_row(basis, i) for i in range(3)]

    def cofac(r1, c1, r2, c2):
        return r(r(m[r1][c1] * m[r2][c2]) - r(m[r1][c2] * m[r2][c1]))

    co = (cofac(1, 1, 2, 2), cofac(1, 2, 2, 0), cofac(1, 0, 2, 1))
    det = r(r(r(m[0][0] * co[0]) + r(m[0][1] * co[1])) + r(m[0][2] * co[2]))
    s = r(1.0 / det)
    rows = [[r(co[0] * s), r(cofac(0, 2, 2, 1) * s), r(cofac(0, 1, 1, 2) * s)],
            [r(co[1] * s), r(cofac(0, 0, 2, 2) * s), r(cofac(0, 2, 1, 0) * s)],
            [r(co[2] * s), r(cofac(0, 1, 2, 0) * s), r(cofac(0, 0, 1, 1) * s)]]
    return _from_rows(rows)


def transform(basis, origin):
    return tuple(basis) + tuple(r(v) for v in origin)


def transform_basis(t):
    return t[:9]


def transform_origin(t):
    return t[9:]


def transform_xform(t, vector):
    return add(basis_xform(t[:9], vector), t[9:])


def transform_mul(a, b):
    return basis_mul(a[:9], b[:9]) + transform_xform(a, b[9:])


def transform_affine_inverse(t):
    inverse = basis_inverse(t[:9])
    return inverse + basis_xform(inverse, neg(t[9:]))
