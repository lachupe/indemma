"""The paint step's layers (paint.bin and paint_ways.bin, after the planes stage): routes, ways, the painted tiles; the classes they stand on are the surface's (bake/surface/paint_classes.py)."""
from __future__ import annotations

import collections
import math
import time

import numpy as np

from bake.paint import secret_walks, site_roads
from bake.paint.secret_walks import pair_of
from bake.rooms import trail_rooms
from bake.shared import ctx
from bake.shared.common import log
from bake.shared import piece_runner
from bake.shared.ctx import tiles_of
from bake.shared.grid import FINE, east_cells, north_cells
from bake.shared.noise import smoothstep, value_noise
from bake.shared.surface_math import bilinear
from bake.surface.paint_classes import PAINT_CLASS_TEXELS, paint_area, paint_cells, paint_classes, wet_room
from bake.surface.surface_plates import centre_points, plate_sd
from bake.shared.surface_recipe import UNIT
from bake.surface.surface_window import river_distance


PLATE_SOFT = 1.5
PLATE_NOISE = 0.6
PATH_NOISE = 0.3
PATH_KIND_FADE = 4.0
PATH_HALF = {"road": 2.0, "trail": 1.25, "walk": 1.0}
PATH_SMOOTH = 3.5
PATH_BEARING = 6.0
PATH_STRAIGHT = 0.3
PATH_JOIN_REACH = 6.0
PATH_MEANDER = 0.7
PATH_MEANDER_HOLD = 5.0
PATH_WIDTH_VARY = 0.22
PATH_SHARE = 0.7
PATH_CLAIM_KIND = 0.3
PATH_WIDTH_FLOOR = 0.92
PATH_RUN_OUT_SAMPLES = 5
PATH_CLAIM = 2.5
WAY_SCALE = 16.0
WAY_REACH = 6.0
PATH_RANGE = 4.0
WET_NEAR = 2.5
WET_FAR = 6.0
WET_NOISE = 1.5
CELL_HOLD = 0.5
PATH_UNMARKED = (0.15, 0.5)
PATH_WALL = (0.7, 1.0)


def way_of(ra, rb):
    """MapPresentation.road()'s rule for the walk between two rooms: "road" (both ROAD terrain, or a ROAD exit from a ROAD room), "trail" (a ROAD
    exit elsewhere), or "" (an unmarked walk)."""
    kind = ""
    for r, other in ((ra, rb), (rb, ra)):
        if r is None or other is None:
            continue
        for direction, targets, flags in r.get("exits", []):
            if other["id"] not in targets:
                continue
            if r["terrain"] == "ROAD" and (other.get("terrain") == "ROAD" or "ROAD" in flags):
                return "road"
            if "ROAD" in flags or (direction in r.get("trodden", ()) and r["terrain"] in trail_rooms.TRAIL_TERRAINS):
                kind = "trail"
    return kind


def path_kind_of(r, way, wear):
    """B at one end of a path: a trail's wear (0 to 0.5: an unmarked walk 0.075 to 0.25 by `wear`, a ROAD-flagged trail 0.5), 0.65 a road (a
    bridge the way's, a trail at least), 0.9 paving (a city's or a building's room on a marked way)."""
    if r is not None and r.get("kind") == "bridge":
        return 0.65 if way == "road" else 0.5
    if way and r is not None and r["terrain"] in ("CITY", "INDOORS"):
        return 0.9
    if way == "road":
        return 0.65
    if way == "trail":
        return 0.5
    return 0.5 * (PATH_UNMARKED[0] + (PATH_UNMARKED[1] - PATH_UNMARKED[0]) * wear)


def painted_walks(C):
    """The walked corridors the ways graph paints: all but the unmarked walks onto a `level: "way"` pad (socket_bed.lay()). Such a pad adds nothing to the
    land round it, and its walk, counted as one more way out of the room, wore that room's own path away (117336's stones). A road the map leads
    into the site (site_roads.roads_into()) is painted up to its entrance."""
    pads = {b for b, r in getattr(C, "beds", {}).items() if r.get("by_way")}
    return [rec for rec in C.corridor_records if (rec["a"] not in pads and rec["b"] not in pads) or frozenset((rec["a"], rec["b"])) in C.site_roads]


def _edge_lines(C):
    """The walked pairs as edges of the ways graph: each walk's centre line from the centre of one room's plate along its corridor to the other's
    (global points), its kind along it (a's to the middle, b's after, cross-faded over PATH_KIND_FADE units round the middle of its length), its
    rank (2 a road, 1 a ROAD-flagged trail, 0 an unmarked walk), whether it is a walk on the water, and the end ("a" or "b") where it `stops` at a
    site's entrance (site_roads.py), if one does."""
    rooms = {**C.rooms, **C.bridges, **getattr(C, "beds", {})}
    degree = collections.Counter()
    walks = painted_walks(C)
    for rec in walks:
        degree[rec["a"]] += 1
        degree[rec["b"]] += 1
    lines, stops = [], []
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
        road = C.site_roads.get(frozenset((rec["a"], rec["b"])))
        if road is not None:
            ra = rb = rooms[road["room"]]
            way = road["way"]
            line = site_roads.ended(line, road) if rec["b"] == road["bed"] else site_roads.ended(line[::-1], road)[::-1]
        if not way and trail_rooms.trail_room(ra) and trail_rooms.trail_room(rb):
            way = "trail"
        lines.append((rec, line, ra, rb, way))
        stops.append(None if road is None else "b" if rec["b"] == road["bed"] else "a")
    trail_ends = _trail_ends(lines, rooms)
    edges = []
    for k, (rec, line, ra, rb, way) in enumerate(lines):
        arc = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))]) * UNIT
        L = max(arc[-1], 1e-6)
        wear = float(np.clip(1.0 - (0.5 * (degree[rec["a"]] + degree[rec["b"]]) - 2.0) * 0.5, 0.0, 1.0))
        ka = path_kind_of(ra, way or ("trail" if (k, "a") in trail_ends else ""), wear)
        kb = path_kind_of(rb, way or ("trail" if (k, "b") in trail_ends else ""), wear)
        kind = ka + (kb - ka) * smoothstep(L / 2.0 - PATH_KIND_FADE / 2.0, L / 2.0 + PATH_KIND_FADE / 2.0, arc)
        water = any(r is not None and (r["cls"] == "water" or wet_room(r)) for r in (ra, rb)) and all(r is not None and r.get("kind") != "bridge" for r in (ra, rb))
        edges.append({"a": rec["a"], "b": rec["b"], "line": line, "kind": kind, "rank": 2 if way == "road" else 1 if way == "trail" else 0,
                      "water": bool(water and ra["cls"] == rb["cls"] == "water"), "stops": stops[k]})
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
    joins one on land, and one that stops at a site's entrance joins none there and is walked towards it. Returns [[(edge index, forward), ...]] in
    order along each route, and the pairing {(edge, end): (edge, end)}."""
    at = collections.defaultdict(list)
    for k, e in enumerate(edges):
        for end in ("a", "b"):
            if e["stops"] != end:
                at[e[end]].append((k, end))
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
    for k in sorted(range(len(edges)), key=lambda k: edges[k]["stops"] is not None):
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
        s = np.arange(len(R), dtype=np.float64)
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
    taper = smoothstep(-float(PATH_RUN_OUT_SAMPLES), 2.0, s_end)
    if at_start:
        R, K, taper = R[::-1], K[::-1], taper[::-1]
    return R, K, taper


def _cuts(pairs, at, last, secret):
    ends = [0] + list(at[1:-1]) + [last]
    return [(ends[k], ends[k + 1], pair) for k, pair in enumerate(pairs) if pair in secret]


def laid_paths(paths, laid=frozenset()):
    out = []
    for path in paths:
        gone = [(first, last) for first, last, pair in path["cuts"] if pair not in laid]
        if not gone:
            out.append(path)
            continue
        link = np.ones(len(path["line"]) - 1, bool)
        for first, last in gone:
            link[first:last] = False
        if not link.any():
            out.append(None)
            continue
        on = np.zeros(len(path["line"]), bool)
        on[:-1] |= link
        on[1:] |= link
        out.append(dict(path, on=on, link=link))
    return out


def paint_paths(C):
    """Every walked route as one painted path (way_routes()): its centre line (global points, a sample a unit), one line through the rooms of a
    road and on across the room lines, smoothed over PATH_SMOOTH units so that it never turns a corner at a room's middle or follows a cell line;
    a way that ends at a junction bends over PATH_JOIN_REACH units onto the route it meets there, so the two join at the room's middle as one
    path, and one that stops at a site's entrance keeps its whole width to its end there. Its half width (units, path_half()) and kind are samples
    along it; "nodes" the rooms it runs through (global points of their centres)."""
    edges = _edge_lines(C)
    secret = getattr(C, "secret_pairs", {})
    routes, partner = way_routes(edges)
    degree_of = collections.Counter()
    for e in edges:
        degree_of[e["a"]] += 1
        degree_of[e["b"]] += 1
    step = 1.0 / UNIT
    out = []
    node_at = collections.defaultdict(list)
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
        arc = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
        total = arc[-1]
        n = max(int(math.ceil(total / step)), 1)
        s = np.linspace(0.0, total, n + 1)
        R = np.stack([np.interp(s, arc, P[:, 0]), np.interp(s, arc, P[:, 1])], 1)
        KR = np.interp(s, arc, K)
        R = _gauss_smooth(R, PATH_SMOOTH, closed)
        tips = [(start_node, first[0], "a" if first[1] else "b"), (end_node, last[0], "b" if last[1] else "a")]
        ends = [(node, (k, end) in partner or edges[k]["stops"] == end) for node, k, end in tips]
        R = _meander(R, KR, closed)
        rooms_on = [(rid, int(round(arc[i] / max(total, 1e-9) * n))) for rid, i in nodes]
        taper = np.ones(len(R))
        if not closed and not edges[first[0]]["water"]:
            for which, (rid, joined) in enumerate(ends):
                if joined or degree_of[rid] != 1:
                    continue
                R, KR, taper = _run_out(R, KR, taper, which == 0)
                if which == 0:
                    rooms_on = [(r_, i + PATH_RUN_OUT_SAMPLES) for r_, i in rooms_on]
        cuts = _cuts([pair_of(edges[k]["a"], edges[k]["b"]) for k, _ in route], [i for _rid, i in rooms_on], len(R) - 1, secret)
        rec = {"line": R, "kind": KR, "taper": taper, "water": edges[first[0]]["water"], "nodes": rooms_on, "closed": closed, "ends": ends, "cuts": cuts}
        for rid, i in rooms_on:
            if not any(node == rid and edges[k]["stops"] == end for node, k, end in tips):
                node_at[rid].append((len(out), i))
        out.append(rec)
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
        ux, uy = line[:, 0] * UNIT, line[:, 1] * UNIT
        vary = (1.0 + PATH_WIDTH_VARY * (value_noise(ux / 17.0 + 3.1, uy / 17.0 + 7.3) - 0.5) * 2.0
                + 0.4 * PATH_WIDTH_VARY * (value_noise(ux / 5.3 + 1.9, uy / 5.3 + 4.4) - 0.5) * 2.0)
        vary = np.maximum(vary, PATH_WIDTH_FLOOR)
        half = path_half(rec["kind"]) * vary * (0.2 + 0.8 * rec["taper"])
        reach = float(half.max()) * PATH_RANGE / UNIT + 2
        rec["half"] = half
        rec["bbox"] = (float(line[:, 0].min()) - reach, float(line[:, 1].min()) - reach, float(line[:, 0].max()) + reach, float(line[:, 1].max()) + reach)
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
    if r is not None:
        w, s, ww, hh = r["rect"]
        hold = np.ones_like(m)
        ex = east_cells(C.box, X + x0)
        ny = north_cells(C.box, Y + y0)
        for side, inside, across in (("w", ex - w, (w - 0.25, r["cy"])), ("e", w + ww - ex, (w + ww + 0.25, r["cy"])),
                                     ("s", ny - s, (r["cx"], s - 0.25)), ("n", s + hh - ny, (r["cx"], s + hh + 0.25))):
            other = C.index.at(across[0], across[1], skip=r["id"])
            if other is not None and other["terrain"] == r["terrain"]:
                continue
            hold = np.minimum(hold, smoothstep(CELL_HOLD / 16.0, (CELL_HOLD + 1.0) / 16.0, inside))
        m = m * hold
    return sd, np.where(centre_points(X, Y, cx0, cy0), 1.0, m)


def wall_share(land, i, j, across_i, across_j):
    """How far the land at the global points (i, j) is a wall beside a way: 0 where its slope across the way is under PATH_WALL[0], 1 from
    PATH_WALL[1] on (rise over run). `land`: the box's fine grid; (across_i, across_j): the unit normal of the way's line there, so a way
    that climbs along its own line is on no wall. The slope spans two points each way, so paint_tile() holds a way's own middle (the points
    within half a point of its line) off any wall: a flat way at a wall's foot would otherwise lose it."""
    rows, columns = land.shape
    east = (land[j, np.minimum(i + 1, columns - 1)].astype(np.float64) - land[j, np.maximum(i - 1, 0)]) / (2.0 * UNIT)
    south = (land[np.minimum(j + 1, rows - 1), i].astype(np.float64) - land[np.maximum(j - 1, 0), i]) / (2.0 * UNIT)
    return smoothstep(PATH_WALL[0], PATH_WALL[1], np.abs(east * across_i + south * across_j))


def paint_tile(job):
    """One tile of paint.bin: (j0, j1, i0, i1) in the box's points, the plates and paths near it. Returns (window, uint8 rows x columns x 4)."""
    C = ctx.fork_context()
    (y0, y1, x0, x1), plate_ids, path_ids = job[:3]
    paths = laid_paths([C.paint_paths[k] for k in path_ids], job[3] if len(job) > 3 else frozenset())
    H, W = y1 - y0, x1 - x0
    J, I = np.meshgrid(np.arange(y0, y1), np.arange(x0, x1), indexing="ij")
    ux, uy = I * UNIT, J * UNIT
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
    dist = np.full((H, W), np.inf)
    kind = np.zeros((H, W))
    geo = np.full((H, W), np.inf)
    offset = np.zeros((H, W, 2))
    geo_half = np.zeros((H, W))
    across = np.zeros((H, W, 2))
    edge_noise = (value_noise(ux / 2.7 + 3.3, uy / 2.7 + 9.1) - 0.5) * 2.0 * PATH_NOISE
    for pth in paths:
        if pth is None:
            continue
        on, link = pth.get("on"), pth.get("link")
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
            if on is not None:
                gd = np.where(on[part][None, :], gd, np.inf)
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
        foot = line[ni].copy()
        fd = np.full(len(px), np.inf)
        normal = np.zeros((len(px), 2))
        for lo in (ni - 1, ni):
            ok = (lo >= 0) & (lo + 1 < len(line))
            if link is not None:
                ok &= link[np.clip(lo, 0, len(link) - 1)]
            l0, l1 = line[np.clip(lo, 0, len(line) - 1)], line[np.clip(lo + 1, 0, len(line) - 1)]
            dv = l1 - l0
            t = np.clip(((px - l0[:, 0]) * dv[:, 0] + (py - l0[:, 1]) * dv[:, 1]) / np.maximum((dv * dv).sum(1), 1e-12), 0.0, 1.0)
            q = l0 + dv * t[:, None]
            qd = np.hypot(px - q[:, 0], py - q[:, 1])
            better = ok & (qd < fd)
            foot[better] = q[better]
            fd[better] = qd[better]
            normal[better] = np.stack([-dv[better, 1], dv[better, 0]], 1) / np.maximum(np.hypot(dv[better, 0], dv[better, 1]), 1e-9)[:, None]
        fd = np.where(np.isfinite(fd), fd, near / UNIT)
        off = np.stack([(foot[:, 0] - px) * UNIT, (foot[:, 1] - py) * UNIT], 1).reshape(PX.shape + (2,))
        best = best.reshape(PX.shape)
        bk = bk.reshape(PX.shape)
        if pth["water"]:
            ws = wet_sd[ya:yb, xa:xb]
            np.minimum(ws, (best - 1.0) * float(half.mean()) + 2.0, out=ws)
        sub_d, sub_k = dist[ya:yb, xa:xb], kind[ya:yb, xa:xb]
        here_half = half[ni].reshape(PX.shape)
        here_geo = (fd * UNIT).reshape(PX.shape)
        mixed = (bk >= PATH_CLAIM_KIND) != (sub_k >= PATH_CLAIM_KIND)
        both = np.where(mixed, (here_geo < here_half + PATH_CLAIM) & (geo[ya:yb, xa:xb] < geo_half[ya:yb, xa:xb] + PATH_CLAIM), (best < PATH_SHARE) & (sub_d < PATH_SHARE))
        take = np.where(both, (bk > sub_k + 1e-9) | ((np.abs(bk - sub_k) <= 1e-9) & (best < sub_d)), best < sub_d)
        sub_k[take] = bk[take]
        sub_d[take] = best[take]
        offset[ya:yb, xa:xb][take] = off[take]
        geo_half[ya:yb, xa:xb][take] = here_half[take]
        across[ya:yb, xa:xb][take] = normal.reshape(PX.shape + (2,))[take]
        sub_g = geo[ya:yb, xa:xb]
        sub_g[take] = here_geo[take]
    path = np.clip(dist / PATH_RANGE, 0.0, 1.0)
    path = np.where(np.isfinite(dist), path, 1.0)
    wall = wall_share(C.paint_land, I, J, across[..., 0], across[..., 1])
    wall = np.where(geo <= UNIT / 2.0, 0.0, wall)
    path = path + (1.0 - path) * wall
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
    ways[..., 2] = np.where(held, geo_half * (1.0 - wall) * 32.0, 0.0)
    ways[..., 3] = np.where(held, 255.0, 0.0)
    return (y0, y1, x0, x1), np.clip(np.round(out * 255.0), 0, 255).astype(np.uint8), np.clip(np.round(ways), 0, 255).astype(np.uint8)


def paint_tile_apart(job):
    window, paint, ways = paint_tile(job)
    C = ctx.fork_context()
    pairs = sorted({pair for k in job[2] for _first, _last, pair in C.paint_paths[k]["cuts"]}, key=lambda pair: (int(pair[0]), int(pair[1])))
    if not pairs:
        return window, paint, ways, []

    def with_laid(laid):
        return np.concatenate(paint_tile(tuple(job[:3]) + (laid,))[1:], -1)
    return window, paint, ways, secret_walks.patches(window, np.concatenate([paint, ways], -1), pairs,
                                                     [with_laid(frozenset([pair])) for pair in pairs], with_laid(frozenset(pairs)))


def paint_layers(C, land, workers, say=log, plates_of=None, pieces=None):
    """paint.bin's and paint_ways.bin's arrays (uint8 rows x columns x 4 each) over paint_area(), the classes they stand on (the wet) and their
    document for world.json. `land`: the final land, the box's fine grid (height_fine.bin): no way is painted on its walls (wall_share()). `plates_of`: {(tile row, tile column): [index into C.plates]}, the plates by tile (default C.reg's). `pieces`
    (bake/paint_tiles.py PaintPieces, FEAT.517): the tiles as pieces in the store, painted again only where a piece they read changed."""
    from bake.shared.common import Clock
    clock = Clock()
    t = time.time()
    area = paint_area(C)
    if area is None:
        return None
    C.paint_area = area
    C.paint_land = land
    clock.lap("paint_area")
    j0, j1, i0, i1 = area
    classes = paint_classes(C, area)
    clock.lap("paint_classes")
    k = FINE // PAINT_CLASS_TEXELS
    fi = (np.arange(i1 - i0) + 0.5) / k - 0.5
    fj = (np.arange(j1 - j0) + 0.5) / k - 0.5
    FJ, FI = np.meshgrid(fj, fi, indexing="ij")
    C.paint_class_fine = bilinear(classes[..., 1].astype(np.float32) / 255.0, FI, FJ).astype(np.float32)
    C.paint_paths = paint_paths(C)
    clock.lap("paint_paths")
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
    apart = []

    def lay(window, block, way_block, secrets):
        y0, y1, x0, x1 = window
        paint[y0 - j0:y1 - j0, x0 - i0:x1 - i0] = block
        ways[y0 - j0:y1 - j0, x0 - i0:x1 - i0] = way_block
        apart.extend(secrets)
    for kept in pieces.replayed if pieces is not None else ():
        lay(*kept)

    def take(_job, painted):
        lay(*painted)
        if pieces is not None:
            pieces.solved(*painted)
    try:
        piece_runner.as_done(paint_tile_apart, todo, workers, take, "paint_tiles", isolate=True)
        if pieces is not None:
            pieces.finish()
    finally:
        if pieces is not None:
            pieces.close()
    clock.lap("paint tiles")

    def base_of(window):
        at = (slice(window[0] - j0, window[1] - j0), slice(window[2] - i0, window[3] - i0))
        return np.concatenate([paint[at], ways[at]], -1)
    secrets = secret_walks.joined(apart, base_of)
    clock.lap("secret walks")
    seconds = round(time.time() - t, 1)
    stats = paint_stats(paint, area)
    clock.lap("paint_stats")
    say(clock.line("paint_layers (%d tiles)" % len(jobs)))
    say("  paint: %d x %d points, %d paths, %.1fs; edges on cell lines %.2f x uniform (plate), %.2f x (path)" % (
        paint.shape[1], paint.shape[0], len(C.paint_paths), seconds, stats["plate_affinity"], stats["path_affinity"]))
    say("  paint: %d secret pairs left out of the paint, %d of them painted apart, %d points" % (
        len(getattr(C, "secret_pairs", {})), len(secrets), sum(int((patch.rank > 0).sum()) for patch in secrets.values())))
    cells = paint_cells(C, area)
    return {"paint": paint, "ways": ways, "classes": classes, "area": area, "cells": cells, "seconds": seconds, "stats": stats, "secrets": secrets}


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
        px = ((ii + i0 + 1.0) % FINE) * UNIT
        py = ((jj + j0 + 1.0) % FINE) * UNIT
        near = (np.minimum(px, 16.0 - px) <= 1.0) | (np.minimum(py, 16.0 - py) <= 1.0)
        out[name + "_affinity"] = round(float(near.mean()) / uniform, 3)
        out[name + "_edges"] = int(len(ii))
    return out
