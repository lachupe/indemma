"""Which closed sides with no exit are drawn walkable (FIX.496), and the spans of a side's line an exit's way keeps clear (the gap rule's exemption).

FIX.496b: a side is closed where its closing pieces make one barrier from end to end, no GAP_MOST of open ground between two (barrier(), crossing_widest()): the pieces' shadow on
the side's line (side_pieces.blocking_spans()) passed a scatter of rocks staggered across the band, which the user walked between in play (MAPEDIT.624,
117226: "north is still traversible", two boulders two units apart in depth with 1.2 units of grass between them).

bake/side_pieces/side_pieces.py run() calls open_gaps() on what it laid; its header carries the sides with a gap (bake/side_pieces/side_frames.py, `open_sides`), and
the check `side_rows` of release step 7sy counts them. The user, 2026-11-13 (MAPEDIT.622-703): "north is fully open,
though there is no exit at all" -- exits decide passage, so a side with none is closed along its whole length, by the land or by what stands.
"""
from __future__ import annotations

import math

import numpy as np

from bake.side_pieces import gap_rule, side_kits, side_rim


def exempt_spans(g, ways):
    """The spans of the side's line that exits' ways cross (an entrance's gap, a neighbour's way through the band): the gap rule does not hold there."""
    out = []
    for w in ways:
        if w.get("bridge"):
            us = np.arange(0.25, g.L, 0.5)
            vs = np.arange(g.lo, g.hi + 0.01, 0.5)
            U, V = np.meshgrid(us, vs, indexing="ij")
            X, Y = g.xy(U, V)
            dx, dy = X - w["cx"], Y - w["cy"]
            inside = ((np.abs(dx * w["ax"] + dy * w["ay"]) < w["hl"]) & (np.abs(-dx * w["ay"] + dy * w["ax"]) < w["hw"])).any(axis=1)
            out.extend((float(u - 0.25), float(u + 0.25)) for u, b in zip(us, inside) if b)
            continue
        if abs(w["ax"] * g.nx + w["ay"] * g.ny) < 0.9:
            continue
        u, v = g.uv(w["cx"], w["cy"])
        if abs(v) < w["hl"] + max(abs(g.lo), abs(g.hi)):
            out.append((u - w["hw"], u + w["hw"]))
    return out


LINEAR = ("wall", "fence", "log", "field_wall", "field_wall_short", "post", "wall_broken", "fence_fallen", "ruin_run", "ruin_breach", "ruin_run_numenorean")
ON_LINE = 0.4


def closing(sp, ps, k=1.0, floor=None):
    """The pieces that close (blocking_spans()'s rule) as columns: u, v (from their place), ar, wr, linear."""
    keep = [p for p in ps if sp.closes(p, k, floor)]
    return keep, np.array([p.ar for p in keep]), np.array([max(p.wr, 1e-3) for p in keep]), \
        np.array([p.mesh in LINEAR or p.mesh.startswith("kit:") or p.role.startswith("kit_") for p in keep], bool)


def body(g, p):
    u, v = g.uv(p.x, p.y)
    kind, _, name = getattr(p, "mesh", "").partition(":")
    file, _, made = name.partition(":")
    if kind != "kit" or file.startswith(side_kits.LOOK) or made in (side_kits.BOX, side_kits.LINED):
        return u, v, 0.0
    cut = side_kits.cut_of(made)
    lo, hi = side_kits.cut_box(file, cut) if cut else side_kits.box(file)
    along = 2.0 * p.ar / max(hi[0] - lo[0], 0.01) * (-1.0 if made == "m" else 1.0)
    cos, sin = math.cos(p.yaw), math.sin(p.yaw)
    ends = [g.uv(p.x + x * along * cos + z * p.deep * sin, p.y + x * along * sin - z * p.deep * cos) for x in (lo[0], hi[0]) for z in (lo[2], hi[2])]
    us, vs = [end[0] for end in ends], [end[1] for end in ends]
    return (min(us) + max(us)) / 2.0, (min(vs) + max(vs)) / 2.0, (max(vs) - min(vs)) / 2.0


def bodies(g, ps):
    return np.array([body(g, p) for p in ps], float).reshape(-1, 3).T


def line_spans(g, cols, curve):
    """The spans of a line across the side (`curve`: v at each piece's u) that the closing pieces cover: a round piece by its footprint's chord
    on the line, a linear one wholly where the line passes ON_LINE of its body (body(): a house reaches from its back to its front)."""
    keep, ar, wr, lin = cols
    if not keep:
        return []
    u, v, deep = bodies(g, keep)
    dv = np.maximum(0.0, np.abs(v - curve(u)) - deep)
    half = np.where(lin, np.where(dv <= ON_LINE, ar, 0.0), ar * np.sqrt(np.clip(1.0 - (dv / wr) ** 2, 0.0, 1.0)))
    return [(float(a - h), float(a + h)) for a, h in zip(u, half) if h > 0.05]


def course_curve(g, straight):
    """A side's own course line: a built line's straight one, a natural course's wandering centre (side_pieces.line())."""
    if straight:
        mid = max(g.lo + 0.4, min(g.hi - 0.4, 0.0))
        return lambda u: np.full(len(u), mid)
    return lambda u: np.array([g.centre(float(x)) for x in u])


THIN = 0.15


def graph(g, cols, land, exempt, k=1.0):
    """The closing footprints as a graph (barrier()): each node's u, v, half length, radius and extent along the side (the land's and the exempt
    spans after the pieces, each across the band), the open ground between each two, and the nodes the barrier from the first end reaches."""
    keep, ar, wr, lin = cols
    gap = gap_rule.GAP_MOST * k
    if keep:
        pu, pv, deep = bodies(g, keep)
        half, rad = np.where(lin, ar, 0.0), np.where(lin, THIN, wr)
    else:
        pu = pv = deep = half = rad = np.zeros(0)
    spans = list(land) + list(exempt)
    a0 = np.concatenate([pu - half - rad, [s[0] for s in spans]])
    a1 = np.concatenate([pu + half + rad, [s[1] for s in spans]])
    n, m = len(pu), len(a0)
    du = np.maximum(0.0, np.abs(pu[:, None] - pu[None, :]) - half[:, None] - half[None, :])
    dist = np.full((m, m), np.inf)
    dist[:n, :n] = np.hypot(du, np.maximum(0.0, np.abs(pv[:, None] - pv[None, :]) - deep[:, None] - deep[None, :])) - rad[:, None] - rad[None, :]
    span_d = np.maximum(a0[None, :] - a1[:, None], a0[:, None] - a1[None, :])
    dist[:, n:] = span_d[:, n:]
    dist[n:, :] = span_d[n:, :]
    link = dist < gap
    reach = a0 < gap
    while m:
        more = reach | link[reach].any(axis=0)
        if (more == reach).all():
            break
        reach = more
    return pu, pv, half, rad, a0, a1, n, dist, reach, deep


def barrier(g, cols, land, exempt, k=1.0):
    """(closed, reach): whether the closing pieces (with the land's and the exempt spans, each across the whole band) make one barrier from end
    to end of the side, two of them joined where less than GAP_MOST of open ground lies between their footprints (a round piece a disc of its
    visible radius, a linear one a strip along the side's line, as deep as its body stands across it: body()) and an end shut where it lies under GAP_MOST from a piece; and how far along the
    side the barrier from the first end reaches."""
    a0, a1, reach = (graph(g, cols, land, exempt, k)[i] for i in (4, 5, 8))
    if not len(a0):
        return g.L < gap_rule.GAP_MOST * k, 0.0
    far = float(a1[reach].max()) if reach.any() else 0.0
    return bool(reach.any() and far > g.L - gap_rule.GAP_MOST * k), far


class Spot:
    """A filler to come, as closing() sees a piece: its place (bridge())."""
    def __init__(self, g, u, v):
        self.x, self.y = g.xy(u, v)


def with_ways(g, cols, ways):
    """The closing columns with the exits' ways that run along or across the side's band (no bridge's: its exempt spans hold it) as chains of
    discs: a way through the band is passage the exits give, so a barrier may end at its edge as at a closing piece."""
    keep, ar, wr, lin = cols
    spots, rads = [], []
    for w in ways:
        if w.get("bridge"):
            continue
        for t in np.arange(-w["hl"], w["hl"] + 1e-6, max(0.5, w["hw"])):
            u, v = g.uv(w["cx"] + w["ax"] * t, w["cy"] + w["ay"] * t)
            if -w["hw"] <= u <= g.L + w["hw"] and g.lo - w["hw"] <= v <= g.hi + w["hw"]:
                spots.append(Spot(g, u, v))
                rads.append(w["hw"])
    if not spots:
        return cols
    return keep + spots, np.r_[ar, rads], np.r_[wr, rads], np.r_[lin, [False] * len(spots)].astype(bool)


def with_water(g, cols, ground):
    """The closing columns with the band's deep water (side_water.in_water(), where no piece may stand) as discs on a 0.5 grid: water closes,
    as a side wholly wet does (side_water.wet_spans()), so a barrier may end at its edge."""
    from bake.side_pieces import side_water as sw
    U, V = np.meshgrid(np.arange(0.25, g.L, 0.5), np.arange(g.lo + 0.25, g.hi, 0.5), indexing="ij")
    X, Y = g.xy(U.ravel(), V.ravel())
    wet = sw.in_water(ground, X, Y) if X.size else np.zeros(0, bool)
    if not wet.any():
        return cols
    keep, ar, wr, lin = cols
    spots = [Spot(g, u, v) for u, v in zip(U.ravel()[wet], V.ravel()[wet])]
    return keep + spots, np.r_[ar, [0.36] * len(spots)], np.r_[wr, [0.36] * len(spots)], np.r_[lin, [False] * len(spots)].astype(bool)


def bridge(g, cols, land, exempt, hops=12):
    """Where fillers bridge a broken barrier: hop by hop, points 0.7 apart on the shortest way from the barrier's reach (or the first end) to the
    nearest closing node beyond it (or the last end), each hop's points taken as fillers of radius 0.5 for the next, until the barrier closes."""
    out = []
    for _ in range(hops):
        pts = hop(g, cols, land, exempt)
        out += pts
        keep, ar, wr, lin = cols
        cols = (keep + [Spot(g, u, v) for u, v in pts], np.r_[ar, [0.5] * len(pts)], np.r_[wr, [0.5] * len(pts)], np.r_[lin, [False] * len(pts)].astype(bool))
        if not pts or barrier(g, cols, land, exempt)[0]:
            break
    return out


def hop(g, cols, land, exempt):
    """One hop of bridge()."""
    pu, pv, half, rad, a0, a1, n, dist, reach, deep = graph(g, cols, land, exempt)
    far = float(a1[reach].max()) if reach.any() else 0.0
    best = (g.L - far, None, None)
    for i in np.nonzero(reach)[0]:
        for j in np.nonzero(~reach & (a1 > far))[0]:
            if dist[i, j] < best[0]:
                best = (dist[i, j], i, j)
    _, i, j = best
    def point(node, toward):
        if node is None:
            return toward if toward is not None else (0.0, g.centre(0.0))
        if node >= n:
            return (a0[node] if toward is None or toward[0] < a0[node] else a1[node], toward[1] if toward is not None else g.centre(0.0))
        u = min(max(toward[0], pu[node] - half[node]), pu[node] + half[node]) if toward is not None else pu[node]
        v = min(max(toward[1], pv[node] - deep[node]), pv[node] + deep[node]) if toward is not None else pv[node]
        return (u, v)
    if i is None:
        far_i = int(np.argmax(np.where(reach, a1, -np.inf))) if reach.any() else None
        p = point(far_i, None) if far_i is not None else (0.0, g.centre(0.0))
        q = (g.L, p[1]) if far_i is not None else point(int(np.argmin(a0)), None) if len(a0) else (g.L, g.centre(g.L))
    else:
        q = point(j, (pu[i], pv[i]) if i < n else None)
        p = point(i, q)
        q = point(j, p)
    length = math.hypot(q[0] - p[0], q[1] - p[1])
    steps = max(1, int(math.ceil(length / 0.7)))
    return [(p[0] + (q[0] - p[0]) * (t + 0.5) / steps, p[1] + (q[1] - p[1]) * (t + 0.5) / steps) for t in range(steps)]


def gaps_of(sp, g, ps, ground, ways, extra=(), kind=None, bridge_first=False, whole=False, band=None):
    """(free, bridge, widest) of a side as T0 fills it: the free spans of the pieces' shadow on its line (blocking_spans()); with `kind`, FIX.496b:
    where the shadow closes but the closing pieces make no barrier (a scatter staggered in depth), the course line's gaps of GAP_MOST or more
    (`kind`'s line: side_pieces.line(), on `band` where the closing course stands behind the side's own: side_rise.behind()), or where there are none the points to bridge the break (bridge()); and the widest gap as the census
    measures it."""
    us = np.arange(0.25, g.L, 0.5)
    vs = np.arange(g.lo, g.hi + 0.01, 0.5)
    land = [] if len(vs) < 2 else gap_rule.land_closed(getattr(ground, "land_of", ground), g.xy, us, vs) if g.floor is None \
        else side_rim.land_over(ground, g.xy, us, vs, g.floor)
    ex = exempt_spans(g, ways) + list(extra)
    free = gap_rule.gaps(sp.blocking_spans(ps, floor=g.floor), 0.0, g.L, land, ex)
    cols = with_ways(g, closing(sp, ps, floor=g.floor), ways)
    if kind is None or gap_rule.widest(free) >= gap_rule.GAP_MOST or barrier(g, cols := cols if whole else with_water(g, cols, ground), land, ex)[0]:
        return free, [], gap_rule.widest(free)
    line = [(a, b) for a, b in gap_rule.gaps(line_spans(g, cols, course_curve(band or g, kind in sp.STRAIGHT_KINDS)), 0.0, g.L, land, ex) if b - a >= gap_rule.GAP_MOST]
    if line and not bridge_first:
        return line, [], gap_rule.widest(line)
    return line, bridge(g, cols, land, ex), max(gap_rule.GAP_MOST, gap_rule.widest(line))


def crossing_widest(sp, g, ps, k, land, exempt, shadow=None, kind=None, ways=(), ground=None):
    """The side's widest gap as the game shows it: the shadow's (blocking_spans()) where the closing pieces make one barrier end to end
    (barrier()), else the widest gap along the course's own line, at least GAP_MOST (`kind` picks the line: side_pieces.line())."""
    if shadow is None:
        shadow = gap_rule.widest(gap_rule.gaps(sp.blocking_spans(ps, k), 0.0, g.L, land, exempt))
    if shadow >= gap_rule.GAP_MOST:
        return shadow
    cols = with_ways(g, closing(sp, ps, k), ways)
    cols = with_water(g, cols, ground) if ground is not None else cols
    if barrier(g, cols, land, exempt, k)[0]:
        return shadow
    return max(gap_rule.GAP_MOST, gap_rule.widest(gap_rule.gaps(line_spans(g, cols, course_curve(g, kind in sp.STRAIGHT_KINDS)), 0.0, g.L, land, exempt)))


def land_spans(g, ground, scale):
    """The spans (u0, u1) of side `g` that the land itself closes (gap_rule.land_closed()), at its room's `scale`."""
    us, vs = np.arange(0.25, g.L, 0.5), np.arange(g.lo, g.hi + 0.01, 0.5)
    return gap_rule.land_closed(ground, g.xy, us, vs, gap_rule.CLOSE_H * scale) if len(vs) > 1 else []


def left_open(sp, world, by_key, geos, ground, found):
    """`found` (side_stretches.unclosed()'s rows) less the stretches that the land of the ceding side closes: an owner lays nothing there."""
    out = []
    for key, span in found:
        g, e = geos.get(key), by_key[key]
        land = sp.stretches.to_line(g, world["rooms"], e, land_spans(g, ground, sp.sm.scale_of(world, e))) if g is not None else []
        if any(b - a > sp.stretches.LEAST for a, b in sp.stretches.minus([span], land)):
            out.append((key, span))
    return out


def open_gaps(sp, world, by_key, sides, geos, pieces, ground, index, extra, held, small=None):
    """FIX.496: {key: widest walkable gap} of every side with no way through it (a closed or void edge, no entrance) the land pass laid, measured
    on what stands at the end: its pieces of CLOSE_H or more as one barrier end to end (crossing_widest()) and the land's own unwalkable spans
    (gap_rule.land_closed()), nothing exempted for the side's body. A side whose widest gap is GAP_MOST or more is drawn walkable where no exit is."""
    out = {}
    for key, g in geos.items():
        e, rec = by_key.get(key) or {}, sides.get(key) or {}
        if e.get("kind") not in ("closed", "void") or "entrance" in rec or key in held or rec.get("blocker") == sp.cn.CANOPY:
            continue
        if key in (small or {}):
            out[key] = math.floor(small[key] * 100.0) / 100.0
            continue
        k = sp.sm.scale_of(world, e)
        land = land_spans(g, ground, k)
        near = sp.corridors_near(index, *sp.box_of(g))
        ex = exempt_spans(g, near) + list(extra.get(key) or ())
        shadow = gap_rule.widest(gap_rule.gaps(sp.blocking_spans(pieces.get(key) or [], k), 0.0, g.L, land, ex))
        out[key] = math.floor(crossing_widest(sp, g, pieces.get(key) or [], k, land, ex, shadow, ways=near, ground=ground) / k * 100.0) / 100.0
    return out


def mark(sp, world, by_key, sides, pieces):
    """FIX.505: each laid piece's side scale (sp.closes()'s k) and whether its side has no exit (a closed or void edge with no entrance)."""
    for key, ps in pieces.items():
        e = by_key.get(key) or {"key": key}
        k, shut = sp.sm.scale_of(world, e), e.get("kind") in ("closed", "void") and "entrance" not in (sides.get(key) or {})
        for p in ps:
            p.k, p.shut = k, shut


def far(sp, p):
    """FIX.505: whether the client draws piece `p` at every distance (the record's sp.CLOSES_BIT): it closes its side, or its side has no exit,
    so a closed side looks the same at every zoom (decided by Fable, 2026-11-14: the user's 116931, 117223 and 5806 lost their rocks on zooming out);
    the low pieces of a side with an exit may fade."""
    return sp.closes(p) or p.shut


def report_line(result):
    """The report's line: the count of open_gaps() at GAP_MOST or more, a few named."""
    wide = sorted(k for k, w in (result.get("open_gaps") or {}).items() if w >= gap_rule.GAP_MOST)
    return "walkable sides with no exit (FIX.496: a gap of %.1f or more where nothing %.1f tall stands and the land is walkable): %d%s" % (
        gap_rule.GAP_MOST, gap_rule.CLOSE_H, len(wide), "  e.g. " + ", ".join(wide[:6]) if wide else "")


def opened_keys(letter_of, edges, opened, letters):
    """Design §7: the edge keys whose closing closed_sides took away after they were composed. `opened` is {"room:letter"} (sides whose letter
    was C before closed_sides and is not C now), `letters` {room id: the final `sides` string, n e s w}. An edge is opened when one of its ends
    is in `opened` and no end of it is a C now."""
    out = set()
    for e in edges:
        ends = [(e.get("a"), letter_of.get(e.get("dir_a"))), (e.get("b"), letter_of.get(e.get("dir_b")))]
        ends = [(r, s) for r, s in ends if r and s]
        if not any("%s:%s" % end in opened for end in ends):
            continue
        if any((letters.get(r) or "????")["nesw".index(s)] == "C" for r, s in ends):
            continue
        out.add(e["key"])
    return out
