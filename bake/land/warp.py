"""The warp: a smoothed thin-plate spline from MUME cells to Arda kilometres (fit_warp ... WarpGrid), and the ME-DEM grid's constants.

Moved verbatim from tools/world_bake.py (docs/tasks/optimize/PLAN.md B2), which re-exports every name."""
from __future__ import annotations

import collections
import math
import random
import re

import numpy as np

from bake.shared.common import WATERY, log
from bake.shared.shapefile import layer


# The ME-DEM grid: metres at the top-left corner of the 10k image, and metres per pixel.
DEM_LEFT, DEM_TOP, DEM_EXTENT = -900.0, 2001100.0, 2001000.0
# ME-DEM steps at or under which a pixel of arda_dem() is the sea: the sea drawn (arda_pictures(), arda_classes()) and
# the coast of the fit (Coast), whose line is the 15.5 between such a pixel and one of land.
SEA_STEPS = 15


# --- The warp: a smoothed thin-plate spline from MUME cells to Arda kilometres -----------------

def solve_dense(matrix, columns):
    """Solves matrix * X = columns (LAPACK's LU with partial pivoting: the same elimination the pure-Python loop did, BAKE.21 step 4;
    results agree to float noise, not to the bit)."""
    return np.linalg.solve(np.asarray(matrix, dtype=float), np.asarray(columns, dtype=float)).tolist()


KERNEL_SCALE = 100.0  # cells per kernel unit, which keeps the system well conditioned


def kernel(r2):
    return 0.0 if r2 <= 0.0 else r2 * math.log(r2)


def kernel_array(r2):
    """kernel() of an array: 0 where r2 <= 0."""
    out = np.zeros_like(r2)
    positive = r2 > 0.0
    out[positive] = r2[positive] * np.log(r2[positive])
    return out


CHUNK = 2048  # points a vectorised evaluation takes at once: bounds the (points x centres) block


def evaluate_many(warp, xs, ys):
    """(u, v) arrays of a warp at the cell arrays xs, ys: its own many() where it has one, else one call per point."""
    many = getattr(warp, "many", None)
    if many is not None:
        return many(xs, ys)
    pairs = [warp(float(x), float(y)) for x, y in zip(xs, ys)]
    return np.array([p[0] for p in pairs], dtype=float), np.array([p[1] for p in pairs], dtype=float)


class ThinPlate:
    def __init__(self, sources, targets, smoothing):
        points = np.asarray(sources, dtype=float).reshape(-1, 2) / KERNEL_SCALE
        n = len(points)
        self.centres = [(float(x), float(y)) for x, y in points]
        d2 = (points[:, 0][:, None] - points[:, 0][None, :]) ** 2 + (points[:, 1][:, None] - points[:, 1][None, :]) ** 2
        matrix = np.zeros((n + 3, n + 3))
        matrix[:n, :n] = kernel_array(d2)
        matrix[np.arange(n), np.arange(n)] += np.asarray(smoothing, dtype=float)
        matrix[:n, n] = 1.0
        matrix[:n, n + 1] = points[:, 0]
        matrix[:n, n + 2] = points[:, 1]
        matrix[n, :n] = 1.0
        matrix[n + 1, :n] = points[:, 0]
        matrix[n + 2, :n] = points[:, 1]
        columns = np.zeros((n + 3, 2))
        columns[:n] = np.asarray(targets, dtype=float).reshape(-1, 2)
        solved = np.linalg.solve(matrix, columns)
        self._cx, self._cy = points[:, 0].copy(), points[:, 1].copy()
        self._weights, self._affine = solved[:n].copy(), solved[n:].copy()
        self.weights, self.affine = solved[:n].tolist(), solved[n:].tolist()

    def __call__(self, x, y):
        x, y = x / KERNEL_SCALE, y / KERNEL_SCALE
        k = kernel_array((x - self._cx) ** 2 + (y - self._cy) ** 2)
        a = self._affine
        u = a[0, 0] + a[1, 0] * x + a[2, 0] * y + k @ self._weights[:, 0]
        v = a[0, 1] + a[1, 1] * x + a[2, 1] * y + k @ self._weights[:, 1]
        return float(u), float(v)

    def many(self, xs, ys):
        """The warp at the cells (xs[i], ys[i]) as two arrays, a chunk of points at a time."""
        xs = np.asarray(xs, dtype=float).ravel() / KERNEL_SCALE
        ys = np.asarray(ys, dtype=float).ravel() / KERNEL_SCALE
        a = self._affine
        out = np.empty((len(xs), 2))
        for start in range(0, len(xs), CHUNK):
            x, y = xs[start:start + CHUNK], ys[start:start + CHUNK]
            k = kernel_array((x[:, None] - self._cx[None, :]) ** 2 + (y[:, None] - self._cy[None, :]) ** 2)
            out[start:start + CHUNK] = a[0] + np.outer(x, a[1]) + np.outer(y, a[2]) + k @ self._weights
        return out[:, 0].copy(), out[:, 1].copy()


class Lines:
    """Segments of some ME-GIS lines in kilometres, bucketed for nearest-point queries."""
    def __init__(self, parts, cell=20.0):
        self.cell, self.buckets = cell, {}
        for part in parts:
            for (ax, ay), (bx, by) in zip(part, part[1:]):
                segment = (ax / 1000, ay / 1000, bx / 1000, by / 1000)
                for gx in range(int(min(segment[0], segment[2]) // cell), int(max(segment[0], segment[2]) // cell) + 1):
                    for gy in range(int(min(segment[1], segment[3]) // cell), int(max(segment[1], segment[3]) // cell) + 1):
                        self.buckets.setdefault((gx, gy), []).append(segment)

    def nearest(self, x, y, reach=3):
        gx, gy, best = int(x // self.cell), int(y // self.cell), None
        for i in range(-reach, reach + 1):
            for j in range(-reach, reach + 1):
                for ax, ay, bx, by in self.buckets.get((gx + i, gy + j), ()):
                    dx, dy = bx - ax, by - ay
                    length = dx * dx + dy * dy
                    t = 0.0 if length == 0 else max(0.0, min(1.0, ((x - ax) * dx + (y - ay) * dy) / length))
                    qx, qy = ax + t * dx, ay + t * dy
                    d = (qx - x) ** 2 + (qy - y) ** 2
                    if best is None or d < best[0]:
                        best = (d, qx, qy)
        return (math.sqrt(best[0]), best[1], best[2]) if best else (None, None, None)

    def segments(self):
        seen = set()
        for bucket in self.buckets.values():
            for segment in bucket:
                if segment not in seen:
                    seen.add(segment)
                    yield segment


def named_lines(root, layer_name, prefix):
    parts = [part for row, shape in layer(root, layer_name) for part in shape
             if (row.get("NAME") or "").startswith(prefix)]
    return Lines(parts) if parts else None


def crossing(road, river):
    """Where a road comes nearest a river: the bridge or ford between them, in kilometres."""
    best = None
    for ax, ay, bx, by in road.segments():
        for n in range(11):
            x, y = ax + (bx - ax) * n / 10, ay + (by - ay) * n / 10
            d, _, _ = river.nearest(x, y)
            if d is not None and (best is None or d < best[0]):
                best = (d, x, y)
    return best[1], best[2]


class Points:
    """Points in kilometres, bucketed for nearest-point queries."""
    def __init__(self, points, cell=2.0):
        self.cell, self.buckets = cell, collections.defaultdict(list)
        for x, y in points:
            self.buckets[(int(x // cell), int(y // cell))].append((x, y))
        self.count = len(points)

    def nearest(self, x, y, reach_km):
        """(distance, x, y) of the nearest point within `reach_km`, else (None, None, None)."""
        gx, gy, best = int(x // self.cell), int(y // self.cell), None
        rings = int(math.ceil(reach_km / self.cell)) + 1
        for ring in range(rings + 1):
            # A point found in ring r lies within r cells; one in a farther ring cannot be nearer than (r - 1) cells.
            if best is not None and math.sqrt(best[0]) <= (ring - 1) * self.cell:
                break
            for i in range(-ring, ring + 1):
                for j in range(-ring, ring + 1):
                    if max(abs(i), abs(j)) != ring:
                        continue
                    for px, py in self.buckets.get((gx + i, gy + j), ()):
                        d = (px - x) ** 2 + (py - y) ** 2
                        if best is None or d < best[0]:
                            best = (d, px, py)
        if best is None or math.sqrt(best[0]) > reach_km:
            return None, None, None
        return math.sqrt(best[0]), best[1], best[2]


class Coast:
    """ME-DEM's coast round some points of Arda (kilometres), for the coast family of the fit (fit_warp(), bake.json
    `coast`): the coastline, where the heightmap of arda_dem() crosses SEA_STEPS + 0.5 between a pixel of the sea and a
    pixel of land beside it (the line the sea is drawn to: the DEM's 15 contour, not ME-GIS's Coastline2), and the sea
    at least `offshore_km` off it. Worked out over the window of `reach_km` round the points."""
    def __init__(self, dem, centres, reach_km, offshore_km):
        size = dem.size[0]
        self.metres = DEM_EXTENT / size
        self.offshore = offshore_km
        pixels = dem.load()
        to_i = lambda u: (u * 1000 - DEM_LEFT) / self.metres - 0.5
        to_j = lambda v: (DEM_TOP - v * 1000) / self.metres - 0.5
        i0 = max(1, int(min(to_i(u) for u, _ in centres) - reach_km * 1000 / self.metres))
        i1 = min(size - 2, int(max(to_i(u) for u, _ in centres) + reach_km * 1000 / self.metres) + 1)
        j0 = max(1, int(min(to_j(v) for _, v in centres) - reach_km * 1000 / self.metres))
        j1 = min(size - 2, int(max(to_j(v) for _, v in centres) + reach_km * 1000 / self.metres) + 1)
        self.window = (i0, i1, j0, j1)
        self.pixels = pixels
        at = lambda i, j: (((i + 0.5) * self.metres + DEM_LEFT) / 1000, (DEM_TOP - (j + 0.5) * self.metres) / 1000)
        line, sea = [], []
        level = SEA_STEPS + 0.5
        for j in range(j0, j1 + 1):
            for i in range(i0, i1 + 1):
                a = pixels[i, j]
                if a > SEA_STEPS:
                    continue
                sea.append((i, j))
                for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    b = pixels[i + di, j + dj]
                    if b > SEA_STEPS:
                        t = (level - a) / (b - a)
                        (ax, ay), (bx, by) = at(i, j), at(i + di, j + dj)
                        line.append((ax + (bx - ax) * t, ay + (by - ay) * t))
        self.line = Points(line)
        far = [at(i, j) for i, j in sea]
        self.offshore_sea = Points([p for p in far if (self.line.nearest(p[0], p[1], offshore_km)[0] is None)])
        self.at = at

    def is_sea(self, u, v):
        i = int((u * 1000 - DEM_LEFT) / self.metres)
        j = int((DEM_TOP - v * 1000) / self.metres)
        return self.pixels[i, j] <= SEA_STEPS

    def target(self, kind, u, v, reach_km):
        """Where a room of the coast whose warped place is (u, v) belongs, (distance, x, y), within `reach_km`: a room
        of the sea on the sea at least `offshore` km out (itself where it lies there already), a room of the shore on
        the coastline."""
        if kind == "shore":
            return self.line.nearest(u, v, reach_km)
        if self.is_sea(u, v) and self.line.nearest(u, v, self.offshore)[0] is None:
            return 0.0, u, v
        return self.offshore_sea.nearest(u, v, reach_km)


class CoastWarp:
    """A warp with the coast's correction added near the coast's rooms (fit_warp()): whole within `near` cells of one
    of them, fading out smoothly to nothing at `far` cells, where the base warp is left exactly as it was."""
    def __init__(self, base, correction, cells, near, far):
        self.base, self.correction, self.cells, self.near, self.far = base, correction, cells, float(near), float(far)
        self.west, self.east = min(c[0] for c in cells) - far, max(c[0] for c in cells) + far
        self.south, self.north = min(c[1] for c in cells) - far, max(c[1] for c in cells) + far

    def share(self, x, y):
        if not (self.west < x < self.east and self.south < y < self.north):
            return 0.0
        d = min(math.hypot(x - cx, y - cy) for cx, cy in self.cells)
        if d >= self.far:
            return 0.0
        if d <= self.near:
            return 1.0
        t = (self.far - d) / (self.far - self.near)
        return t * t * (3 - 2 * t)

    def __call__(self, x, y):
        u, v = self.base(x, y)
        share = self.share(x, y)
        if share > 0.0:
            du, dv = self.correction(x, y)
            u, v = u + du * share, v + dv * share
        return u, v

    def many(self, xs, ys):
        """The warp at the cells (xs[i], ys[i]) as two arrays: the base's, plus the correction where a cell has a share of it."""
        xs, ys = np.asarray(xs, dtype=float).ravel(), np.asarray(ys, dtype=float).ravel()
        u, v = evaluate_many(self.base, xs, ys)
        u, v = np.array(u, dtype=float), np.array(v, dtype=float)
        inside = np.flatnonzero((self.west < xs) & (xs < self.east) & (self.south < ys) & (ys < self.north))
        if len(inside):
            near = np.empty(len(inside))
            cx = np.array([c[0] for c in self.cells])
            cy = np.array([c[1] for c in self.cells])
            for start in range(0, len(inside), CHUNK):
                at = inside[start:start + CHUNK]
                near[start:start + CHUNK] = np.hypot(xs[at][:, None] - cx[None, :], ys[at][:, None] - cy[None, :]).min(axis=1)
            t = np.clip((self.far - near) / (self.far - self.near), 0.0, 1.0)
            share = t * t * (3 - 2 * t)
            live = share > 0.0
            if live.any():
                at = inside[live]
                du, dv = evaluate_many(self.correction, xs[at], ys[at])
                u[at] += du * share[live]
                v[at] += dv * share[live]
        return u, v


def mume_rooms(rooms, spec):
    """The rooms a named place stands for: listed rooms, rooms of one name, or an area's; none for a cell or a summit."""
    if "cell" in spec or "summit" in spec:
        return []
    if "rooms" in spec:
        return [str(i) for i in spec["rooms"] if str(i) in rooms]
    if "room_name" in spec:
        return [i for i, r in rooms.items() if r["name"] == spec["room_name"] and r["z"] == 0]
    return [i for i, r in rooms.items() if r["area"] == spec["area"] and r["z"] == 0]


def mume_point(rooms, spec):
    """The MMapper cell a named place stands for: a cell (a place no room is, FIX.303; a hand summit's, with_summit_cells()),
    listed rooms, rooms of one name, or an area."""
    if "cell" in spec:
        return (float(spec["cell"][0]), float(spec["cell"][1]))
    if "rooms" in spec:
        chosen = [rooms[str(i)] for i in spec["rooms"] if str(i) in rooms]
    elif "room_name" in spec:
        chosen = [r for r in rooms.values() if r["name"] == spec["room_name"] and r["z"] == 0]
    else:
        chosen = [r for r in rooms.values() if r["area"] == spec["area"] and r["z"] == 0]
    if not chosen:
        return None
    return (sum(r["x"] for r in chosen) / len(chosen), sum(r["y"] for r in chosen) / len(chosen))


def with_summit_cells(recipe, summits, horns=()):
    """The recipe with each named place of a hand summit or horn ({"summit": "LH.H1"}, land_hand.json `summits` or `horns`) on that
    summit's cell, so the warp follows the summit wherever the hand moves it (FIX.303: Caradhras is its summit, no room). A copy where
    one changed; a summit the hand does not have keeps the entry's own rooms, said in the log."""
    at = {summit["id"]: summit["at"] for summit in list(summits) + list(horns)}
    named, changed = [], False
    for entry in recipe["named"]:
        summit = entry["mume"].get("summit")
        if summit is None:
            named.append(entry)
        elif summit in at:
            named.append(dict(entry, mume=dict(entry["mume"], cell=list(at[summit]))))
            changed = True
        else:
            log("  ! %s: no hand summit %s in land_hand.json; its rooms stand for it" % (entry["name"], summit))
            named.append(dict(entry, mume={k: v for k, v in entry["mume"].items() if k != "summit"}))
            changed = True
    return dict(recipe, named=named) if changed else recipe


def drawn_away(space):
    """Whether a space's rooms are drawn away from their MMapper cells, at its icon (FIX.307): the rule `displaced` (rooms joined to the
    world only by long exits, drawn as an instance) or any space a hand made (found.json `origin` "hand": a miniature or an instance the hand
    chose). A cave, house, tower or perch of the rules stands on or beside its rooms' cells and keeps them."""
    return space.get("rule") == "displaced" or space.get("origin") == "hand"


def stand_of(space):
    """The cell a space stands on in the world, its icon (FIX.307): the middle of its footprint's cells on level 0 (the icon's rectangle,
    "usually a room, sometimes a few"), else where its front Portal's model stands (an icon inside its front room's cell); None where it has
    neither. Both are found's decisions from the shipped layers (a hand's placement or a rule's), not outputs of a bake pass."""
    cells = space.get("footprint") or []
    if cells:
        return (sum(c[0] for c in cells) / float(len(cells)), sum(c[1] for c in cells) / float(len(cells)))
    return space.get("front_at")


def stand_anchors(recipe, cells, spaces):
    """The named places of the fit whose rooms lie in a space drawn away from them (drawn_away()), with where MMapper has them and where
    the space stands: [{"name", "rooms" (how many of them in the space), "of" (of how many), "space", "rule", "origin", "mmapper" (x, y), "stand" (x, y) or None, "footprint",
    "distance" (cells) or None, "shared" (another named place has rooms in the space), "moves" (fitted at the stand)}]. `cells`: the rooms on MMapper's cells (spaces.mmapper_cells()); `spaces`:
    client_spaces()'s. A place moves to the stand when all its rooms are of one such space with a stand and no other named place has rooms
    in that space: one icon, one anchor (the Barrow-downs and the Old Forest are one instance with one entrance; pinned to the one icon,
    two places 25 km apart in Arda would fold the warp, so both keep their rooms). A place on a cell or a hand summit is never one."""
    owner = {}
    for space_id, space in (spaces or {}).items():
        if drawn_away(space):
            for room_id in space["rooms"]:
                owner[room_id] = space_id
    found = []
    for entry in recipe["named"]:
        spec = entry["mume"]
        if "cell" in spec or "summit" in spec:
            continue
        ids = mume_rooms(cells, spec)
        held = collections.Counter(owner[i] for i in ids if i in owner)
        if held:
            found.append((entry, ids, held))
    users = collections.Counter(space_id for _entry, _ids, held in found for space_id in held)
    out = []
    for entry, ids, held in found:
        at = mume_point(cells, entry["mume"])
        for space_id, count in held.most_common():
            space = spaces[space_id]
            stand = stand_of(space)
            whole = count == len(ids) and len(held) == 1
            out.append({"name": entry["name"], "rooms": count, "of": len(ids), "space": space_id, "rule": space.get("rule", ""),
                        "origin": space.get("origin", ""), "mmapper": at, "stand": stand,
                        "footprint": list(space.get("footprint") or []),
                        "distance": math.hypot(stand[0] - at[0], stand[1] - at[1]) if stand and at else None,
                        "shared": users[space_id] > 1, "moves": bool(whole and stand is not None and users[space_id] == 1)})
    return out


def with_stand_cells(recipe, cells, spaces):
    """The recipe with each named place whose rooms are drawn at a space's icon fitted at that icon (FIX.307, the user 2026-10-28: "Warp
    point should sit at the icon. This where the city is in the world."): Rivendell 8037 and Tharbad 11540 stand in instances whose
    MMapper boxes are 50 and 34 cells off their icons, so Arda's valley and fens were laid where no town is drawn. A copy where one
    changed (bake.json's own recipe is left as it is); stand_anchors() says which and why. Only these anchors change, and only when a hand
    or a rule moves the icon: a world room moved by a hand still moves no anchor (FIX.303)."""
    moving = {row["name"]: row for row in stand_anchors(recipe, cells, spaces) if row["moves"]}
    if not moving:
        return recipe
    named = []
    for entry in recipe["named"]:
        row = moving.get(entry["name"])
        if row is None:
            named.append(entry)
            continue
        log("  %s: at its icon %.1f,%.1f (%s), not its rooms' MMapper cell %.1f,%.1f (%.0f cells)" % (
            entry["name"], row["stand"][0], row["stand"][1], row["space"], row["mmapper"][0], row["mmapper"][1], row["distance"]))
        named.append(dict(entry, mume=dict(entry["mume"], cell=[row["stand"][0], row["stand"][1]], stand=row["space"])))
    return dict(recipe, named=named)


def curve_of(rooms, recipe, rivers, roads):
    """The rooms the fit pulls onto a river or a road: [(room id, the river's word or the road rule's `arda`, its lines)] in the rooms'
    order. `rivers`: {word: lines}, `roads`: [(rule, lines)] (fit_warp()'s); a word or a rule without lines (None, false) takes no room."""
    skip = re.compile(recipe["river_skip"], re.I)
    words = re.compile("(" + "|".join(w for w in rivers if rivers[w]) + ")", re.I)
    curve = []
    for room_id, room in rooms.items():
        if room["z"] != 0:
            continue
        if room["terrain"] in WATERY:
            match = words.search(room["name"])
            if match and not skip.search(room["name"]):
                word = next(w for w in rivers if w.lower() == match.group(1).lower())
                curve.append((room_id, word, rivers[word]))
        elif room["terrain"] == "ROAD":
            for rule, lines in roads:
                if room["area"] not in rule["areas"] or lines is None:
                    continue
                if "name_has" in rule and not any(w in room["name"] for w in rule["name_has"]):
                    continue
                if room["x"] < rule.get("min_x", -10 ** 9):
                    continue
                curve.append((room_id, rule["arda"], lines))
                break
    return curve


def coast_rooms_of(rooms, recipe):
    """The rooms of bake.json `coast` the fit reads: [(id, "sea" | "shore")] of level 0 that the map holds."""
    spec = recipe.get("coast") or {}
    return [(str(i), kind) for kind in ("sea", "shore") for i in spec.get(kind, []) if str(i) in rooms and rooms[str(i)]["z"] == 0]


def fit_reads(rooms, recipe):
    """What fit_warp() reads of the rooms, as a json-able value that is equal for two room tables exactly when the fit cannot tell them apart
    (BAKE.21, the key of the Arda cache's warp): the cell of each named place (mume_point()), the cell and the river or road of each room the fit
    pulls onto a line (curve_of(), in its order: the shuffle's), and the cell and name of each room of the coast. A word or a rule with no lines in
    ME-GIS is taken to have some, so the value may differ where the fit does not: a key that is too fine, never too coarse."""
    rivers = {word: True for word in recipe["rivers"] if not word.startswith("_")}
    roads = [(rule, True) for rule in recipe["roads"]]
    named = [mume_point(rooms, entry["mume"]) for entry in recipe["named"]]
    curve = [[room_id, word, rooms[room_id]["x"], rooms[room_id]["y"]] for room_id, word, _ in curve_of(rooms, recipe, rivers, roads)]
    coast = [[room_id, kind, rooms[room_id]["x"], rooms[room_id]["y"], rooms[room_id]["name"]] for room_id, kind in coast_rooms_of(rooms, recipe)]
    return {"named": named, "curve": curve, "coast": coast}


def fit_warp(rooms, recipe, gis_root, dem=None):
    """The warp and what it was fitted to, with how well it fits. `dem` (arda_dem()) is the heightmap the coast
    family is fitted to (bake.json `coast`); without it the coast is left out."""
    rivers = {word: named_lines(gis_root, "Rivers", prefix) for word, prefix in recipe["rivers"].items() if not word.startswith("_")}
    roads = [(rule, named_lines(gis_root, "Roads", rule["arda"])) for rule in recipe["roads"]]
    east_road = next(lines for rule, lines in roads if rule["arda"] == "Great East Road")
    points = []
    for entry in recipe["named"]:
        at = mume_point(rooms, entry["mume"])
        if at is None:
            log("  ! %s: no room found for %s" % (entry["name"], entry["mume"]))
            continue
        arda = entry["arda"]
        if "crossing" in arda:
            road = named_lines(gis_root, "Roads", arda["crossing"][0])
            river = named_lines(gis_root, "Rivers", arda["crossing"][1])
            target = crossing(road, river)
        else:
            target = (arda["at"][0] / 1000.0, arda["at"][1] / 1000.0)
        points.append({"name": entry["name"], "mume": at, "arda": target, "kind": entry["kind"]})
    curve = curve_of(rooms, recipe, rivers, roads)
    random.Random(7).shuffle(curve)
    settings = recipe["fit"]
    stiff = settings["stiffness"]
    sources = [p["mume"] for p in points]
    targets = [p["arda"] for p in points]
    smoothing = [stiff[p["kind"]] for p in points]
    warp = ThinPlate(sources, targets, smoothing)
    # The coast (bake.json `coast`): MUME's rooms of the sea are fitted to ME-DEM's sea at least offshore_km out, its
    # rooms of the shore to the coastline, in the same passes as the rivers and roads. A room of the coast is no
    # river point (the Gulf of Lhun's rooms are named for the Lhun): taken out of the curve after the shuffle, so
    # the order of the others, and with it which of them are fitted, stays as it was.
    spec = recipe.get("coast") or {}
    coast_rooms = coast_rooms_of(rooms, recipe)
    coast = None
    if coast_rooms and dem is not None:
        held = {room_id for room_id, _ in coast_rooms}
        curve = [entry for entry in curve if entry[0] not in held]
        coast = Coast(dem, [warp(rooms[i]["x"], rooms[i]["y"]) for i, _ in coast_rooms],
                      max(settings["passes_km"]) + 10.0, spec.get("offshore_km", 0.7))
    used = []
    for reach in settings["passes_km"]:
        pairs = []
        for room_id, _, lines in curve:
            room = rooms[room_id]
            u, v = warp(room["x"], room["y"])
            d, qx, qy = lines.nearest(u, v)
            if d is not None and d < reach:
                pairs.append(((room["x"], room["y"]), (qx, qy), d))
        seen, thin = set(), []
        for source, target, d in pairs:
            key = (int(source[0] // settings["curve_cell"]), int(source[1] // settings["curve_cell"]))
            if key not in seen:
                seen.add(key)
                thin.append((source, target, d))
        if thin:
            median = sorted(d for _, _, d in thin)[len(thin) // 2]
            thin = [t for t in thin if t[2] <= max(3.0, 2.5 * median)]
        used = thin[:settings["curve_cap"]]
        warp = ThinPlate(sources + [s for s, _, _ in used], targets + [t for _, t, _ in used],
                         smoothing + [stiff["curve"]] * len(used))
    # The coast, on top of that warp and only near it (CoastWarp): a thin-plate correction fitted to the coast's rooms
    # in passes of the same shrinking reach, held at nought on the named places and the river and road points within
    # its reach (each at its own stiffness), and faded out between reach_cells[0] and reach_cells[1] cells from the
    # coast's rooms. Beyond that the warp is the one without the coast to the bit, so the rest of the land is not
    # moved: as one thin-plate spline with the rest, 33 points moved the empty land between MUME's zones by a median
    # 4-9 km, up to 37 km at the box's rim, though no named place or line moved.
    shore = []
    if coast is not None:
        base = warp
        cells = [(rooms[i]["x"], rooms[i]["y"]) for i, _ in coast_rooms]
        near, far = spec.get("reach_cells", [15, 45])
        held = [(p["mume"], stiff[p["kind"]]) for p in points] + [(s, stiff["curve"]) for s, _, _ in used]
        held = [(at, k) for at, k in held if min(math.hypot(at[0] - cx, at[1] - cy) for cx, cy in cells) < far]
        for reach in settings["passes_km"]:
            shore = []
            for room_id, kind in coast_rooms:
                room = rooms[room_id]
                u, v = warp(room["x"], room["y"])
                d, qx, qy = coast.target(kind, u, v, reach)
                if d is not None:
                    shore.append(((room["x"], room["y"]), (qx, qy), d))
            fix = [((x, y), (qx - base(x, y)[0], qy - base(x, y)[1])) for (x, y), (qx, qy), _ in shore]
            correction = ThinPlate([at for at, _ in held] + [at for at, _ in fix], [(0.0, 0.0)] * len(held) + [dv for _, dv in fix],
                                   [k for _, k in held] + [stiff.get("coast", stiff["curve"])] * len(fix))
            warp = CoastWarp(base, correction, cells, near, far)
    # How well it fits, for world.json and the tests.
    report = {"named": [], "lines": {}, "curve_points": len(used)}
    if coast is not None:
        rows, ds = {}, []
        for room_id, kind in coast_rooms:
            room = rooms[room_id]
            u, v = warp(room["x"], room["y"])
            d, _, _ = coast.target(kind, u, v, 60.0)
            d = 99.0 if d is None else d
            ds.append(d)
            rows[room_id] = {"kind": kind, "name": room["name"], "km": round(d, 2)}
        ds.sort()
        report["lines"]["Coast"] = {"rooms": len(ds), "median_km": round(ds[len(ds) // 2], 1), "p90_km": round(ds[9 * len(ds) // 10], 1)}
        report["coast"] = {
            "what": "bake.json `coast`: how far each room of the sea lies from ME-DEM's sea at least offshore_km off the "
                    "coastline (0 inside it), and each room of the shore from the coastline, ME-DEM's 15 contour, in km",
            "offshore_km": coast.offshore, "points": len(shore), "rooms": rows}
    for p in points:
        u, v = warp(*p["mume"])
        report["named"].append({"name": p["name"], "kind": p["kind"], "error_km": round(math.hypot(u - p["arda"][0], v - p["arda"][1]), 2)})
    by_line = collections.defaultdict(list)
    for room_id, name, lines in curve:
        room = rooms[room_id]
        u, v = warp(room["x"], room["y"])
        d, _, _ = lines.nearest(u, v, reach=6)
        by_line[name].append(d if d is not None else 99.0)
    for name, ds in by_line.items():
        ds.sort()
        report["lines"][name] = {"rooms": len(ds), "median_km": round(ds[len(ds) // 2], 1), "p90_km": round(ds[9 * len(ds) // 10], 1)}
    return warp, report


class WarpGrid:
    """The warp evaluated every STEP cells and read bilinearly between: quick enough for images."""
    STEP = 4

    def __init__(self, warp, west, east, south, north):
        self.x0, self.y0 = west, south
        self.nx = (east - west) // self.STEP + 2
        self.ny = (north - south) // self.STEP + 2
        gx = west + np.arange(self.nx) * self.STEP
        gy = south + np.arange(self.ny) * self.STEP
        u, v = evaluate_many(warp, np.tile(gx, self.ny).astype(float), np.repeat(gy, self.nx).astype(float))
        self.grid = [[(float(u[j * self.nx + i]), float(v[j * self.nx + i])) for i in range(self.nx)] for j in range(self.ny)]

    def __call__(self, x, y):
        fx, fy = (x - self.x0) / self.STEP, (y - self.y0) / self.STEP
        i = min(max(int(fx), 0), self.nx - 2)
        j = min(max(int(fy), 0), self.ny - 2)
        tx, ty = fx - i, fy - j
        a, b = self.grid[j][i], self.grid[j][i + 1]
        c, d = self.grid[j + 1][i], self.grid[j + 1][i + 1]
        return ((a[0] * (1 - tx) + b[0] * tx) * (1 - ty) + (c[0] * (1 - tx) + d[0] * tx) * ty,
                (a[1] * (1 - tx) + b[1] * tx) * (1 - ty) + (c[1] * (1 - tx) + d[1] * tx) * ty)

    def folds(self):
        """Grid cells the warp turns inside out: none are allowed."""
        g = np.array(self.grid, dtype=float)
        a, b, c = g[:-1, :-1], g[:-1, 1:], g[1:, :-1]
        cross = (b[..., 0] - a[..., 0]) * (c[..., 1] - a[..., 1]) - (b[..., 1] - a[..., 1]) * (c[..., 0] - a[..., 0])
        return int((cross <= 0).sum())

    def scale(self, x, y):
        """Kilometres of Arda one cell covers here, the square root of the area it is stretched to."""
        a, b, c = self(x, y), self(x + 1, y), self(x, y + 1)
        return math.sqrt(abs((b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])))
