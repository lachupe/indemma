"""The meshes of carved rock (carved.py): thinned, cut along a height, joined to the plain walls, and looked at from inside for holes."""
from __future__ import annotations

import ctypes
import itertools

import numpy as np

from bake.cave_shell import mesh, ways, worn
from bake.cave_shell.distinct import distinct
from bake.shared import native

ERROR = 0.1               # units the thinned surface may leave the fine one
LONGEST = 4.0             # units of its longest side
TONE_COST = 0.08          # units of error a whole step of shade counts as
SKIRT = 0.7               # units back into the rock of the strip along a seam's edges
RAYS = 128
BEHIND = 2.0              # units ahead past a triangle's back within which rock still stops the eye
EYE = 1.7
EYES_APART, MENDS = 4.0, 3
RAYS_AT_ONCE = 64
CUT_CLEAR = 1.5           # units off the cut of a hidden way's patch within which no plain rock is put back
WALK_STEP, WALK_HIGH = 1.5, (0.6, 1.2, 2.0)     # units between the points of a way, and over the ground, at which it is looked along
WALK_SLACK, WALK_ROOF = 0.2, 0.5     # units over a look and under it between which a plain roof that hangs there bars the way already
WALK_STEEP = 2.0          # units up a unit along over which a way's line meets a cliff nobody walks
WALK_STOPS = ("walls", "walls_high", "ceiling", "dark", "rim", "cap")
WAYS_SEEN = tuple((np.cross(ahead, up), np.array(up), np.array(ahead)) for ahead, up in (
    ((1.0, 0, 0), (0, 1.0, 0)), ((-1.0, 0, 0), (0, 1.0, 0)), ((0, 0, 1.0), (0, 1.0, 0)), ((0, 0, -1.0), (0, 1.0, 0)), ((0, 1.0, 0), (1.0, 0, 0)), ((0, -1.0, 0), (1.0, 0, 0))))


def kernel():
    lib = native.library("carved_rock")
    if lib is None:
        raise RuntimeError("the carved rock needs a C compiler: %s" % native.kernel_status("carved_rock")["why"])
    p, i64, f64 = ctypes.c_void_p, ctypes.c_int64, ctypes.c_double
    lib.thin_mesh.argtypes = [i64, p, p, p, i64, p, f64, f64, f64]
    lib.thin_mesh.restype = i64
    lib.carved_form.argtypes = [i64, p, p, p, p, p, p]
    lib.carved_form.restype = None
    lib.carved_noise.argtypes = [i64, p, i64, p]
    lib.carved_noise.restype = None
    lib.true_distance.argtypes = [i64, i64, i64, p]
    lib.true_distance.restype = i64
    lib.seen_from.argtypes = [i64, p, p, i64, f64, p, p, p]
    lib.seen_from.restype = i64
    return lib


def facing(v, tri, eye):
    """`tri` without the triangles whose back is to the eye."""
    a, b, c = (v[tri[:, k]] for k in range(3))
    return tri[(np.cross(b - a, c - a) * (eye - a)).sum(axis=1) < 0.0]


def open_rays(parts, eye, plates=None):
    """(six square views of RAYS x RAYS) of an eye at a shell point: whether a ray meets a triangle's back before any front, or nothing.
    `plates`: {part: how many of its last triangles are put back before open hollow (mended())}, whose backs hide nothing and are none."""
    if plates:
        parts = dict(parts)
        for name, count in plates.items():
            v, n, tri = parts[name]
            tri = np.asarray(tri).reshape(-1, 3)
            parts[name] = (v, n, np.concatenate([tri[:-count], facing(v, tri[-count:], eye)]))
    names = [n for n in mesh.HOLLOW if n in parts and len(parts[n][2])]
    at = np.cumsum([0] + [len(parts[n][0]) for n in names])
    v = np.concatenate([parts[n][0] for n in names]) - eye
    tri = np.ascontiguousarray(np.concatenate([np.asarray(parts[n][2]).reshape(-1, 3) + k for n, k in zip(names, at, strict=False)]), np.int64)
    out = np.zeros((6, RAYS, RAYS), "u1")
    front, back = (np.zeros((RAYS, RAYS), "f4") for _ in range(2))
    for k, axes in enumerate(WAYS_SEEN):
        p = np.ascontiguousarray(v @ np.stack(axes, axis=1), float)
        kernel().seen_from(len(tri), native.ptr(p), native.ptr(tri), RAYS, BEHIND, native.ptr(front), native.ptr(back), native.ptr(out[k]))
    return out


def eye_at(f, x, y):
    x, y = np.array([float(x)]), np.array([float(y)])
    return np.array([x[0], mesh.floor_field(f, x, y, f(x, y), mesh.seed_of(f))[0] + EYE, -y[0]])


def passed(plain, parts, eye, plates=None):
    """Which rays of an eye pass through the carved hollow where the plain one stopped them."""
    return (open_rays(parts, eye, plates) > 0) & (open_rays(plain, eye) == 0)


def leaks(f, plain, parts):
    """[(room, rays)]: how many rays from an eye in the middle of each carved room pass through the carved hollow where the plain one stopped them."""
    found = []
    for r in f.members:
        if worn.shares_at(f, *(np.array([c]) for c in r.centre))[0] > 0.0:
            rays = int(passed(plain, parts, eye_at(f, *r.centre), getattr(f, "carved_plates", None)).sum())
            if rays:
                found.append((r.id, rays))
    return found


def eyes(f):
    """Where the carved rock is looked at from: each carved room's middle, and along the ways every EYES_APART units."""
    at = [r.centre for r in f.members]
    for x0, y0, x1, y1 in [*f.lines, *f.cut_lines]:
        n = int(np.hypot(x1 - x0, y1 - y0) // EYES_APART)
        at += [(x0 + (x1 - x0) * k / (n + 1), y0 + (y1 - y0) * k / (n + 1)) for k in range(1, n + 1)]
    x, y = np.array(at, float).reshape(-1, 2).T
    return [eye_at(f, px, py) for px, py, share in zip(x, y, worn.shares_at(f, x, y), strict=True) if share > 0.0]


def first_met(v, tri, eye, looks):
    """The nearest triangle whose front each ray from `eye` along `looks` (n, 3) meets, or -1."""
    out = np.full(len(looks), -1)
    if not len(tri):
        return out
    p, e1, e2 = v[tri[:, 0]], v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]]
    s = eye - p
    q = np.cross(s, e1)
    flat, over, off = np.cross(e2, e1).T, np.cross(e2, s).T, (e2 * q).sum(axis=1)
    for k in range(0, len(looks), RAYS_AT_ONCE):
        way = looks[k:k + RAYS_AT_ONCE]
        det = way @ flat
        front = det < -1e-12
        det = np.where(front, det, 1.0)
        u, w, far = way @ over / det, way @ q.T / det, off / det
        far = np.where(front & (u >= 0) & (w >= 0) & (u + w <= 1) & (far > 0), far, np.inf)
        near = far.argmin(axis=1)
        out[k:k + RAYS_AT_ONCE] = np.where(np.isfinite(far[np.arange(len(way)), near]), near, -1)
    return out


def off_cut(f, v, tri):
    """Which triangles lie off the edges a hidden way's patch is cut at, where its rock is the tiles'; all, of the tiles."""
    tri = np.asarray(tri).reshape(-1, 3)
    if f.tiles is None:
        return np.ones(len(tri), bool)
    x0, y0, x1, y1 = f.cut_box
    x, y = v[tri][:, :, 0], -v[tri][:, :, 2]
    inside = [off.min(axis=1) for k, off in enumerate((x - x0, y - y0, x1 - x, y1 - y)) if k not in f.cut_far]
    return np.minimum.reduce([np.full(len(tri), np.inf), *inside]) > CUT_CLEAR


def mended(f, plain, parts, gone, laid):
    """`parts` with the triangles of the plain rock put back through which an eye (eyes()) sees out: toward rock that keeps its form the carved one
    may run out before it meets the plain. Their numbers stay in `f.carved_plates` (open_rays()). `gone`: {part: which of its triangles gave way}; `laid`(name, points, normals, triangles) adds to parts."""
    names = [n for n in gone if gone[n].any()]
    f.carved_plates = plates = {}
    if not names:
        return parts
    looks, free = eyes(f), {n: off_cut(f, *plain[n][::2]) for n in names}
    for _ in range(MENDS):
        back = {n: np.zeros(len(gone[n]), bool) for n in names}
        open_ = []
        for eye in looks:
            rays = np.argwhere(passed(plain, parts, eye, plates))
            if not len(rays):
                continue
            open_.append(eye)
            right, up, ahead = (np.array(axis)[rays[:, 0]] for axis in zip(*WAYS_SEEN, strict=True))
            along = ahead + right * ((rays[:, 2:] + 0.5) * 2 / RAYS - 1) - up * ((rays[:, 1:2] + 0.5) * 2 / RAYS - 1)
            for name in names:
                v, _n, tri = plain[name]
                tri = np.asarray(tri).reshape(-1, 3)
                some = np.flatnonzero(gone[name] & ~back[name] & free[name])
                first = first_met(v, tri[some], eye, along)
                back[name][some[first[first >= 0]]] = True
        if not any(b.any() for b in back.values()):
            break
        for name in names:
            v, n, tri = plain[name]
            tri = np.asarray(tri).reshape(-1, 3)
            touched = np.zeros(len(v), bool)
            touched[tri[back[name]]] = True
            more = gone[name] & touched[tri].any(axis=1) & free[name]
            gone[name] &= ~more
            parts = laid(parts, name, v, n, tri[more])
            if more.any():
                plates[name] = plates.get(name, 0) + int(more.sum())
        looks = open_
    return parts


def met(v, tri, a, b):
    """How many of the triangles the segment from shell point `a` to `b` passes through."""
    p, e1, e2 = v[tri[:, 0]], v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]]
    h = np.cross(b - a, e2)
    det = (e1 * h).sum(axis=1)
    det = np.where(np.abs(det) > 1e-12, det, np.inf)
    s = a - p
    q = np.cross(s, e1)
    u, w, k = (s * h).sum(axis=1) / det, (q @ (b - a)) / det, (e2 * q).sum(axis=1) / det
    return int(((u >= 0) & (w >= 0) & (u + w <= 1) & (k > 0) & (k < 1) & np.isfinite(det)).sum())


def walked(f):
    """The storey's ways as lines of shell points at each of WALK_HIGH over the ground, those out of a mouth as far as it goes, and up and down
    through each opening that shows."""
    for x0, y0, x1, y1 in [*f.lines, *getattr(f, "cut_lines", []), *(mesh.fields.mouth_line(r, d) for r, d, _outside in f.mouths)]:
        n = max(int(np.ceil(np.hypot(x1 - x0, y1 - y0) / WALK_STEP)), 1) + 1
        x, y = np.linspace(x0, x1, n), np.linspace(y0, y1, n)
        ground = mesh.floor_field(f, x, y, f(x, y), mesh.seed_of(f))
        for high in WALK_HIGH:
            yield np.stack([x, ground + high, -y], axis=1)
    for (x0, y0, x1, y1), up in [(box, -1.0) for _room, box in ways.shaft_boxes(f.place, f.storey)] + [(box, 1.0) for _room, box in ways.up_boxes(f.place, f.storey)]:
        x, y = np.array([(x0 + x1) / 2.0]), np.array([(y0 + y1) / 2.0])
        ground, roof = (float(a[0]) for a in mesh.heights(f, x, y))
        yield np.array([[x[0], h, -y[0]] for h in ((ground + EYE, ground - 1.0) if up < 0 else (ground + EYE, roof + 1.0))])


def blocked(f, plain, parts):
    """[(x, height, z)] of the steps of the ways (walked()) that carved rock stands across where the plain rock does not."""
    def solid(of):
        names = [n for n in WALK_STOPS if n in of and len(of[n][2])]
        at = np.cumsum([0] + [len(of[n][0]) for n in names])
        return np.concatenate([of[n][0] for n in names]), np.concatenate([np.asarray(of[n][2]).reshape(-1, 3) + k for n, k in zip(names, at, strict=False)])

    def near(v, tri, low, high):
        x, h, z = (v[:, k][tri] for k in range(3))
        return tri[(x.max(1) >= low[0]) & (x.min(1) <= high[0]) & (z.max(1) >= low[2]) & (z.min(1) <= high[2]) & (h.max(1) >= low[1]) & (h.min(1) <= high[1])]
    (v, tri), (pv, pt) = solid(parts), solid(plain)
    found = []
    for line in walked(f):
        upright = len(line) == 2 and (line[0] == line[1])[[0, 2]].all()
        low, high = line.min(axis=0), line.max(axis=0)
        mine = near(v, tri, low, high)
        if not len(mine):
            continue
        was = near(pv, pt, low - [0, WALK_ROOF, 0], high + [0, WALK_SLACK, 0])
        found += [tuple(np.round((a + b) / 2, 1).tolist()) for a, b in itertools.pairwise(line)
                  if (upright or abs(b[1] - a[1]) <= WALK_STEEP * np.hypot(b[0] - a[0], b[2] - a[2])) and met(v, mine, a, b) and not met(pv, was, a, b)
                  and not any(met(pv, was, p - [0, WALK_ROOF, 0], p + [0, WALK_SLACK, 0]) for p in (a, (a + b) / 2, b))]
    return found


def thinned(v, tone, held, tri, longest=LONGEST):
    v, tone, held, tri = np.ascontiguousarray(v, float), np.ascontiguousarray(tone, float), np.ascontiguousarray(held, np.uint8), np.ascontiguousarray(tri, np.int32).copy()
    if kernel().thin_mesh(len(v), native.ptr(v), native.ptr(tone), native.ptr(held), len(tri), native.ptr(tri), ERROR ** 2, TONE_COST, longest) < 0:
        raise MemoryError("the carved rock could not be thinned")
    return tri[tri[:, 0] >= 0].astype(np.int64)


def borders(n, tri):
    """Which of `n` points lie on an edge that is not one of just two triangles."""
    edges, _first, _back, count = distinct(np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), axis=1))
    held = np.zeros(n, bool)
    held[edges[count != 2]] = True
    return held


def pieces(n, tri):
    """The number of the joined piece each point is of."""
    label = np.arange(n)
    e = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]]])
    while True:
        low = label.copy()
        np.minimum.at(low, e[:, 0], label[e[:, 1]])
        np.minimum.at(low, e[:, 1], label[e[:, 0]])
        while True:
            jump = low[low]
            if (jump == low).all():
                break
            low = jump
        if (low == label).all():
            return label
        label = low


def split_at(v, rows, tri, d):
    """The triangles cut where `d` goes through 0: (points, [their rows], triangles below, triangles above)."""
    side = d[tri] > 0
    mixed = side.any(axis=1) & ~side.all(axis=1)
    below, above = [tri[~side.any(axis=1)]], [tri[side.all(axis=1)]]
    cut, s = tri[mixed], side[mixed]
    lone = np.where(s.sum(axis=1) == 1, np.argmax(s, axis=1), np.argmax(~s, axis=1))
    up = s.sum(axis=1) == 1
    r = np.arange(len(cut))
    a, b, c = cut[r, lone], cut[r, (lone + 1) % 3], cut[r, (lone + 2) % 3]
    edges = np.sort(np.concatenate([np.stack([a, b], axis=1), np.stack([a, c], axis=1)]), axis=1)
    if len(edges):
        uniq, back = np.unique(edges, axis=0, return_inverse=True)
        back = back.reshape(-1)
        t = (d[uniq[:, 0]] / (d[uniq[:, 0]] - d[uniq[:, 1]]))[:, None]
        new = len(v) + back
        v = np.concatenate([v, v[uniq[:, 0]] * (1 - t) + v[uniq[:, 1]] * t])
        rows = [np.concatenate([row, row[uniq[:, 0]] * (1 - (t if row.ndim > 1 else t[:, 0])) + row[uniq[:, 1]] * (t if row.ndim > 1 else t[:, 0])]) for row in rows]
        p, q = new[:len(cut)], new[len(cut):]
        one = np.stack([a, p, q], axis=1)
        two = np.concatenate([np.stack([p, b, c], axis=1), np.stack([p, c, q], axis=1)])
        above += [one[up], two[np.tile(~up, 2)]]
        below += [one[~up], two[np.tile(up, 2)]]
    return v, rows, np.concatenate(below), np.concatenate(above)


def open_edges(rows):
    """(points, normals, the edges one triangle alone uses as (from, to) in its turn, their keys) of [(points, normals, triangles)], welded."""
    v, n = (np.concatenate([row[k] for row in rows]) for k in (0, 1))
    at = np.cumsum([0] + [len(row[0]) for row in rows])
    tri = np.concatenate([row[2] + k for row, k in zip(rows, at, strict=False)])
    weld = distinct(np.rint(v * 64).astype(np.int64))[2].reshape(-1)
    e = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]])
    _key, _first, which, count = distinct(np.sort(weld[e], axis=1))
    e = e[(count[which.reshape(-1)] == 1) & (weld[e[:, 0]] != weld[e[:, 1]])]
    return v, n, e, np.sort(np.rint(v[e] * 64).astype(np.int64), axis=1).reshape(-1, 6)


def skirt(rows, before=None, share=None):
    """A strip two triangles wide seen from both sides, SKIRT back into the rock from each open edge of a surface that was none `before`:
    where the carved rock and the plain wall it meets stand a little apart, the eye meets rock between them. `share`: how
    much of SKIRT each point's strip goes."""
    share = np.ones(sum(len(v) for v, _n, _t in rows)) if share is None else np.concatenate(share)
    rows = [(v, n, np.asarray(t).reshape(-1, 3)) for v, n, t in rows]
    if not any(len(t) for _v, _n, t in rows):
        return np.zeros((0, 3)), np.zeros((0, 3)), np.zeros((0, 3), int)
    v, n, e, key = open_edges(rows)
    if before is not None and len(e):
        old = {tuple(k) for k in open_edges([row for row in before if len(row[2])])[3].tolist()}
        e = e[[tuple(k) not in old for k in key.tolist()]]
    used, e = np.unique(e, return_inverse=True)
    e, k = e.reshape(-1, 2), len(used)
    strip = np.concatenate([np.stack([e[:, 0], e[:, 1], e[:, 1] + k], axis=1), np.stack([e[:, 0], e[:, 1] + k, e[:, 0] + k], axis=1)])
    return np.concatenate([v[used], v[used] - n[used] * SKIRT * share[used, None]]), np.concatenate([n[used], n[used]]), np.concatenate([strip, strip[:, ::-1]])


def joined(part, more):
    v, n, t = part
    return (np.concatenate([v, more[0]]), np.concatenate([n, more[1]]), np.concatenate([np.asarray(t).reshape(-1, 3), more[2] + len(v)]))
