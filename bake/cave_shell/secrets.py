"""A cave's hidden exits. The cave's tiles hold them as solid rock, so nothing there can give one away. Each end of a hidden way is baked
apart, as the rock round it with the way cut: a small patch the game shows, in place of that rock, once the character may know the way.
The patch is cut from the storey's own field with that one way added (fields.StoreyField's `cut`), so its walls meet the tiles' round it
and its cap rolls down where theirs does (FIX.655: from a field of its own, worked out from the rooms near it, the vine veil's patch at
110035 stood off the tiles' walls and ran its cap flat to its far end past their rolled edge)."""
from __future__ import annotations

import numpy as np

from bake.cave_shell import mesh, packing, rooms as R, surface, tone
from bake.cave_shell.field import STUB_PAST, StoreyField

INWARD = 6.5      # units the patch reaches into the room from its side, at least
LEAN_CLEAR = 3.5  # units past where the tiles' hollow begins along the way that it reaches, at least: the rock closing the way leans out
                  # over the hollow, and the game cuts the tiles straight down under the patch, so a closing wall at its near edge left its
                  # top behind as a shard hanging over the room (FIX.655: 110035, whose hollow ends just short of the room's middle)
ACROSS = 6.5      # units either side of the way
LAP = 0.4         # how far the patch runs under the rock it replaces, but for its far end
END_PAST = STUB_PAST + 0.6   # past the side, for a way that leaves the shell
WINDOW = 6.0      # units round the patch over which its field is meshed (mesh.build() closes the outline at the window's border)
BLEND = 2.0       # units in from the patch's edges over which its floor meets the cave's own, so no step shows where it is laid in


def reach(main, r, direction):
    """Units the patch of a hidden way out of room `r` reaches in from its side: INWARD, or LEAN_CLEAR past where the tiles' field `main`
    turns hollow along the way's line, whichever is more, but not past the room's far side."""
    if main is None:
        return INWARD
    hx, hy = r.half
    dx, dy = direction
    side = hx if dx else hy
    sx, sy = R.side_point(r, direction)
    t = np.arange(0.0, 2 * side, 0.25)
    hollow = main(sx - dx * t, sy - dy * t) < -0.5
    if not hollow.any():
        return INWARD
    return float(min(max(INWARD, t[int(np.argmax(hollow))] + LEAN_CLEAR), 2 * side))


def bounds(r, direction, past, inward=INWARD):
    """The patch's (x0, y0, x1, y1) in plan units, and which of its four edges is its far end."""
    (cx, cy), (hx, hy) = r.centre, r.half
    dx, dy = direction
    side = hx if dx else hy
    sx, sy = R.side_point(r, direction)
    ends = sorted((side - inward, side + past)) if dx + dy > 0 else sorted((-side - past, -side + inward))
    if dx:
        return (cx + ends[0], sy - ACROSS, cx + ends[1], sy + ACROSS), (0 if dx < 0 else 2)
    return (sx - ACROSS, cy + ends[0], sx + ACROSS, cy + ends[1]), (1 if dy < 0 else 3)


def clip_side(poly, axis, value, below):
    """The part of a convex polygon [(point, normal)] on one side of the plane `axis` = `value` (plan axis 0: x, 2: z)."""
    out = []
    for i in range(len(poly)):
        (a, na), (b, nb) = poly[i], poly[(i + 1) % len(poly)]
        ina = a[axis] <= value if below else a[axis] >= value
        inb = b[axis] <= value if below else b[axis] >= value
        if ina:
            out.append((a, na))
        if ina != inb:
            k = (value - a[axis]) / (b[axis] - a[axis])
            out.append((a + (b - a) * k, na + (nb - na) * k))
    return out


def crop(parts, box, far):
    """`parts` cut exactly to `box`, run LAP past it but at its far edge (None: a way into a shell room, whose end's patch is cut from the
    same field and laps back as far, so that no column's gap stands between the two at their shared side). Cut along the box's lines, not
    triangle by triangle: the game cuts the tiles under it straight down there, so a long triangle (a rim's) left out by its middle left a
    hole into the void at the patch's corners (FIX.655, 110035's north-east corner)."""
    edge = [box[0] - LAP, box[1] - LAP, box[2] + LAP, box[3] + LAP]
    if far is not None:
        edge[far] = box[far]
    x0, y0, x1, y1 = edge
    planes = ((0, x0, False), (0, x1, True), (2, -y1, False), (2, -y0, True))     # a point is (x, height, -y)
    out = {}
    for name, (v, n, tri) in parts.items():
        tri = np.asarray(tri).reshape(-1, 3)
        if not len(tri):
            continue
        p = v[tri]
        x, z = p[:, :, 0], p[:, :, 2]
        whole = (x.min(1) >= x0) & (x.max(1) <= x1) & (z.min(1) >= -y1) & (z.max(1) <= -y0)
        touch = ~whole & (x.max(1) > x0) & (x.min(1) < x1) & (z.max(1) > -y1) & (z.min(1) < -y0)
        vs, ns, ts, at = [], [], [], 0
        if whole.any():
            used, local = np.unique(tri[whole], return_inverse=True)
            vs.append(v[used])
            ns.append(n[used])
            ts.append(local.reshape(-1, 3))
            at = len(used)
        for k in np.flatnonzero(touch):
            poly = [(v[i], n[i]) for i in tri[k]]
            for axis, value, below in planes:
                poly = clip_side(poly, axis, value, below)
                if len(poly) < 3:
                    break
            if len(poly) < 3:
                continue
            vs.append(np.array([q for q, _ in poly]))
            nn = np.array([m for _, m in poly])
            ns.append(nn / np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9))
            ts.append(np.array([[at, at + i, at + i + 1] for i in range(1, len(poly) - 1)]))
            at += len(poly)
        if ts:
            out[name] = (np.vstack(vs), np.vstack(ns), np.vstack(ts))
    return out


def meet_floor(part, f, main, box, far):
    """The patch's floor `part` eased into `main`'s floor over BLEND from its edges, but for its far end (the way's own)."""
    v, n, tri = part
    x, y = v[:, 0], -v[:, 2]
    edges = [x - box[0], y - box[1], box[2] - x, box[3] - y]
    edges[far] = np.full(x.shape, 1e9)
    share = np.clip(np.minimum.reduce(edges) / BLEND, 0.0, 1.0)
    share = share * share * (3.0 - 2.0 * share)
    own = mesh.floor_field(f, x, y, f(x, y), mesh.SEED)
    theirs = mesh.floor_field(main, x, y, main(x, y), mesh.SEED)
    v = v.copy()
    v[:, 1] = v[:, 1] + (theirs - own) * (1.0 - share)
    return v, mesh.normals(v, tri), tri


def field_of(place, room, direction, other, main=None):
    """(the field a patch is cut from, its box, which edge is its far end, whether its way meets a shell room beside it): the storey's own
    field with the way cut, through to the other room's hollow where it meets one (as that end's patch), meshed round the box only.
    `main`: the tiles' field, which sets how far in the box reaches (reach())."""
    r = place.rooms[room]
    o = place.rooms.get(other)
    side = R.shared_side(r, o) if o is not None and o.shell and o.storey == r.storey else None
    meets = side is not None and R.step_to(r, side) == (int(direction[0]), int(direction[1]))
    box, far = bounds(r, direction, 0.0 if meets else END_PAST, reach(main, r, direction))
    ways = [(room, direction, other)] + ([(other, (-direction[0], -direction[1]), room)] if meets else [])
    f = StoreyField(place, r.storey, cut=(ways, box, far), window=(box[0] - WINDOW, box[1] - WINDOW, box[2] + WINDOW, box[3] + WINDOW))
    return f, box, far, meets


def patches(place, storey, grown=(), main=None, which=None):
    """[("room:direction", its header row, its raw block)] of a storey's hidden ways. `main`: the storey's own field, whose floor the patch's meets.
    `which`: only the hidden ways of these places in place.secrets (the cave shell's pool bakes each apart, step.py)."""
    out = []
    for at, (room, direction, word, other) in enumerate(place.secrets):
        r = place.rooms[room]
        if r.storey != storey or (which is not None and at not in which):
            continue
        o = place.rooms.get(other)
        f, box, far, meets = field_of(place, room, direction, other, main if main is not None else StoreyField(place, storey))
        f.aprons = grown
        parts = crop(mesh.build(f), box, None if meets else far)
        if main is not None and "floor" in parts:
            parts["floor"] = meet_floor(parts["floor"], f, main, box, far)
        if not parts:
            continue
        row = {"other": str(other), "storey": storey, "rect": [round(box[0], 3), round(-box[3], 3), round(box[2], 3), round(-box[1], 3)]}
        door = place.doors.get("%s:%s" % (room, word))
        if door is not None and not meets:
            door.setdefault("clear", mesh.side_clear(f, r, direction))
        if meets:
            clear = mesh.door_clear(f, r, o)
            row["back"] = next((d for k, _, d, b in place.secrets if k == other and b == room), "")
            x0, y0, x1, y1 = R.shared_side(r, o)
            mx, my = R.crossing_of(r, (x0, y0, x1, y1))
            wide = clear[0] + 0.6
            a = (mx, my - wide) if x0 == x1 else (mx - wide, my)
            b = (mx, my + wide) if x0 == x1 else (mx + wide, my)
            row["end"] = [round(a[0], 3), round(-a[1], 3), round(b[0], 3), round(-b[1], 3), round(r.floor - 0.3, 3), round(r.floor + clear[1] + 0.6, 3)]
            if door is not None:
                door.setdefault("clear", clear)
        raw = packing.pack_tile(packing.one_block(parts), lambda v: surface.at(f, v), lambda v, floor: tone.layers_at(f, v[:, 0], -v[:, 2], floor))
        out.append(("%s:%s" % (room, word), row, raw))
    return out
