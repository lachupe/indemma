from __future__ import annotations

import math

EPS = 1e-9
ROUND = 6


def area(poly: list) -> float:
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(poly, poly[1:] + poly[:1])) / 2


def ccw(poly: list) -> list:
    return list(poly) if area(poly) >= 0 else list(reversed(poly))


def clip(poly: list, a: float, b: float, c: float) -> list:
    out = []
    for p, q in zip(poly, poly[1:] + poly[:1]):
        fp, fq = a * p[0] + b * p[1] + c, a * q[0] + b * q[1] + c
        if fp <= EPS:
            out.append(p)
        if (fp < -EPS and fq > EPS) or (fp > EPS and fq < -EPS):
            t = fp / (fp - fq)
            out.append((p[0] + t * (q[0] - p[0]), p[1] + t * (q[1] - p[1])))
    return _unique(out)


def _unique(poly: list) -> list:
    out = []
    for p in poly:
        if not out or abs(p[0] - out[-1][0]) > 1e-7 or abs(p[1] - out[-1][1]) > 1e-7:
            out.append(p)
    while len(out) > 1 and abs(out[0][0] - out[-1][0]) <= 1e-7 and abs(out[0][1] - out[-1][1]) <= 1e-7:
        out.pop()
    return out


def rect(x0: float, x1: float, z0: float, z1: float) -> list:
    return [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]


def at(plane: tuple, x: float, z: float) -> float:
    return plane[0] + plane[1] * x + plane[2] * z


def lowest(poly: list, plane: tuple, others: list) -> list:
    out = list(poly)
    for o in others:
        out = clip(out, plane[1] - o[1], plane[2] - o[2], plane[0] - o[0])
        if len(out) < 3:
            return []
    return out if abs(area(out)) > 1e-9 else []


def intersect(p: list, q: list) -> list:
    out = ccw(p)
    q = ccw(q)
    for a, b in zip(q, q[1:] + q[:1]):
        ex, ez = b[0] - a[0], b[1] - a[1]
        out = clip(out, ez, -ex, ex * a[1] - ez * a[0])
        if len(out) < 3:
            return []
    return out


def contains(poly: list, x: float, z: float, slack: float = 0.0) -> bool:
    poly = ccw(poly)
    for a, b in zip(poly, poly[1:] + poly[:1]):
        ex, ez = b[0] - a[0], b[1] - a[1]
        if ex * (z - a[1]) - ez * (x - a[0]) < -slack * math.hypot(ex, ez):
            return False
    return True


def column(poly: list, floor: tuple, roofs: list) -> tuple[list, list]:
    poly = ccw(poly)
    spaces = []
    for a, b in zip(poly, poly[1:] + poly[:1]):
        ex, ez = b[0] - a[0], b[1] - a[1]
        spaces.append((ez, 0.0, -ex, ez * a[0] - ex * a[1]))
    spaces.append((floor[1], -1.0, floor[2], -floor[0]))
    spaces += [(-r[1], 1.0, -r[2], r[0]) for r in roofs]
    xs, zs = [p[0] for p in poly], [p[1] for p in poly]
    ys = [at(pl, x, z) for pl in [floor] + roofs for x, z in poly]
    return solid(spaces, (min(xs), min(ys) - 1.0, min(zs), max(xs), max(ys) + 1.0, max(zs)))


def bridge(top: list, foot: list, open_sides: tuple = (), lid: bool = True, base: bool = True) -> tuple[list, list]:
    count = len(top)
    faces = ([list(top)] if lid else []) + ([list(foot)] if base else [])
    faces += [[top[i], top[(i + 1) % count], foot[(i + 1) % count], foot[i]] for i in range(count) if i not in open_sides]
    return _index(faces)


def solid(spaces: list, box: tuple) -> tuple[list, list]:
    x0, y0, z0, x1, y1, z1 = box
    c = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    faces = [[c[0], c[1], c[3], c[2]], [c[4], c[6], c[7], c[5]], [c[0], c[4], c[5], c[1]],
             [c[2], c[3], c[7], c[6]], [c[0], c[2], c[6], c[4]], [c[1], c[5], c[7], c[3]]]
    for n in spaces:
        faces = _cut(faces, n)
        if not faces:
            return [], []
    return _index(faces)


def cut(points: list, faces: list, spaces: list) -> tuple[list, list]:
    """What is left of a closed shape on the near side of every plane (x, y, z, distance)."""
    left = [[tuple(points[at]) for at in face] for face in faces]
    for n in spaces:
        left = _cut(left, n)
        if not left:
            return [], []
    return _index(left)


def _cut(faces: list, n: tuple) -> list:
    out, cap, flat = [], [], False
    for face in faces:
        flat = flat or all(abs(_side(n, p)) <= EPS for p in face)
        kept = []
        for p, q in zip(face, face[1:] + face[:1]):
            fp, fq = _side(n, p), _side(n, q)
            if fp <= EPS:
                kept.append(p)
                if abs(fp) <= EPS:
                    cap.append(p)
            if (fp < -EPS and fq > EPS) or (fp > EPS and fq < -EPS):
                t = fp / (fp - fq)
                r = tuple(p[i] + t * (q[i] - p[i]) for i in range(3))
                kept.append(r)
                cap.append(r)
        kept = _unique3(kept)
        if len(kept) >= 3:
            out.append(kept)
    cap = _unique3(_order(cap, n))
    if len(cap) >= 3 and not flat:
        out.append(cap)
    return out


def _side(n: tuple, p: tuple) -> float:
    return n[0] * p[0] + n[1] * p[1] + n[2] * p[2] - n[3]


def _unique3(points: list) -> list:
    out = []
    for p in points:
        if all(max(abs(p[i] - o[i]) for i in range(3)) > 1e-7 for o in out):
            out.append(p)
    return out


def _order(points: list, n: tuple) -> list:
    points = _unique3(points)
    if len(points) < 3:
        return points
    cx, cy, cz = (sum(p[i] for p in points) / len(points) for i in range(3))
    u = _norm(n[:3])
    ref = (1.0, 0.0, 0.0) if abs(u[0]) < 0.9 else (0.0, 1.0, 0.0)
    e1 = _norm(_cross(u, ref))
    e2 = _cross(u, e1)
    return sorted(points, key=lambda p: math.atan2(_dot(e2, (p[0] - cx, p[1] - cy, p[2] - cz)),
                                                   _dot(e1, (p[0] - cx, p[1] - cy, p[2] - cz))))


def _cross(a, b):
    return a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]


def _dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def _norm(a):
    s = math.sqrt(_dot(a, a))
    return a[0] / s, a[1] / s, a[2] / s


def _index(faces: list) -> tuple[list, list]:
    points: list = []
    keys: dict = {}
    out = []
    for face in faces:
        idx = []
        for p in face:
            k = tuple(round(v, ROUND) for v in p)
            if k not in keys:
                keys[k] = len(points)
                points.append(list(k))
            if keys[k] not in idx:
                idx.append(keys[k])
        if len(idx) >= 3:
            out.append(idx)
    centre = [sum(p[i] for p in points) / len(points) for i in range(3)]
    for i, idx in enumerate(out):
        nx, ny, nz = _newell([points[j] for j in idx])
        fc = [sum(points[j][k] for j in idx) / len(idx) for k in range(3)]
        if nx * (fc[0] - centre[0]) + ny * (fc[1] - centre[1]) + nz * (fc[2] - centre[2]) < 0:
            out[i] = list(reversed(idx))
    return points, out


def _newell(face: list):
    n = [0.0, 0.0, 0.0]
    for p, q in zip(face, face[1:] + face[:1]):
        n[0] += (p[1] - q[1]) * (p[2] + q[2])
        n[1] += (p[2] - q[2]) * (p[0] + q[0])
        n[2] += (p[0] - q[0]) * (p[1] + q[1])
    return n


def bounds(points: list) -> tuple[list, list]:
    return [min(p[i] for p in points) for i in range(3)], [max(p[i] for p in points) for i in range(3)]


def plan(points: list) -> list:
    pts = sorted({(p[0], p[2]) for p in points})
    if len(pts) < 3:
        return pts
    lower, upper = [], []
    for p in pts:
        while len(lower) >= 2 and _turn(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    for p in reversed(pts):
        while len(upper) >= 2 and _turn(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def _turn(o, a, b) -> float:
    return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])


def section(points: list, faces: list, x: float, z: float, slack: float = 0.0) -> tuple[float, float] | None:
    ys = []
    for idx in faces:
        face = [points[i] for i in idx]
        nx, ny, nz = _newell(face)
        if abs(ny) < 1e-9 * max(1.0, math.sqrt(nx * nx + ny * ny + nz * nz)):
            continue
        if not contains([(p[0], p[2]) for p in face], x, z, slack):
            continue
        p = face[0]
        ys.append(p[1] - (nx * (x - p[0]) + nz * (z - p[2])) / ny)
    return (min(ys), max(ys)) if ys else None
