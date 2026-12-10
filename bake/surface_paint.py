"""The ground's paint (paint.bin, paint_classes.bin, paint_ways.bin): routes, classes, the painted tiles.

Moved verbatim from tools/surface_bake.py (docs/tasks/optimize/PLAN.md B5), which re-exports every name."""
from __future__ import annotations

import collections
import math
import time

import numpy as np

from bake.rooms import trail_rooms
from bake.shared import ctx
from bake.shared.common import log
from bake.shared import piece_runner
from bake.shared.ctx import tiles_of
from bake.shared.grid import FINE, east_cells, north_cells
from bake.shared.noise import smoothstep, value_noise
from bake.shared.surface_math import bilinear, blur
from bake.surface_plates import centre_points, plate_sd
from bake.shared.surface_recipe import MARSH_WORDS, UNIT
from bake.surface_window import river_distance


# =============================================================================================================================
# The ground's paint (render.md section 6, R6; docs/current/bake-pipeline.md, "The surface"): paint.bin and paint_classes.bin
# =============================================================================================================================
# paint.bin, RGBA8 at the fine points (8 a cell) over the surface's area and PAINT_MARGIN cells round it:
#   R plate   the room's floor share: 1 inside its blob, 0 PLATE_SOFT units out, the rim wandering by PLATE_NOISE units; it is held to 0 within
#             half a unit of a cell line where the cell across is another terrain (the shader takes the floor's material from the cell's room)
#   G path    the walked routes' distance from their centre line over their half width, / PATH_RANGE (0 the centre, 0.25 the edge, 1 four
#             half widths and more), with an edge noise of PATH_NOISE units. A route is the walks chained through the rooms of a road, a trail or a
#             line of walked rooms (way_routes()), one line from room centre to room centre along the corridors, smoothed (paint_paths()); its
#             half width is its kind's (PATH_HALF, as the shader draws it)
#   B kind    the path's kind and wear, continuous along it (MapPresentation.road()'s rule on the exits' ROAD flags): an unmarked walk 0.075
#             (a field walked every way) to 0.25 (a line of rooms), a ROAD-flagged trail 0.5, a road 0.65, paving 0.9; two ends of different kinds cross-fade over PATH_KIND_FADE units at the corridor's
#             middle (never at a cell line). Earth or stones is the shader's, by the stony class weight
#   A wet     marsh rooms, the banks of water rooms and of the hand's rivers (1 to WET_NEAR units, 0 at WET_FAR, the line wandering)
# paint_ways.bin, RGBA8 at the same points: RG the offset to the nearest route's centre line (128 + WAY_SCALE a unit, east and south), B its half
#   width (32 a unit), A 255 within WAY_REACH units of one. The offset is linear across a route, so the land's bilinear read gives the distance
#   exactly however narrow the path; G read so was up to a unit out between two rows of points (a path's middle at half strength).
# paint_classes.bin, RGBA8 at PAINT_CLASS_TEXELS a cell over the same area: the rooms' terrains as blend weights, r forest, g marsh, b stony
#   (hills half, mountains and rock rooms whole), a brush; grass is what is left. Blurred over about a cell with a noise warp, so that no class
#   ends on a cell line. Snow is the shader's (height, the fine normal, aspect), rock and scree beside it are R3's.
# Deterministic: the lattice noise, fixed tile order, float64 until the one rounding to bytes.
PAINT_MARGIN = 2
PAINT_CLASS_TEXELS = 2
PLATE_SOFT = 1.5
PLATE_NOISE = 0.6
PATH_NOISE = 0.3
PATH_KIND_FADE = 4.0
PATH_HALF = {"road": 2.0, "trail": 1.25, "walk": 1.0}   # half widths (units) by kind, as land_paint.gdshaderinc draws them (hw there)
PATH_SMOOTH = 3.5                # units (samples a unit apart): the sigma a route's centre line is smoothed over
PATH_BEARING = 6.0               # units along a way from a room's centre: the way it leaves the room, to pair ways at a junction
PATH_STRAIGHT = 0.3              # -cos of the turn: two ways at a junction run on as one route turning less than about 107 degrees
PATH_JOIN_REACH = 6.0            # units over which a way ending at a junction bends onto the route through it
PATH_MEANDER = 0.7               # units: how far a route's centre line wanders to either side (half that on a road), by a noise of the place
PATH_MEANDER_HOLD = 5.0          # units from a route's ends over which its wander grows from none
PATH_WIDTH_VARY = 0.22           # a route's half width wanders by this share either way along it, by a noise of the place
PATH_SHARE = 0.7                 # half widths: two ways of one sort share a point inside both this deep (the more worn takes it), not at a soft edge
PATH_CLAIM_KIND = 0.3            # the kind from which a way counts as marked for PATH_CLAIM
PATH_WIDTH_FLOOR = 0.92          # ... but never under this share of its kind's half width
PATH_RUN_OUT_SAMPLES = 5         # units (samples a unit apart) a dead end's path runs on past its room's middle, thinning out
PATH_CLAIM = 2.5                 # units past a route's edge within which the more worn route of two holds a point (no walk's smudge beside a road)
WAY_SCALE = 16.0                 # paint_ways.bin: the offset to the centre line, 128 + WAY_SCALE a unit (about 8 units either way)
WAY_REACH = 6.0                  # units round a path's centre line its offset is written (past its edge and a point, for the land's bilinear read)
PATH_RANGE = 4.0                 # G holds the distance up to four half widths (a trail's edge 2.5 units off its centre: 2.5 points to filter over)
WET_NEAR = 2.5
WET_FAR = 6.0
WET_NOISE = 1.5
CELL_HOLD = 0.5                  # units inside a cell line where a plate's mask is 0 if the cell across differs
PATH_UNMARKED = (0.15, 0.5)      # a walk no ROAD flag marks: its wear, from a field walked every way to a line of rooms


def paint_area(C):
    """The paint's window in the box's fine points (j0, j1, i0, i1), from the owned cells' bounding box and PAINT_MARGIN; None with nothing owned."""
    owned = C.owned
    ys, xs = np.nonzero(owned)
    if not len(xs):
        return None
    cx0, cx1 = max(int(xs.min()) - PAINT_MARGIN, 0), min(int(xs.max()) + PAINT_MARGIN + 1, owned.shape[1])
    cy0, cy1 = max(int(ys.min()) - PAINT_MARGIN, 0), min(int(ys.max()) + PAINT_MARGIN + 1, owned.shape[0])
    return cy0 * FINE, cy1 * FINE, cx0 * FINE, cx1 * FINE


def way_of(ra, rb):
    """MapPresentation.road()'s rule for the walk between two rooms: "road" (both ROAD terrain, or a ROAD exit from a ROAD room), "trail" (a ROAD
    exit elsewhere), or "" (an unmarked walk)."""
    kind = ""
    for r, other in ((ra, rb), (rb, ra)):
        if r is None or other is None:
            continue
        for _direction, targets, flags in r.get("exits", []):
            if other["id"] not in targets:
                continue
            if r["terrain"] == "ROAD" and (other.get("terrain") == "ROAD" or "ROAD" in flags):
                return "road"
            if "ROAD" in flags:
                kind = "trail"
    return kind


def path_kind_of(r, way, wear):
    """B at one end of a path: a trail's wear (0 to 0.5: an unmarked walk 0.075 to 0.25 by `wear`, a ROAD-flagged trail 0.5), 0.65 a road (a
    bridge the way's, a trail at least), 0.9 paving (a city's or a building's room on a marked way)."""
    if r is not None and r.get("kind") == "bridge":
        # a bridge carries the way that crosses it (a trail stays a trail on it: a road's width at a trail's bridge end was a blob, 7658)
        return 0.65 if way == "road" else 0.5
    if way and r is not None and r["terrain"] in ("CITY", "INDOORS"):
        return 0.9
    if way == "road":
        return 0.65
    if way == "trail":
        return 0.5
    return 0.5 * (PATH_UNMARKED[0] + (PATH_UNMARKED[1] - PATH_UNMARKED[0]) * wear)


def wet_room(r):
    return r is not None and (r["terrain"] == "SHALLOW" or bool(MARSH_WORDS.search(r.get("name", ""))))


def painted_walks(C):
    """The walked corridors the ways graph paints: all but those ending on a `level: "way"` pad (socket_bed.lay()). Such a pad adds nothing to the land
    round it: its walk, on the terrain its bed takes from the room, painted a road up to the town's gate, and counted as one more way out of the room
    it wore that room's own path away (117336's stones)."""
    pads = {b for b, r in getattr(C, "beds", {}).items() if r.get("by_way")}
    return [rec for rec in C.corridor_records if rec["a"] not in pads and rec["b"] not in pads]


def _edge_lines(C):
    """The walked pairs as edges of the ways graph: each walk's centre line from the centre of one room's plate along its corridor to the other's
    (global points), its kind along it (a's to the middle, b's after, cross-faded over PATH_KIND_FADE units round the middle of its length), its
    rank (2 a road, 1 a ROAD-flagged trail, 0 an unmarked walk) and whether it is a walk on the water."""
    rooms = {**C.rooms, **C.bridges, **getattr(C, "beds", {})}          # (FEAT.349: an AWAY gem's bed ends its rooms' approaches)
    # how many rooms each room is walked to: a line of rooms (2) wears a trail, a field walked every way (4) only a faint trace
    degree = collections.Counter()
    walks = painted_walks(C)
    for rec in walks:
        degree[rec["a"]] += 1
        degree[rec["b"]] += 1
    lines = []
    # the walked corridors, and the far ways between trail rooms that do not meet (trail_rooms.far_records(), FIX.500: 4920 to 4921)
    far = trail_rooms.far_records(C, way_of)
    for rec in far:
        degree[rec["a"]] += 1
        degree[rec["b"]] += 1
    for rec in walks + far:
        pa, pb = C.plate_by_id.get(rec["a"]), C.plate_by_id.get(rec["b"])
        if pa is None or pb is None:
            continue
        A = np.array([pa["ci"], pa["cj"]], np.float64)
        Bc = np.array([pb["ci"], pb["cj"]], np.float64)
        if rec.get("line") is not None:
            line = rec["line"]
        elif rec.get("touching") or rec.get("seg") is None:
            line = np.array([A, Bc], np.float64)
        else:
            seg = rec["seg"].astype(np.float64)
            line = np.concatenate([A[None], seg, Bc[None]])
        keep = np.concatenate([[True], np.hypot(*np.diff(line, axis=0).T) > 1e-6])
        line = line[keep]
        if len(line) < 2:
            continue
        ra, rb = rooms.get(rec["a"]), rooms.get(rec["b"])
        way = way_of(ra, rb)
        if not way and trail_rooms.trail_room(ra) and trail_rooms.trail_room(rb):
            way = "trail"           # two trail rooms (by their names, FIX.500) walk a trail between them, flagged or not
        lines.append((rec, line, ra, rb, way))
    trail_ends = _trail_ends(lines, rooms)
    edges = []
    for k, (rec, line, ra, rb, way) in enumerate(lines):
        arc = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))]) * UNIT
        L = max(arc[-1], 1e-6)
        wear = float(np.clip(1.0 - (0.5 * (degree[rec["a"]] + degree[rec["b"]]) - 2.0) * 0.5, 0.0, 1.0))
        # a trail room's end of an unmarked walk is a trail's only where the trail runs on (_trail_ends(), FIX.553), fading to the walk
        ka = path_kind_of(ra, way or ("trail" if (k, "a") in trail_ends else ""), wear)
        kb = path_kind_of(rb, way or ("trail" if (k, "b") in trail_ends else ""), wear)
        kind = ka + (kb - ka) * smoothstep(L / 2.0 - PATH_KIND_FADE / 2.0, L / 2.0 + PATH_KIND_FADE / 2.0, arc)
        water = any(r is not None and (r["cls"] == "water" or wet_room(r)) for r in (ra, rb)) and all(r is not None and r.get("kind") != "bridge" for r in (ra, rb))
        edges.append({"a": rec["a"], "b": rec["b"], "line": line, "kind": kind, "rank": 2 if way == "road" else 1 if way == "trail" else 0,
                      "water": bool(water and ra["cls"] == rb["cls"] == "water")})
    return edges


def _trail_ends(lines, rooms):
    """FIX.553 (the user, 2026-11-17: 13709 runs N-S but drew a crossroads): which unmarked walks start as a trail at a trail room's end,
    {(line index, "a" or "b")}. A trail runs between trail rooms and along the ways the game marks (those have `way` already). Where a
    trail ends (a trail room with fewer than two such ways), it joins the other way an exit of it leads to: a walk into a room carrying a
    way (a marked walk of its own, ROAD or CITY terrain) is a trail at both ends, so the trail meets that way as a T (the user,
    2026-11-18: "the trail now has no joining cell, no T junction"). With still one way, the trail runs on along the straightest other
    exit; with none, along its straightest pair of exits (or its one exit: 115023, a trail round the hills among hill rooms). Every other
    exit of a trail room stays a plain walk."""
    at = collections.defaultdict(list)
    for k, (rec, line, ra, rb, way) in enumerate(lines):
        at[rec["a"]].append((k, "a"))
        at[rec["b"]].append((k, "b"))

    def other(x):
        rec = lines[x[0]][0]
        return (rec["b"], "b") if x[1] == "a" else (rec["a"], "a")

    def carries(rid, but):
        r = rooms.get(rid)
        if r is not None and r.get("terrain") in ("ROAD", "CITY"):
            return True
        return any(lines[y[0]][4] for y in at[rid] if y[0] != but)

    def bearing(x):
        line = lines[x[0]][1] if x[1] == "a" else lines[x[0]][1][::-1]
        return _line_bearing(line)

    out = set()
    for rid, ends in at.items():
        if not trail_rooms.trail_room(rooms.get(rid)):
            continue
        marked = [x for x in ends if lines[x[0]][4]]
        plain = [x for x in ends if not lines[x[0]][4]]
        if len(marked) >= 2 or not plain:
            continue
        joins = [x for x in plain if carries(other(x)[0], x[0])]
        for x in joins:
            out.add(x)
            out.add((x[0], other(x)[1]))
        have = marked + joins
        rest = [x for x in plain if x not in joins]
        if len(have) >= 2 or not rest:
            continue
        if have:
            b0 = bearing(have[0])
            out.add(min(rest, key=lambda x: (float(np.dot(b0, bearing(x))), x)))
        elif len(rest) == 1:
            out.add(rest[0])
        else:
            pairs = [(float(np.dot(bearing(x), bearing(y))), x, y) for i, x in enumerate(rest) for y in rest[i + 1:]]
            _, x, y = min(pairs)
            out.update((x, y))
    return out


def _end_bearing(edge, end):
    """The way an edge leaves its room at `end` ("a" or "b"): the unit vector from the room's centre to its line PATH_BEARING units on."""
    return _line_bearing(edge["line"] if end == "a" else edge["line"][::-1])


def _line_bearing(line):
    """The unit vector from a line's first point to its point PATH_BEARING units on."""
    arc = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))]) * UNIT
    at = np.array([np.interp(min(PATH_BEARING, arc[-1]), arc, line[:, 0]), np.interp(min(PATH_BEARING, arc[-1]), arc, line[:, 1])])
    v = at - line[0]
    n = float(np.hypot(*v))
    return v / n if n > 1e-9 else np.zeros(2)


def way_routes(edges):
    """The walked pairs chained into routes (FEAT.55's trails as one line, the user 2026-10-18: "trails are not connected"): at each room the two
    ways that run on through it are one route -- a room walked two ways joins them whatever the turn; at a junction the two most worn ways of
    the same rank (the road through a field's walks), then the straightest pairs (turning less than PATH_STRAIGHT); a walk on the water never
    joins one on land. Returns [[(edge index, forward), ...]] in order along each route, and the pairing {(edge, end): (edge, end)}."""
    at = collections.defaultdict(list)
    for k, e in enumerate(edges):
        at[e["a"]].append((k, "a"))
        at[e["b"]].append((k, "b"))
    partner = {}
    for node in sorted(at, key=int):
        ends = at[node]
        if len(ends) < 2:
            continue
        bearing = {x: _end_bearing(edges[x[0]], x[1]) for x in ends}

        def pair(x, y):
            partner[x] = y
            partner[y] = x
        if len(ends) == 2:
            x, y = ends
            if edges[x[0]]["water"] == edges[y[0]]["water"] and x[0] != y[0]:
                pair(x, y)
            continue
        free = list(ends)
        top = max(edges[x[0]]["rank"] for x in free)
        best = [x for x in free if edges[x[0]]["rank"] == top]
        if top > 0 and len(best) == 2 and edges[best[0][0]]["water"] == edges[best[1][0]]["water"]:
            pair(*best)
            free = [x for x in free if x not in best]
        cands = []
        marked_here = sum(1 for x in ends if edges[x[0]]["rank"] > 0)
        for i in range(len(free)):
            for j in range(i + 1, len(free)):
                x, y = free[i], free[j]
                if edges[x[0]]["water"] != edges[y[0]]["water"] or x[0] == y[0]:
                    continue
                straight = -float(np.dot(bearing[x], bearing[y]))
                if straight < PATH_STRAIGHT:
                    continue
                # a marked way does not run on into a plain walk at a junction of marked ways: it ends there, meeting them as a T
                # (FIX.553, the user 2026-11-18 at 13716: the trail from 13709 ran on into the walk south and stopped short of the
                # track it joins)
                if marked_here >= 2 and min(edges[x[0]]["rank"], edges[y[0]]["rank"]) == 0 < max(edges[x[0]]["rank"], edges[y[0]]["rank"]):
                    continue
                cands.append((-(straight + (0.5 if edges[x[0]]["rank"] == edges[y[0]]["rank"] else 0.0)), i, j))
        used = set()
        for _score, i, j in sorted(cands):
            if i in used or j in used:
                continue
            used.update((i, j))
            pair(free[i], free[j])
    routes, seen = [], set()

    def walk(k, forward):
        route = []
        while k not in seen:
            seen.add(k)
            route.append((k, forward))
            nxt = partner.get((k, "b" if forward else "a"))
            if nxt is None:
                break
            k, forward = nxt[0], nxt[1] == "a"
        return route
    # open routes from their ends, then the loops
    for k in range(len(edges)):
        if k in seen:
            continue
        for end in ("a", "b"):
            if (k, end) not in partner:
                routes.append(walk(k, end == "a"))
                break
    for k in range(len(edges)):
        if k not in seen:
            routes.append(walk(k, True))
    return routes, partner


def _gauss_smooth(P, sigma, closed):
    """P (n x d) smoothed along its length by a Gaussian of `sigma` samples: an open line's ends held (the line mirrored through each end), a
    closed one wrapped."""
    n = len(P)
    r = int(min(math.ceil(3.0 * sigma), max(n - 2, 0)))
    if r < 1 or sigma <= 0:
        return P.copy()
    w = np.exp(-0.5 * (np.arange(-r, r + 1) / sigma) ** 2)
    w /= w.sum()
    if closed:
        Q = np.concatenate([P[-r - 1:-1], P, P[1:r + 1]])
    else:
        Q = np.concatenate([2.0 * P[0] - P[r:0:-1], P, 2.0 * P[-1] - P[-2:-r - 2:-1]])
    out = np.stack([np.convolve(Q[:, c], w, mode="valid") for c in range(P.shape[1])], 1)
    return out


def path_half(kind):
    """A path's half width (units) by its kind, as land_paint.gdshaderinc draws them: a road's and paving's PATH_HALF["road"], a trail's, an
    unmarked walk's."""
    return np.where(kind >= 0.6, PATH_HALF["road"], np.where(kind >= 0.45, PATH_HALF["trail"], PATH_HALF["walk"]))


def _meander(R, K, closed):
    """A route's centre line wandering gently from side to side inside its corridor: along its normal by a noise of the position (so two
    routes over one place wander alike and nothing repeats by cell), PATH_MEANDER units at most (half that on a road), none at its two ends
    (where it meets its room's middle or the route it joins)."""
    if len(R) < 5:
        return R
    d = np.gradient(R, axis=0)
    nrm = np.stack([-d[:, 1], d[:, 0]], 1)
    nrm /= np.maximum(np.hypot(nrm[:, 0], nrm[:, 1])[:, None], 1e-9)
    ux, uy = R[:, 0] * UNIT, R[:, 1] * UNIT
    wander = (value_noise(ux / 23.0 + 11.3, uy / 23.0 + 2.7) - 0.5) * 2.0 + 0.35 * (value_noise(ux / 9.0 + 5.5, uy / 9.0 + 8.8) - 0.5) * 2.0
    amp = PATH_MEANDER * np.where(K >= 0.6, 0.5, 1.0)
    if not closed:
        s = np.arange(len(R), dtype=np.float64)       # units: the samples are a unit apart
        amp = amp * smoothstep(0.0, PATH_MEANDER_HOLD, np.minimum(s, s[::-1]))
    return R + nrm * (wander * amp / UNIT)[:, None]


def _run_out(R, K, taper, at_start):
    """A dead end's run-out: the line carried on PATH_RUN_OUT units past its end (the way it was going), its taper falling from 1 to 0 over
    those units and the last few before the end."""
    if len(R) < 3:
        return R, K, taper
    if at_start:
        R, K, taper = R[::-1], K[::-1], taper[::-1]
    t = R[-1] - R[-3]
    t = t / max(float(np.hypot(*t)), 1e-9)
    extra = R[-1] + t[None, :] * (np.arange(1, PATH_RUN_OUT_SAMPLES + 1) / UNIT)[:, None]
    R = np.concatenate([R, extra])
    K = np.concatenate([K, np.full(PATH_RUN_OUT_SAMPLES, K[-1])])
    s_end = np.concatenate([np.arange(len(taper) - 1, -1, -1).astype(np.float64), -np.arange(1, PATH_RUN_OUT_SAMPLES + 1)])
    # units from the line's old end (negative past it): 1 up to 2 units before it, 0 at the tip of the run-out
    taper = smoothstep(-float(PATH_RUN_OUT_SAMPLES), 2.0, s_end)
    if at_start:
        R, K, taper = R[::-1], K[::-1], taper[::-1]
    return R, K, taper


def paint_paths(C):
    """Every walked route as one painted path (way_routes()): its centre line (global points, a sample a unit), one line through the rooms of a
    road and on across the room lines, smoothed over PATH_SMOOTH units so that it never turns a corner at a room's middle or follows a cell line;
    a way that ends at a junction bends over PATH_JOIN_REACH units onto the route it meets there, so the two join at the room's middle as one
    path. Its half width (units, path_half()) and kind are samples along it; "nodes" the rooms it runs through (global points of their centres)."""
    edges = _edge_lines(C)
    routes, partner = way_routes(edges)
    degree_of = collections.Counter()
    for e in edges:
        degree_of[e["a"]] += 1
        degree_of[e["b"]] += 1
    step = 1.0 / UNIT                       # a unit, in points
    out = []
    node_at = collections.defaultdict(list)    # room -> [(route, sample index)]: where each route passes or ends at it
    for route in routes:
        pts, kinds, nodes = [], [], []
        for k, forward in route:
            e = edges[k]
            line, kind = (e["line"], e["kind"]) if forward else (e["line"][::-1], e["kind"][::-1])
            a, b = (e["a"], e["b"]) if forward else (e["b"], e["a"])
            if pts:
                line, kind = line[1:], kind[1:]
            else:
                nodes.append((a, 0))
            pts.append(line)
            kinds.append(kind)
            nodes.append((b, sum(len(p) for p in pts) - 1))
        P = np.concatenate(pts)
        K = np.concatenate(kinds)
        first, last = route[0], route[-1]
        start_node = edges[first[0]]["a"] if first[1] else edges[first[0]]["b"]
        end_node = edges[last[0]]["b"] if last[1] else edges[last[0]]["a"]
        closed = start_node == end_node and len(route) > 2 and (first[0], "a" if first[1] else "b") in partner
        # resample a unit apart, the rooms' centres kept as samples' places along the arc
        arc = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
        total = arc[-1]
        n = max(int(math.ceil(total / step)), 1)
        s = np.linspace(0.0, total, n + 1)
        R = np.stack([np.interp(s, arc, P[:, 0]), np.interp(s, arc, P[:, 1])], 1)
        KR = np.interp(s, arc, K)
        R = _gauss_smooth(R, PATH_SMOOTH, closed)
        ends = [(start_node, (first[0], "a" if first[1] else "b") in partner), (end_node, (last[0], "b" if last[1] else "a") in partner)]
        R = _meander(R, KR, closed)
        rooms_on = [(rid, int(round(arc[i] / max(total, 1e-9) * n))) for rid, i in nodes]
        taper = np.ones(len(R))
        if not closed and not edges[first[0]]["water"]:
            # a way that ends in its room (no other way of it walked on) runs on a little past the room's middle and thins out there, as a path
            # fades into the ground, rather than stopping in a round cap at the middle (7492: "looks a bit unfinished")
            for which, (rid, joined) in enumerate(ends):
                if joined or degree_of[rid] != 1:
                    continue
                R, KR, taper = _run_out(R, KR, taper, which == 0)
                if which == 0:
                    rooms_on = [(r_, i + PATH_RUN_OUT_SAMPLES) for r_, i in rooms_on]
        rec = {"line": R, "kind": KR, "taper": taper, "water": edges[first[0]]["water"], "nodes": rooms_on, "closed": closed, "ends": ends}
        for rid, i in rooms_on:
            node_at[rid].append((len(out), i))
        out.append(rec)
    # a route's free end at a room another route runs through bends onto it: its end to that route's point nearest the room's centre
    for ri, rec in enumerate(out):
        for which, (rid, joined) in enumerate(rec["ends"]):
            if joined or rec["closed"]:
                continue
            centre = rec["line"][0] if which == 0 else rec["line"][-1]
            best, target = 1e9, None
            for rj, i in node_at[rid]:
                if rj == ri:
                    continue
                other = out[rj]["line"]
                lo, hi = max(i - 12, 0), min(i + 13, len(other))
                d = np.hypot(other[lo:hi, 0] - centre[0], other[lo:hi, 1] - centre[1])
                m = int(d.argmin())
                if d[m] < best:
                    best, target = float(d[m]), other[lo + m]
            if target is None or best < 1e-3:
                continue
            L = rec["line"]
            s = np.arange(len(L)) * UNIT * step if which == 0 else (len(L) - 1 - np.arange(len(L))) * UNIT * step
            wgt = 1.0 - smoothstep(0.0, PATH_JOIN_REACH, s)
            rec["line"] = L + (target - centre)[None, :] * wgt[:, None]
    for rec in out:
        line = rec["line"]
        # the width wanders along the way by the place (two noises of the position, never of the cell or the route), thinning at a run-out
        ux, uy = line[:, 0] * UNIT, line[:, 1] * UNIT
        vary = (1.0 + PATH_WIDTH_VARY * (value_noise(ux / 17.0 + 3.1, uy / 17.0 + 7.3) - 0.5) * 2.0
                + 0.4 * PATH_WIDTH_VARY * (value_noise(ux / 5.3 + 1.9, uy / 5.3 + 4.4) - 0.5) * 2.0)
        # (never narrower than PATH_WIDTH_FLOOR of its kind's: a marked way's middle is always drawn whole, it never breaks)
        vary = np.maximum(vary, PATH_WIDTH_FLOOR)
        half = path_half(rec["kind"]) * vary * (0.2 + 0.8 * rec["taper"])
        reach = float(half.max()) * PATH_RANGE / UNIT + 2
        rec["half"] = half
        rec["bbox"] = (float(line[:, 0].min()) - reach, float(line[:, 1].min()) - reach, float(line[:, 0].max()) + reach, float(line[:, 1].max()) + reach)
    return out


def paint_classes_cells(C):
    """The rooms' terrains per cell of the box (rows north to south) as weights (forest, marsh, stony, brush) and which cells have a room; the cells
    with no room take their neighbours' over up to 3 cells (else none: grass)."""
    rows, cols = C.box["north"] - C.box["south"] + 1, C.box["east"] - C.box["west"] + 1
    val = np.zeros((rows, cols, 4), np.float32)
    known = np.zeros((rows, cols), bool)
    for r in sorted(C.rooms.values(), key=lambda r: (r["w"] * r["h"], int(r["id"])), reverse=True):
        w, s, ww, hh = r["rect"]
        t = r["terrain"]
        v = (1.0 if t == "FOREST" else 0.0, 1.0 if wet_room(r) else 0.0,
             1.0 if (r["cls"] == "rock" or t == "MOUNTAINS") else trail_rooms.hills_stony(r) if t == "HILLS" else 0.0, 1.0 if t == "BRUSH" else 0.0)
        xs = range(int(math.floor(w + 0.5 + 1e-9)), int(math.ceil(w + ww - 0.5 - 1e-9)) + 1)
        ys = range(int(math.floor(s + 0.5 + 1e-9)), int(math.ceil(s + hh - 0.5 - 1e-9)) + 1)
        for x in xs:
            for y in ys:
                cx, cy = x - C.box["west"], C.box["north"] - y
                if 0 <= cx < cols and 0 <= cy < rows:
                    val[cy, cx] = v
                    known[cy, cx] = True
    for _ in range(3):
        p = np.pad(val, ((1, 1), (1, 1), (0, 0)))
        pk = np.pad(known, 1).astype(np.float32)
        num = sum(p[1 + dy:1 + dy + rows, 1 + dx:1 + dx + cols] * pk[1 + dy:1 + dy + rows, 1 + dx:1 + dx + cols, None] for dy in (-1, 0, 1) for dx in (-1, 0, 1))
        den = sum(pk[1 + dy:1 + dy + rows, 1 + dx:1 + dx + cols] for dy in (-1, 0, 1) for dx in (-1, 0, 1))
        new = (~known) & (den > 0)
        val = np.where(new[..., None], num / np.maximum(den, 1)[..., None], val)
        known = known | new
    return val, known


def paint_classes(C, area):
    """paint_classes.bin over the paint's area: the cells' weights read at a point warped by the lattice noise (+-6 units), at 4 units a sample, a
    blur of about a cell, then the mean of 2 x 2 samples (8 units, PAINT_CLASS_TEXELS a cell). uint8 rows x columns x 4."""
    j0, j1, i0, i1 = area
    cells, _ = paint_classes_cells(C)
    sub = 2                                     # samples a texel
    per = PAINT_CLASS_TEXELS * sub              # samples a cell
    rows = (j1 - j0) // FINE * per
    cols = (i1 - i0) // FINE * per
    cy0, cx0 = j0 // FINE, i0 // FINE
    J, I = np.meshgrid(np.arange(rows), np.arange(cols), indexing="ij")
    # in cells of the box from its north-west corner (a cell's middle at +0.5), and units for the noise
    gx = cx0 + (I + 0.5) / per
    gy = cy0 + (J + 0.5) / per
    ux, uy = gx * 16.0, gy * 16.0
    wx = (value_noise(ux / 23.0 + 5.3, uy / 23.0 + 2.9) - 0.5) * 2.0 * 6.0 + (value_noise(ux / 9.0 + 1.7, uy / 9.0 + 8.1) - 0.5) * 2.0 * 2.0
    wy = (value_noise(ux / 23.0 + 9.7, uy / 23.0 + 4.4) - 0.5) * 2.0 * 6.0 + (value_noise(ux / 9.0 + 6.2, uy / 9.0 + 0.3) - 0.5) * 2.0 * 2.0
    sx = np.clip(np.floor(gx + wx / 16.0).astype(np.int64), 0, cells.shape[1] - 1)
    sy = np.clip(np.floor(gy + wy / 16.0).astype(np.int64), 0, cells.shape[0] - 1)
    out = np.zeros((rows // sub, cols // sub, 4), np.uint8)
    for c in range(4):
        v = cells[sy, sx, c].astype(np.float64)
        v = blur(v, 1, passes=3)                # radius 1 sample (4 units) three times: sigma about 5.7 units
        v = v.reshape(rows // sub, sub, cols // sub, sub).mean(axis=(1, 3))
        out[..., c] = np.clip(np.round(v * 255.0), 0, 255).astype(np.uint8)
    return out


def plate_share(C, p, r, X, Y, x0, y0, noise):
    """R of paint.bin for one plate at the points X, Y (window frame; the window's corner x0, y0 in the box's points): 1 inside its blob, 0
    PLATE_SOFT units out, the rim wandering by `noise`; held to 0 within CELL_HOLD of a cell line of its room's rect where the cell across
    holds another terrain (or none); the points round its centre whole (centre_points(), as the land's plates hold them), so a plate a
    quarter cell thin still reads its own floor at its middle. Returns (its signed distance with the noise, the share)."""
    cx0, cy0 = p["ci"] - x0, p["cj"] - y0
    dx, dy = (X - cx0) * UNIT, -(Y - cy0) * UNIT
    sd = plate_sd(p, dx, dy) + noise
    m = 1.0 - smoothstep(0.0, PLATE_SOFT, sd)
    # the cell lines round the room's rect where the cell across holds another terrain (or none)
    if r is not None:
        w, s, ww, hh = r["rect"]
        hold = np.ones_like(m)
        ex = east_cells(C.box, X + x0)      # east, in cells
        ny = north_cells(C.box, Y + y0)     # north, in cells
        for side, inside, across in (("w", ex - w, (w - 0.25, r["cy"])), ("e", w + ww - ex, (w + ww + 0.25, r["cy"])),
                                     ("s", ny - s, (r["cx"], s - 0.25)), ("n", s + hh - ny, (r["cx"], s + hh + 0.25))):
            other = C.index.at(across[0], across[1], skip=r["id"])
            if other is not None and other["terrain"] == r["terrain"]:
                continue
            hold = np.minimum(hold, smoothstep(CELL_HOLD / 16.0, (CELL_HOLD + 1.0) / 16.0, inside))
        m = m * hold
    return sd, np.where(centre_points(X, Y, cx0, cy0), 1.0, m)


def paint_tile(job):
    """One tile of paint.bin: (j0, j1, i0, i1) in the box's points, the plates and paths near it. Returns (window, uint8 rows x columns x 4)."""
    C = ctx.fork_context()                  # a pool job: the context its forked process inherited
    (y0, y1, x0, x1), plate_ids, path_ids = job
    H, W = y1 - y0, x1 - x0
    J, I = np.meshgrid(np.arange(y0, y1), np.arange(x0, x1), indexing="ij")
    ux, uy = I * UNIT, J * UNIT
    # R: the plates, the rim wandering; held off a cell line where the cell across is another terrain
    plate = np.zeros((H, W))
    wet_sd = np.full((H, W), np.inf)
    rim_noise = (value_noise(ux / 3.1 + 0.7, uy / 3.1 + 4.2) - 0.5) * 2.0 * PLATE_NOISE
    for k in plate_ids:
        p = C.plates[k]
        if p["kind"] == "bridge":
            continue
        r = C.rooms.get(p["id"])
        reach = int(math.ceil(p["reach"] / UNIT)) + 2
        cx0, cy0 = p["ci"] - x0, p["cj"] - y0
        xa, xb = max(int(math.floor(cx0)) - reach, 0), min(int(math.floor(cx0)) + reach + 2, W)
        ya, yb = max(int(math.floor(cy0)) - reach, 0), min(int(math.floor(cy0)) + reach + 2, H)
        if xa >= xb or ya >= yb:
            continue
        X, Y = np.meshgrid(np.arange(xa, xb), np.arange(ya, yb))
        sd, m = plate_share(C, p, r, X, Y, x0, y0, rim_noise[ya:yb, xa:xb])
        sub = plate[ya:yb, xa:xb]
        np.maximum(sub, m, out=sub)
        if r is not None and (r["cls"] == "water" or wet_room(r)):
            ws = wet_sd[ya:yb, xa:xb]
            np.minimum(ws, sd if r["cls"] == "water" else sd - WET_FAR, out=ws)
    # G, B: the paths
    dist = np.full((H, W), np.inf)                 # over the half width
    kind = np.zeros((H, W))
    # paint_ways.bin: the offset (units, east and south) from each point to the nearest centre line, exact to the segment, so that the land's
    # bilinear read of it gives the distance to a path a fraction of a point wide (the distance itself read so is a unit out in the middle of
    # a path between two rows of points: a trail 2.5 units wide painted at half strength, gone where its noise was against it), and its half width
    geo = np.full((H, W), np.inf)
    offset = np.zeros((H, W, 2))
    geo_half = np.zeros((H, W))
    edge_noise = (value_noise(ux / 2.7 + 3.3, uy / 2.7 + 9.1) - 0.5) * 2.0 * PATH_NOISE
    for k in path_ids:
        pth = C.paint_paths[k]
        line, half, pk = pth["line"], pth["half"], pth["kind"]
        reach = max(float(half.max()) * PATH_RANGE, WAY_REACH) / UNIT + 2
        xa, xb = max(int(line[:, 0].min() - reach) - x0, 0), min(int(line[:, 0].max() + reach) + 2 - x0, W)
        ya, yb = max(int(line[:, 1].min() - reach) - y0, 0), min(int(line[:, 1].max() + reach) + 2 - y0, H)
        if xa >= xb or ya >= yb:
            continue
        Px = (np.arange(xa, xb) + x0).astype(np.float64)
        Py = (np.arange(ya, yb) + y0).astype(np.float64)
        PX, PY = np.meshgrid(Px, Py)
        px, py = PX.ravel(), PY.ravel()
        en = edge_noise[ya:yb, xa:xb].ravel()
        best = np.full(len(px), np.inf)
        bk = np.zeros(len(px))
        near = np.full(len(px), np.inf)
        ni = np.zeros(len(px), np.int64)
        for s0 in range(0, len(line), 256):
            part = slice(s0, s0 + 256)
            gd = np.hypot(px[:, None] - line[part, 0][None, :], py[:, None] - line[part, 1][None, :]) * UNIT
            dd = (gd + en[:, None]) / half[part][None, :]
            a = dd.argmin(1)
            v = dd[np.arange(len(px)), a]
            take = v < best
            best[take] = v[take]
            bk[take] = pk[part][a[take]]
            g = gd.argmin(1)
            gv = gd[np.arange(len(px)), g]
            take = gv < near
            near[take] = gv[take]
            ni[take] = g[take] + s0
        # the nearest point of the line itself: on the segments either side of the nearest sample
        foot = line[ni].copy()
        fd = np.full(len(px), np.inf)
        for lo in (ni - 1, ni):
            ok = (lo >= 0) & (lo + 1 < len(line))
            l0, l1 = line[np.clip(lo, 0, len(line) - 1)], line[np.clip(lo + 1, 0, len(line) - 1)]
            dv = l1 - l0
            t = np.clip(((px - l0[:, 0]) * dv[:, 0] + (py - l0[:, 1]) * dv[:, 1]) / np.maximum((dv * dv).sum(1), 1e-12), 0.0, 1.0)
            q = l0 + dv * t[:, None]
            qd = np.hypot(px - q[:, 0], py - q[:, 1])
            better = ok & (qd < fd)
            foot[better] = q[better]
            fd[better] = qd[better]
        fd = np.where(np.isfinite(fd), fd, near / UNIT)
        off = np.stack([(foot[:, 0] - px) * UNIT, (foot[:, 1] - py) * UNIT], 1).reshape(PX.shape + (2,))
        best = best.reshape(PX.shape)
        bk = bk.reshape(PX.shape)
        if pth["water"]:
            # a river walked from water room to water room: its banks run along the walk, not in beads round the rooms' plates
            ws = wet_sd[ya:yb, xa:xb]
            np.minimum(ws, (best - 1.0) * float(half.mean()) + 2.0, out=ws)
        sub_d, sub_k = dist[ya:yb, xa:xb], kind[ya:yb, xa:xb]
        # Each point takes one route: the nearest (over its half width); where two claim it (inside both, or for a marked way and an
        # unmarked one within PATH_CLAIM units past the edges of both: a junction, a crossing) the more worn, so a walk ending on a road is never painted over the road nor beside it (the
        # smudges at 104716: the land's bilinear read mixed the road's kind with the walk's into a trail's), and its distance, kind and
        # offset all come from that one route (the shader reads them together).
        here_half = half[ni].reshape(PX.shape)
        here_geo = (fd * UNIT).reshape(PX.shape)
        # (a claim only between a marked way and an unmarked one, whose kinds mixed are a trail's; two of one sort share a point inside both)
        # (a way fading from a trail into a walk counts as marked down to PATH_CLAIM_KIND, so its fade is never claimed off it at a junction)
        mixed = (bk >= PATH_CLAIM_KIND) != (sub_k >= PATH_CLAIM_KIND)
        both = np.where(mixed, (here_geo < here_half + PATH_CLAIM) & (geo[ya:yb, xa:xb] < geo_half[ya:yb, xa:xb] + PATH_CLAIM), (best < PATH_SHARE) & (sub_d < PATH_SHARE))
        take = np.where(both, (bk > sub_k + 1e-9) | ((np.abs(bk - sub_k) <= 1e-9) & (best < sub_d)), best < sub_d)
        sub_k[take] = bk[take]
        sub_d[take] = best[take]
        offset[ya:yb, xa:xb][take] = off[take]
        geo_half[ya:yb, xa:xb][take] = here_half[take]
        sub_g = geo[ya:yb, xa:xb]
        sub_g[take] = here_geo[take]
    path = np.clip(dist / PATH_RANGE, 0.0, 1.0)
    path = np.where(np.isfinite(dist), path, 1.0)
    # A: the wet: marsh rooms' plates and cells, the banks of the water rooms and the hand's rivers
    wet_line = wet_sd + (value_noise(ux / 4.3 + 7.7, uy / 4.3 + 1.1) - 0.5) * 2.0 * WET_NOISE
    wet = 1.0 - smoothstep(WET_NEAR, WET_FAR, wet_line)
    if C.rivers:
        XX, YY = np.meshgrid(np.arange(W), np.arange(H))
        rd = river_distance(C, XX, YY, y0, x0)
        rd = rd + (value_noise(ux / 4.3 + 2.2, uy / 4.3 + 6.6) - 0.5) * 2.0 * WET_NOISE
        wet = np.maximum(wet, 1.0 - smoothstep(WET_NEAR, WET_FAR, rd))
    cls = C.paint_class_fine[y0 - C.paint_area[0]:y1 - C.paint_area[0], x0 - C.paint_area[2]:x1 - C.paint_area[2]]
    wet = np.maximum(wet, smoothstep(0.35, 0.75, cls))
    out = np.stack([plate, path, kind, wet], axis=-1)
    ways = np.zeros((H, W, 4))
    held = np.isfinite(geo)
    ways[..., 0] = np.where(held, 128.0 + offset[..., 0] * WAY_SCALE, 255.0)
    ways[..., 1] = np.where(held, 128.0 + offset[..., 1] * WAY_SCALE, 255.0)
    ways[..., 2] = np.where(held, geo_half * 32.0, 0.0)
    ways[..., 3] = np.where(held, 255.0, 0.0)
    return (y0, y1, x0, x1), np.clip(np.round(out * 255.0), 0, 255).astype(np.uint8), np.clip(np.round(ways), 0, 255).astype(np.uint8)


def paint_cells(C, area):
    """The paint's window as cells [west, south, east, north] (inclusive), from paint_area()'s points."""
    j0, j1, i0, i1 = area
    return [C.box["west"] + i0 // FINE, C.box["north"] - (j1 // FINE - 1), C.box["west"] + i1 // FINE - 1, C.box["north"] - j0 // FINE]


def paint_classes_layer(C):
    """paint_classes.bin's array alone (uint8 rows x columns x 4) over paint_area(), with the window's cells: what the surface makes. The planes
    stage reads and changes the classes, so they are written before it; paint.bin and paint_ways.bin, which stand on the plates the planes stage
    moves, are made after it (paint_layers(), bake/paint_stage.py; BAKE.3 step 2b). None with nothing owned."""
    t = time.time()
    area = paint_area(C)
    if area is None:
        return None
    classes = paint_classes(C, area)
    return {"classes": classes, "area": area, "cells": paint_cells(C, area), "seconds": round(time.time() - t, 1)}


def paint_layers(C, workers, say=log, plates_of=None, pieces=None):
    """paint.bin's and paint_ways.bin's arrays (uint8 rows x columns x 4 each) over paint_area(), the classes they stand on (the wet) and their
    document for world.json. `plates_of`: {(tile row, tile column): [index into C.plates]}, the plates by tile (default C.reg's). `pieces`
    (bake/paint_tiles.py PaintPieces, FEAT.517): the tiles as pieces in the store, painted again only where a piece they read changed."""
    from bake.shared.common import Clock
    clock = Clock()                 # FEAT.223 J0: the parts as durations, one line at the end
    t = time.time()
    area = paint_area(C)
    if area is None:
        return None
    C.paint_area = area
    clock.lap("paint_area")
    j0, j1, i0, i1 = area
    classes = paint_classes(C, area)
    clock.lap("paint_classes")
    # the classes' marsh weight at the fine points (bilinear), for the wet
    k = FINE // PAINT_CLASS_TEXELS
    fi = (np.arange(i1 - i0) + 0.5) / k - 0.5
    fj = (np.arange(j1 - j0) + 0.5) / k - 0.5
    FJ, FI = np.meshgrid(fj, fi, indexing="ij")
    C.paint_class_fine = bilinear(classes[..., 1].astype(np.float32) / 255.0, FI, FJ).astype(np.float32)
    C.paint_paths = paint_paths(C)
    clock.lap("paint_paths")
    # the paths by tile (the plates have their index already)
    path_reg = collections.defaultdict(list)
    for n, pth in enumerate(C.paint_paths):
        a, b, c, d = tiles_of(pth["bbox"], 0)
        for ty in range(c, d + 1):
            for tx in range(a, b + 1):
                path_reg[(ty, tx)].append(n)
    jobs = []
    for ty in range(j0 // ctx.CORE, (j1 - 1) // ctx.CORE + 1):
        for tx in range(i0 // ctx.CORE, (i1 - 1) // ctx.CORE + 1):
            win = (max(ty * ctx.CORE, j0), min((ty + 1) * ctx.CORE, j1), max(tx * ctx.CORE, i0), min((tx + 1) * ctx.CORE, i1))
            plates = sorted(set(plates_of.get((ty, tx), ())) if plates_of is not None else set(C.reg[(ty, tx)]["plates"]) if (ty, tx) in C.reg else set())
            jobs.append((win, plates, sorted(path_reg.get((ty, tx), []))))
    clock.lap("tile jobs")
    paint = np.zeros((j1 - j0, i1 - i0, 4), np.uint8)
    paint[..., 1] = 255
    ways = np.zeros((j1 - j0, i1 - i0, 4), np.uint8)
    ways[..., 0:2] = 255
    todo = jobs if pieces is None else pieces.plan(C, jobs)
    for (y0, y1, x0, x1), block, way_block in (pieces.replayed if pieces is not None else ()):
        paint[y0 - j0:y1 - j0, x0 - i0:x1 - i0] = block
        ways[y0 - j0:y1 - j0, x0 - i0:x1 - i0] = way_block
    if todo:
        with piece_runner.pooled(workers, "paint_tiles", isolate=True) as pool:
            for (y0, y1, x0, x1), block, way_block in pool.imap(paint_tile, todo, chunksize=4):
                paint[y0 - j0:y1 - j0, x0 - i0:x1 - i0] = block
                ways[y0 - j0:y1 - j0, x0 - i0:x1 - i0] = way_block
                if pieces is not None:
                    pieces.solved((y0, y1, x0, x1), block, way_block)
    if pieces is not None:
        pieces.finish()
    clock.lap("paint tiles")
    seconds = round(time.time() - t, 1)
    stats = paint_stats(paint, area)
    clock.lap("paint_stats")
    say(clock.line("paint_layers (%d tiles)" % len(jobs)))
    say("  paint: %d x %d points, %d paths, %.1fs; edges on cell lines %.2f x uniform (plate), %.2f x (path)" % (
        paint.shape[1], paint.shape[0], len(C.paint_paths), seconds, stats["plate_affinity"], stats["path_affinity"]))
    cells = paint_cells(C, area)
    return {"paint": paint, "ways": ways, "classes": classes, "area": area, "cells": cells, "seconds": seconds, "stats": stats}


def paint_stats(paint, area):
    """The cell-line affinity of the paint's edges (render.md R6's check, as the steep points' affinity): of the points where the plate mask or
    the path crosses 0.5 (a sign change to the east or south), the share within a unit of a cell line, over that share for points spread evenly
    (1 - (14/16)^2 = 0.234). About 1 is no affinity."""
    j0, j1, i0, i1 = area
    uniform = 1.0 - (14.0 / 16.0) ** 2
    out = {}
    for name, c in (("plate", 0), ("path", 1)):
        a = paint[..., c] >= 128
        e = np.zeros_like(a)
        e[:, :-1] |= a[:, :-1] != a[:, 1:]
        e[:-1, :] |= a[:-1, :] != a[1:, :]
        jj, ii = np.nonzero(e)
        if not len(ii):
            out[name + "_affinity"] = 0.0
            continue
        # a point's place in its cell in units (the cell's west / north edge at 0), the edge between it and the next point half a point on
        px = ((ii + i0 + 1.0) % FINE) * UNIT
        py = ((jj + j0 + 1.0) % FINE) * UNIT
        near = (np.minimum(px, 16.0 - px) <= 1.0) | (np.minimum(py, 16.0 - py) <= 1.0)
        out[name + "_affinity"] = round(float(near.mean()) / uniform, 3)
        out[name + "_edges"] = int(len(ii))
    return out
