"""The doorways: the land between two rooms an exit on the level joins, held at the walk's grade (B7 of the cave/wall/ground blocks,
2026-11-29). One rule for the planes tiles (bake/planes/planes_region.py held_points_step()): between the two rooms' stand areas (their cores,
fine points), across the rows (or columns) both cores share, the land is a hard point of the membrane at the line from one floor to the
other. Nothing that is no room may stand on a way: a side fact's strip easing out past a room's corner (7892 N/S over the gap to 7893),
the prior relief a free point follows (8443 E, a 57 over floors of 39 and 35 beside 8442's core) or a later pass's crags. A closed
side may still rise (a face); a walk across a doorway may not ("exits walkable": FEAT.226 rule 1, ADR land follows passability).

Which pairs: the touching pairs walked by a compass exit (planes_step() `walked`, not a climb: a CLIMB exit is a face one climbs), and
the compass exits over a gap of at most GAP_MOST cells between the two rooms' map rects (walked_pairs() makes no walk there: an empty
cell between, 7892 E). A pair whose cores share no row or column (a diagonal offset) has no doorway: its walk is the corridor's.
A RANDOM or SPECIAL exit (bake/edges/one_way.py: random-or-special) has no fixed partner and is no walk on the land: only a
plain way joins two rooms here (B7 step 3: 112463's random north led to 106051, the room south-east of it, over a 13-point gap)."""
from __future__ import annotations

import numpy as np

from bake.shared import exit_rule

ACROSS_LEAST = 3        # points across a doorway at least: two cores sharing one row get a walk a body passes, not a slot between faces (8443 E)
LINE_MOST = 16          # points between two cores offset on both axes over which their straight walk is held (the census's FAR)
GAP_MOST = 1.0          # cells between two rooms' rects over which a compass exit is still a doorway (further: a long way, its corridor)
COMPASS = ("north", "east", "south", "west")
RANDOM = ("RANDOM", "SPECIAL")
NO_WALK = ("CLIMB",) + RANDOM  # exit flags that make no walk on the land between the two rooms (and no exit at all: exit_rule.is_exit())
SKIP_CLASS = ("water", "bridge")        # a bank's side on water is the shore's; a bridge's end its abutment's (held_points_step())


def rect_gap(ra, rb):
    """Cells between two map rects (w, s, width, height), the larger of the two axes; 0 when they touch or overlap."""
    return max(rb[0] - (ra[0] + ra[2]), ra[0] - (rb[0] + rb[2]), rb[1] - (ra[1] + ra[3]), ra[1] - (rb[1] + rb[3]), 0.0)


def no_walk(exits):
    """Every exit of `exits` ([(dir, flags, ...)], planes_step()'s walked ways between a pair) carries a RANDOM or SPECIAL flag: the pair
    has no plain way (a NO_EXIT or CLIMB one is no walk already)."""
    return bool(exits) and all(any(f in e[1] for f in RANDOM) for e in exits)


def joined_pairs(pairs, rooms, win_ids, klass, core_box):
    """[(a, b)] the pairs of the window that get a doorway: touching pairs walked (not climbed, not only by RANDOM ways: planes_step()'s
    `random`, no_walk()) and plain compass exits over a small gap, both rooms with a core and neither water nor a bridge."""
    ok = {i for i in win_ids if i in core_box and klass.get(i) not in SKIP_CLASS}
    out = set()
    for (a, b), pr in pairs.items():
        if pr.get("walked") and not pr.get("climb") and not pr.get("random") and a in ok and b in ok:
            out.add(tuple(sorted((a, b))))
    for a in sorted(ok):
        for d, ts, fl in rooms[a].get("exits") or ():
            if d not in COMPASS or not exit_rule.is_exit(fl) or any(f in fl for f in NO_WALK):
                continue
            for t in ts:
                b = str(t)
                if b == a or b not in ok or (a, b) in pairs or (b, a) in pairs:
                    continue
                ra, rb = rooms[a].get("rect"), rooms[b].get("rect")
                if ra is not None and rb is not None and 0.0 < rect_gap(ra, rb) <= GAP_MOST:
                    out.add(tuple(sorted((a, b))))
    return sorted(out)


def widen(lo, hi):
    """A shared span (lo, hi; hi exclusive) at least ACROSS_LEAST points, grown evenly about its middle; an empty one stays empty."""
    if hi <= lo or hi - lo >= ACROSS_LEAST:
        return lo, hi
    grow = ACROSS_LEAST - (hi - lo)
    return lo - grow // 2, hi + grow - grow // 2


def doorway_box(ca, cb):
    """(x0, x1, y0, y1, axis, a_edge, b_edge) the box between two cores (x0, x1, y0, y1, fine points, ends exclusive) across the rows
    (axis 'x': the cores lie east and west of each other) or columns (axis 'y') both share, with the core's edge line on each side; None
    when the cores share neither, touch, or overlap."""
    ov_y = widen(max(ca[2], cb[2]), min(ca[3], cb[3]))
    ov_x = widen(max(ca[0], cb[0]), min(ca[1], cb[1]))
    if ov_y[1] > ov_y[0]:
        w, e = (ca, cb) if ca[1] <= cb[0] else (cb, ca) if cb[1] <= ca[0] else (None, None)
        if w is not None and e[0] > w[1]:
            return w[1], e[0], ov_y[0], ov_y[1], "x", w, e
    if ov_x[1] > ov_x[0]:
        n, s = (ca, cb) if ca[3] <= cb[2] else (cb, ca) if cb[3] <= ca[2] else (None, None)
        if n is not None and s[2] > n[3]:
            return ov_x[0], ov_x[1], n[3], s[2], "y", n, s
    return None


def walk_points(ca, cb, band=1):
    """[(x, y)] the fine points of the walk between two cores (x0, x1, y0, y1; ends exclusive): the straight line from one core's
    middle to the other's, `band` points either side of it, less the points inside either core (the floors themselves: `stand`).
    The drawn layout's own cores, never the map's cells: a land room laid in a drawn layout is 3 points a side and its partner is
    the room its exit names, wherever the grid puts it (8171 S is 8172, laid on the row under it)."""
    ax, ay = (ca[0] + ca[1] - 1) / 2.0, (ca[2] + ca[3] - 1) / 2.0
    bx, by = (cb[0] + cb[1] - 1) / 2.0, (cb[2] + cb[3] - 1) / 2.0
    n = int(np.ceil(max(abs(bx - ax), abs(by - ay)))) + 1
    out = set()
    for t in np.linspace(0.0, 1.0, n + 1):
        x, y = ax + (bx - ax) * t, ay + (by - ay) * t
        for d in range(-band, band + 1):
            px, py = (int(round(x)), int(round(y + d))) if abs(bx - ax) >= abs(by - ay) else (int(round(x + d)), int(round(y)))
            if not (ca[0] <= px < ca[1] and ca[2] <= py < ca[3]) and not (cb[0] <= px < cb[1] and cb[2] <= py < cb[3]):
                out.add((px, py))
    return sorted(out)


def line_grade(ca, cb, pts):
    """The share (0 at the first core's middle, 1 at the second's) of each point of `pts` along the line between the two cores' middles."""
    ax, ay = (ca[0] + ca[1] - 1) / 2.0, (ca[2] + ca[3] - 1) / 2.0
    bx, by = (cb[0] + cb[1] - 1) / 2.0, (cb[2] + cb[3] - 1) / 2.0
    dx, dy = bx - ax, by - ay
    n = dx * dx + dy * dy
    return [min(max(((x - ax) * dx + (y - ay) * dy) / n, 0.0), 1.0) if n else 0.0 for x, y in pts]


def floor_on(pvalue, owner, k, rows, cols):
    """The mean of a stand area's plane values (pvalue) on the points of rows x cols (slices) it owns (owner == k); None when it owns
    none there (a core's edge another room's stand took, the window's edge)."""
    v, o = pvalue[rows, cols], owner[rows, cols]
    m = (o == k) & np.isfinite(v)
    return float(v[m].mean()) if m.any() else None


def holds(pairs, rooms, win_ids, klass, core_box, owner, pvalue, origin, index, free=None):
    """(mask, value, rows) of the window (owner's shape; origin (j0, i0) its first fine point): each doorway's free points (no room's
    stand area, `free` when given) held at the grade from one core's edge to the other's (each stand area's own plane values, `index`
    room -> its plate's owner number, on its edge line facing the doorway, else over its whole core), and one row a doorway for the
    report. A doorway whose floors cannot be read there is left to the walk's corridor."""
    j0, i0 = origin
    H, W = owner.shape
    mask = np.zeros((H, W), bool)
    value = np.zeros((H, W))
    rows = []
    for a, b in joined_pairs(pairs, rooms, win_ids, klass, core_box):
        box = doorway_box(core_box[a], core_box[b])
        if box is None:
            got = line_hold(core_box[a], core_box[b], index.get(a), index.get(b), owner, pvalue, origin, free)
            if got is not None:
                sel, val = got
                mask |= sel
                value = np.where(sel, val, value)
                rows.append({"a": a, "b": b, "axis": "line", "points": int(sel.sum())})
            continue
        x0, x1, y0, y1, axis, lo, hi = box
        xa, xb, ya, yb = max(x0 - i0, 0), min(x1 - i0, W), max(y0 - j0, 0), min(y1 - j0, H)
        if xa >= xb or ya >= yb:
            continue
        # the floors on the two edge lines (the cores' last row or column facing the doorway), read where the stand areas hold them
        ka, kb = index.get(lo_id := (a if core_box[a] == lo else b)), index.get(b if lo_id == a else a)
        if ka is None or kb is None:
            continue
        if axis == "x":
            p0, p1 = lo[1] - 1, hi[0]
            ea = slice(ya, yb), slice(max(p0 - i0, 0), max(p0 - i0 + 1, 0))
            eb = slice(ya, yb), slice(max(p1 - i0, 0), max(p1 - i0 + 1, 0))
        else:
            p0, p1 = lo[3] - 1, hi[2]
            ea = slice(max(p0 - j0, 0), max(p0 - j0 + 1, 0)), slice(xa, xb)
            eb = slice(max(p1 - j0, 0), max(p1 - j0 + 1, 0)), slice(xa, xb)
        whole = lambda c: (slice(max(c[2] - j0, 0), max(c[3] - j0, 0)), slice(max(c[0] - i0, 0), max(c[1] - i0, 0)))
        fa = floor_on(pvalue, owner, ka, *ea)
        fa = floor_on(pvalue, owner, ka, *whole(lo)) if fa is None else fa
        fb = floor_on(pvalue, owner, kb, *eb)
        fb = floor_on(pvalue, owner, kb, *whole(hi)) if fb is None else fb
        if fa is None or fb is None:
            continue
        Y, X = np.mgrid[ya:yb, xa:xb]
        t = ((X + i0) - p0 if axis == "x" else (Y + j0) - p0) / float(p1 - p0)
        sel = owner[ya:yb, xa:xb] < 0
        if free is not None:
            sel &= free[ya:yb, xa:xb]
        mask[ya:yb, xa:xb] |= sel
        value[ya:yb, xa:xb] = np.where(sel, fa + (fb - fa) * t, value[ya:yb, xa:xb])
        rows.append({"a": a, "b": b, "axis": axis, "points": int(sel.sum()), "from": round(fa, 2), "to": round(fb, 2)})
    return mask, value, rows


def line_hold(ca, cb, ka, kb, owner, pvalue, origin, free=None):
    """(mask, value) of the window for two cores that share no row nor column (offset on both axes, within LINE_MOST points): the
    straight walk from core to core (walk_points(), a point either side) held at the grade from one floor to the other along it (each
    floor its stand area's mean); None when the cores lie further apart, touch, or a floor cannot be read."""
    if ka is None or kb is None or max(ca[0] - cb[1], cb[0] - ca[1], ca[2] - cb[3], cb[2] - ca[3], 0) > LINE_MOST:
        return None
    j0, i0 = origin
    H, W = owner.shape
    pts = [(x - i0, y - j0) for x, y in walk_points(ca, cb) if 0 <= x - i0 < W and 0 <= y - j0 < H]
    whole = lambda c: (slice(max(c[2] - j0, 0), max(c[3] - j0, 0)), slice(max(c[0] - i0, 0), max(c[1] - i0, 0)))
    fa, fb = floor_on(pvalue, owner, ka, *whole(ca)), floor_on(pvalue, owner, kb, *whole(cb))
    if not pts or fa is None or fb is None:
        return None
    mask = np.zeros((H, W), bool)
    value = np.zeros((H, W))
    for (x, y), t in zip(pts, line_grade(ca, cb, [(x + i0, y + j0) for x, y in pts])):
        if owner[y, x] < 0 and (free is None or free[y, x]):
            mask[y, x] = True
            value[y, x] = fa + (fb - fa) * t
    return mask, value


def map_pairs(cores, exits_of, rects, skip=()):
    """[(a, b)] the doorway pairs over the whole map, as joined_pairs() takes them in a tile, from what the join reads: `cores` room ->
    core (heights.json), `exits_of` room -> [(direction, [targets], [flags])] (the surface inputs' map), `rects` room -> map rect;
    `skip` the rooms that get none (water, bridges, upper storeys). A plain compass exit (no NO_WALK flag), over a gap of at most
    GAP_MOST cells (touching included)."""
    out = set()
    for a in sorted(cores):
        if a in skip or a not in rects:
            continue
        for d, ts, fl in exits_of.get(a) or ():
            if d not in COMPASS or not exit_rule.is_exit(fl) or any(f in fl for f in NO_WALK):
                continue
            for t in ts:
                b = str(t)
                if b != a and b in cores and b not in skip and b in rects and rect_gap(rects[a], rects[b]) <= GAP_MOST:
                    out.add(tuple(sorted((a, b))))
    return sorted(out)


def joint_mask(shape, cores, exits_of, rects, skip=()):
    """Bool (rows, cols) of the fine grid: the joints of the doorway pairs whose two cores touch along an edge. No ground lies between such
    floors; the walk's points beside that edge (walk_points()) are the joint's ends, which no bank may close (17534 | 17535)."""
    mask = np.zeros(shape, bool)
    for a, b in map_pairs(cores, exits_of, rects, skip):
        ca, cb = cores[a], cores[b]
        across = min(ca[1], cb[1]) - max(ca[0], cb[0]), min(ca[3], cb[3]) - max(ca[2], cb[2])
        if min(across) == 0 and max(across) > 0:
            for x, y in walk_points(ca, cb):
                if 0 <= y < shape[0] and 0 <= x < shape[1]:
                    mask[y, x] = True
    return mask


def map_mask(shape, cores, exits_of, rects, skip=()):
    """Bool (rows, cols) of the fine grid: every doorway's box (doorway_box()) over the map, the walks the passes after the tiles leave
    as the tiles held them (tools/planes_join.py: straight_faces.wander_off()'s hold beside the stand areas)."""
    mask = np.zeros(shape, bool)
    for a, b in map_pairs(cores, exits_of, rects, skip):
        box = doorway_box(cores[a], cores[b])
        if box is not None:
            x0, x1, y0, y1 = box[:4]
            mask[max(y0, 0):max(y1, 0), max(x0, 0):max(x1, 0)] = True
        elif max(cores[a][0] - cores[b][1], cores[b][0] - cores[a][1], cores[a][2] - cores[b][3], cores[b][2] - cores[a][3], 0) <= LINE_MOST:
            for x, y in walk_points(cores[a], cores[b]):
                if 0 <= y < shape[0] and 0 <= x < shape[1]:
                    mask[y, x] = True
    return mask
