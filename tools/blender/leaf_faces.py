"""FIX.2451: the faces of a leaf laid flat from a wall's own faces, which stood at many depths. Flat, they would lie over each other
in one plane and flicker: `front_only` keeps of every spot the face that stood in front, and `rim` finds where the leaf ends, so
that its thickness is closed there and nowhere inside. No Blender here: tools/blender/door_leaves.py builds the mesh.

A point is (a, z, d, u, v): along the wall, up, depth into the building, texture place. Lengths are told of the leaf's size: within FLAT
is the same place, under SLIVER (of the size squared) no face, and a slit in the wall's mesh thinner than HAIR has no side walls."""

FLAT = 1e-6
SLIVER = 1e-10
HAIR = 2e-4


def area(poly):
    return sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(poly, poly[1:] + poly[:1], strict=True)) / 2


def split(poly, side):
    """(the part of `poly` where side(point) >= 0, the part where it is < 0)."""
    inner, outer = [], []
    values = [side(p) for p in poly]
    for i, p in enumerate(poly):
        j = (i + 1) % len(poly)
        q, sp, sq = poly[j], values[i], values[j]
        (inner if sp >= 0 else outer).append(p)
        if (sp >= 0) != (sq >= 0):
            cut = tuple(x + (y - x) * sp / (sp - sq) for x, y in zip(p, q, strict=True))
            inner.append(cut)
            outer.append(cut)
    return inner, outer


def edge_side(p, q):
    """The signed distance left of the line p -> q."""
    dx, dy = q[0] - p[0], q[1] - p[1]
    length = (dx * dx + dy * dy) ** 0.5
    return lambda c: (dx * (c[1] - p[1]) - dy * (c[0] - p[0])) / length


def depth_plane(poly):
    """d over (a, z) on the face, from its widest triangle."""
    o = poly[0]
    p, q = max(((poly[i], poly[i + 1]) for i in range(1, len(poly) - 1)), key=lambda t: abs(area([o, t[0], t[1]])))
    ax, ay, ad = p[0] - o[0], p[1] - o[1], p[2] - o[2]
    bx, by, bd = q[0] - o[0], q[1] - o[1], q[2] - o[2]
    det = ax * by - ay * bx
    sa, sz = (ad * by - ay * bd) / det, (ax * bd - ad * bx) / det
    return lambda c: o[2] + sa * (c[0] - o[0]) + sz * (c[1] - o[1])


def box(poly):
    return (min(p[0] for p in poly), min(p[1] for p in poly), max(p[0] for p in poly), max(p[1] for p in poly))


def size_of(polys):
    a0, z0, a1, z1 = box([p for poly in polys for p in poly])
    return max(a1 - a0, z1 - z0)


def front_only(faces):
    """`faces` (convex lists of points, seen from the front) as counter-clockwise polygons that share no area, each the part of a face
    no other face stands in front of."""
    faces = [list(f) for f in faces]
    if not faces:
        return []
    size = size_of(faces)
    flat, sliver = FLAT * size, SLIVER * size * size
    faces = [f if area(f) > 0 else f[::-1] for f in faces]
    faces = [f for f in faces if area(f) > sliver]
    boxes = [box(f) for f in faces]
    planes = [depth_plane(f) for f in faces]
    kept = []
    for i, face in enumerate(faces):
        pieces = [face]
        a0, z0, a1, z1 = boxes[i]
        for j, other in enumerate(faces):
            b0, y0, b1, y1 = boxes[j]
            if j == i or b0 >= a1 or b1 <= a0 or y0 >= z1 or y1 <= z0:
                continue
            margin = flat if j < i else -flat
            clips = [edge_side(p, q) for p, q in zip(other, other[1:] + other[:1], strict=True)
                     if abs(p[0] - q[0]) > flat or abs(p[1] - q[1]) > flat]
            clips.append(lambda c, mine=planes[i], theirs=planes[j], margin=margin: mine(c) - theirs(c) + margin)
            left = []
            for piece in pieces:
                rest, parts = piece, []
                for side in clips:
                    rest, out = split(rest, side)
                    if len(out) >= 3 and area(out) > sliver:
                        parts.append(out)
                    if len(rest) < 3 or area(rest) <= sliver:
                        break
                else:
                    left.extend(parts)
                    continue
                left.append(piece)
            pieces = left
            if not pieces:
                break
        kept.extend(pieces)
    return kept


def rim(pieces):
    """The stretches (p, q) of the pieces' edges that no neighbour runs back along: the leaf's outline and the outlines of its holes."""
    if not pieces:
        return []
    size = size_of(pieces)
    flat, hair = 10 * FLAT * size, HAIR * size
    edges = [(p, q) for piece in pieces for p, q in zip(piece, piece[1:] + piece[:1], strict=True)
             if ((q[0] - p[0]) ** 2 + (q[1] - p[1]) ** 2) ** 0.5 > flat]
    boxes = [box([p, q]) for p, q in edges]
    order = sorted(range(len(edges)), key=lambda i: boxes[i][0])
    near = [[] for _ in edges]
    for k, i in enumerate(order):
        for j in order[k + 1:]:
            if boxes[j][0] > boxes[i][2] + hair:
                break
            if boxes[j][1] <= boxes[i][3] + hair and boxes[j][3] >= boxes[i][1] - hair:
                near[i].append(j)
                near[j].append(i)
    out = []
    for i, (p, q) in enumerate(edges):
        dx, dy = q[0] - p[0], q[1] - p[1]
        length = (dx * dx + dy * dy) ** 0.5
        off = edge_side(p, q)
        along = lambda c, p=p, dx=dx, dy=dy, length=length: ((c[0] - p[0]) * dx + (c[1] - p[1]) * dy) / length
        covered = []
        for j in near[i]:
            r, s = edges[j]
            back, ahead = along(s), along(r)
            if back >= ahead:
                continue
            lo, hi = max(back, 0.0), min(ahead, length)
            slope = (off(r) - off(s)) / (ahead - back)
            if abs(slope) > 1e-12:
                ends = sorted(back + (side * hair - off(s)) / slope for side in (-1, 1))
                lo, hi = max(lo, ends[0]), min(hi, ends[1])
            elif abs(off(s)) > hair:
                continue
            if lo < hi:
                covered.append((lo, hi))
        at = 0.0
        open_spans = []
        for lo, hi in sorted(covered):
            if lo > at + flat:
                open_spans.append((at, min(lo, length)))
            at = max(at, hi)
        if at < length - flat:
            open_spans.append((at, length))
        for lo, hi in open_spans:
            if hi - lo > hair:
                out.append(tuple(tuple(x + (y - x) * t / length for x, y in zip(p, q, strict=True)) for t in (lo, hi)))
    return out
