from __future__ import annotations

import argparse
import base64
import gzip
import json
import math
import random
import sys
from itertools import pairwise
from pathlib import Path

import numpy as np

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake.inputs import hillside_spec
from bake.shared import grid, vocab
from tools.house_lab import lorien_parts as parts

FOLDER = "house_parts/lorien/"
CELL = parts.CELL
CENTRE = (423.5, -142.5)
FRAMES = {"space:lorien": ((423.5, -142.5), 0.0), "space:on-a-great-talan": ((417.5, -138.5), parts.HIGH)}
GATE_TURN, GATE_OFF = 340.0, 69.8
GATE_ROOM, BRIDGE_ROOM, PATH_ROOM, ROAD_ROOM = (422.0, -147.0), (421.0, -147.0), (422.0, -146.0), (421.0, -148.0)
SIDE, ROUND, SHOULDER = 72.0, 40.0, 48.0
CAUSEWAY = ((421.0, -148.0, 2.6), (421.0, -149.4, 4.6), (421.0, -150.6, 4.6))
WHOLE = 1000.0
GATE_KIND = "a"
GATE_PIECE = 0
LIP = 0.35
FLETS = {"22015": ("low", "encircled by a low railing"), "22016": ("", "wooden stairs circle the massive trunk"), "22017": ("", "not encircled by any rail"), "22018": ("", ""), "22019": ("", ""),
         "22022": ("low", "low railing"), "22023": ("low", "narrow railing"), "22029": ("low", "low railing"), "22035": ("low", "low wooden railing"), "21983": ("chain", "fine silver chain resting on smooth black iron posts"),
         "21984": ("", ""), "21993": ("", ""), "22028": ("", ""), "22030": ("", ""), "22031": ("", ""), "22032": ("", ""), "22033": ("", ""), "22034": ("", ""), "22528": ("", ""), "22529": ("", ""),
         "22020": ("screen", "screens and curtains hanging from the lower branches"), "22021": ("", "")}
SCREEN_OPENING = {"width": 4.4, "height": 3.0, "shape": "open"}
GATE_WAY = "21954:east|21955:west"
LAID = {"21954": "stretches across the deep, shadowed fosse in a graceful arch ... no pillars ... The low railings are meticulously carved", "21955": "In the deep lane formed between the green walls, the Great Gates of Caras Galadhon are set"}
LIVING_WALL = {"22020": "Much of the great tree is used to create the walls and the ceiling"}
STANDS = {"22021": "hall-celeborn"}
CLEARED = {"22020": 3.6, "22021": 9.4}
CLEAR_HALF, CLEAR_FOOT = 8.0, 0.1
CHIMES = {"22015": "west"}
DRAPES = {"22017": True}
DIVIDERS = {"22032": True, "22035": True}
TREES = (((422.5, -142.5), 1.0, 200.0, True), ((423.5, -143.5), 1.0, 75.0, False), ((423.5, -139.5), 0.95, 310.0, False),
         ((421.5, -139.5), 0.95, 20.0, False), ((425.5, -139.5), 0.95, 140.0, False), ((426.5, -143.5), 0.95, 260.0, False))
ROAD = (25.0, 29.0)
SPACING, REACH = 2.0, 176.0
TILE = 88.0
SLOPE_FROM, SLOPE_TO, FOREST_FLOOR = 112.0, 176.0, -30.0
INSIDE = 2
GROVE_APART = 24.0
NEAR_TO, MID_TO, WALL_NEAR, BLADES_TO, LAWN_TO = 48.0, 250.0, 75.0, 42.0, 46.0
FOREST_FROM, FOREST_TO, PICTURES_TO, FOREST_GAP, OUTER = 122.0, 190.0, 1080.0, 15.0, 9000.0
RIVER = ((-3600.0, 760.0), (-2000.0, 900.0), (-1000.0, 590.0), (-430.0, 440.0), (-60.0, 520.0), (300.0, 560.0), (560.0, 780.0), (900.0, 1400.0), (1700.0, 2300.0), (3400.0, 3600.0))
RIVER_HALF, RIVER_LEVEL = 38.0, -46.0
MEADOW_TURN, MEADOW_WIDE = 0.215, 0.23
WET = vocab.terrain("water")
LAWN_ROOMS = ("22009", "22010")


def spot(cell):
    return np.array(((cell[0] - CENTRE[0]) * CELL, -(cell[1] - CENTRE[1]) * CELL))


def ease(value, low, high):
    share = np.clip((np.asarray(value, float) - low) / (high - low), 0.0, 1.0)
    return share * share * (3.0 - 2.0 * share)


def packed(rows):
    return base64.b64encode(np.round(np.array(rows, float)).astype("<i2").tobytes()).decode("ascii")


def in_cells(at):
    return (at[0] / CELL + CENTRE[0], CENTRE[1] - at[1] / CELL)


def away(turn):
    return np.array((math.sin(turn), math.cos(turn)))


def ring():
    """The wall's line from the gate on, its outer side on the right hand: the gate's stretch turned to the bridge, its lane through the middle of the gate's room, round shoulders on both sides of it and the four sides round the rooms."""
    out = away(math.radians(GATE_TURN))
    along = np.array((out[1], -out[0]))
    gate = out * GATE_OFF + along * float(spot(GATE_ROOM) @ along)
    west, east = gate - along * CELL / 2, gate + along * CELL / 2
    shoulder = east - out * SHOULDER
    south = shoulder[1] + SHOULDER
    bend = (west[0] + SIDE) / (1.0 + out[0])
    turn = np.array((bend - SIDE, west[1] - bend * out[1]))
    c = SIDE - ROUND
    line = lambda a, b, count: ("line", in_cells(a), in_cells(b), count)
    arc = lambda middle, radius, start, count, span=90.0: ("arc", in_cells(middle), radius / CELL, start, count, span)
    return (line(west, east, 1), arc(shoulder, SHOULDER, GATE_TURN, 1, 360.0 - GATE_TURN), line((shoulder[0], south), (c, south), 2), arc((c, south - ROUND), ROUND, 0.0, 4), line((SIDE, south - ROUND), (SIDE, -c), 4),
            arc((c, -c), ROUND, 90.0, 4), line((c, -SIDE), (-c, -SIDE), 4), arc((-c, -c), ROUND, 180.0, 4), line((-SIDE, -c), (-SIDE, turn[1]), 2), arc(turn, bend, 270.0, 5, GATE_TURN - 270.0))


def runs(row):
    """The pieces of one stretch: middle, turn, radius (0 for straight), the length each covers."""
    if row[0] == "line":
        a, b, count = spot(row[1]), spot(row[2]), row[3]
        way = (b - a) / count
        long = float(np.linalg.norm(way))
        turn = math.atan2(-way[1], way[0])
        return [(a + way * (i + 0.5), turn, 0.0, long) for i in range(count)]
    middle, radius, start, count = spot(row[1]), row[2] * CELL, math.radians(row[3]), row[4]
    each = math.radians(row[5]) / count
    return [(middle, start + each * (i + 0.5), radius, radius * each) for i in range(count)]


LINE = ring()


def outline(row):
    points = []
    for middle, turn, radius, long in runs(row):
        for x in np.linspace(-long / 2, long / 2, 9):
            if radius:
                at = turn + x / radius
                points.append((middle[0] + radius * math.sin(at), middle[1] + radius * math.cos(at)))
            else:
                points.append((middle[0] + x * math.cos(turn), middle[1] - x * math.sin(turn)))
    return points


def pieces():
    """The wall's pieces in order, each with its run: one closed ring of whole pieces."""
    return [(row, run) for row in LINE for run in runs(row)]


def run_outline(run):
    middle, turn, radius, long = run
    points = []
    for x in np.linspace(-long / 2, long / 2, 9):
        if radius:
            at = turn + x / radius
            points.append((middle[0] + radius * math.sin(at), middle[1] + radius * math.cos(at)))
        else:
            points.append((middle[0] + x * math.cos(turn), middle[1] - x * math.sin(turn)))
    return np.array(points)


def joined():
    out = []
    for row in LINE:
        for point in outline(row):
            if not out or math.dist(out[-1], point) > 0.01:
                out.append(point)
    return np.array(out)


def off_line(x, z, line):
    """Distance from a polyline, positive on its outer side (the right hand of its way, seen from above), and whether the nearest point is a true foot, not an end."""
    x, z = np.asarray(x, float), np.asarray(z, float)
    best, side, foot = np.full(x.shape, 1e9), np.ones(x.shape), np.zeros(x.shape, bool)
    closed = bool(np.allclose(line[0], line[-1]))
    for i, (a, b) in enumerate(pairwise(line)):
        way = b - a
        share = ((x - a[0]) * way[0] + (z - a[1]) * way[1]) / float(way @ way)
        t = np.clip(share, 0.0, 1.0)
        dx, dz = x - a[0] - way[0] * t, z - a[1] - way[1] * t
        far = np.hypot(dx, dz)
        nearer = far < best - 1e-9
        inside_run = closed | ~(((i == 0) & (share < -1e-6)) | ((i == len(line) - 2) & (share > 1 + 1e-6)))
        best = np.where(nearer, far, best)
        side = np.where(nearer, np.sign(way[0] * dz - way[1] * dx + 1e-12), side)
        foot = np.where(nearer, inside_run, foot)
    return best * side, foot


def near_line(x, z, line):
    return np.abs(off_line(x, z, np.asarray(line, float))[0])


def around(x, z, shape):
    """Signed distance from the closed outline of the hill: negative inside the city."""
    ring = np.vstack([shape, shape[:1]])
    inside = np.zeros(np.shape(x), bool)
    for a, b in pairwise(ring):
        with np.errstate(divide="ignore", invalid="ignore"):
            cross = (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1]) + a[0]
        inside ^= ((a[1] > z) != (b[1] > z)) & (x < cross)
    return np.where(inside, -1.0, 1.0) * near_line(x, z, ring)


class Ground:
    def __init__(self, rooms):
        self.line = joined()
        self.causeway = [(*spot(p[:2]), p[2]) for p in CAUSEWAY]
        self.pieces = [run_outline(run) for _, run in pieces()]
        self.wet = [spot(cell) for cell, row in rooms.items() if row["terrain"] in WET]
        self.hill = hillside_spec.Hillside(hillside_spec.read()["space:lorien"])

    def hillside(self, x, z):
        east, north = CENTRE[0] + np.asarray(x, float) / CELL, CENTRE[1] - np.asarray(z, float) / CELL
        west, south, far_east, far_north = self.hill.area
        on = (east >= west) & (east <= far_east) & (north >= south) & (north <= far_north)
        return np.where(on, self.hill.height(np.clip(east, west, far_east), np.clip(north, south, far_north)), 0.0)

    def raised(self, x, z):
        out = np.zeros(np.shape(x))
        for (ax, az, ar), (bx, bz, br) in pairwise(self.causeway):
            way = np.array((bx - ax, bz - az))
            t = np.clip(((x - ax) * way[0] + (z - az) * way[1]) / float(way @ way), 0.0, 1.0)
            far = np.hypot(x - ax - way[0] * t, z - az - way[1] * t) - (ar + (br - ar) * t)
            out = np.maximum(out, 1.0 - ease(far, 0.0, 6.0))
        return out * np.maximum(self.behind_brink(x, z), 1.0 - ease(np.abs(x - self.causeway[0][0]), 2.6, 4.6))

    def behind_brink(self, x, z):
        """0 on the fosse's outer brink, 1 a few metres behind it: beside the bridge the causeway's bank comes down before it reaches the brink."""
        return ease(around(x, z, self.line), parts.EDGE_OUT + 0.6, parts.EDGE_OUT + 4.0)

    def paved(self, x, z):
        here = near_line(x, z, [p[:2] for p in self.causeway])
        ring = around(x, z, self.line)
        middle = sum(ROAD) / 2
        round_ = ease(ROAD[1] - middle + 0.5 - np.abs(ring - middle), 0.0, 1.0) * ease(ring, 1.0, 3.0)
        mouth = spot(BRIDGE_ROOM)
        round_ = round_ * (1.0 - ease(CELL / 2 + 1.0 - np.abs(x - mouth[0]), 0.0, 2.0) * ease(mouth[1] + CELL / 2 + 0.6 - z, 0.0, 2.0))
        round_ = round_ * ease(ring, parts.EDGE_OUT + 1.2, parts.EDGE_OUT + 2.6)
        return np.maximum(ease(3.4 - here, 0.0, 1.0), round_)

    def level(self, x, z):
        x, z = np.asarray(x, float), np.asarray(z, float)
        far = np.hypot(x, z)
        ring = around(x, z, self.line)
        swell = 0.3 * np.sin(x / 11.0 + 0.4) * np.sin(z / 13.0) + 0.12 * np.sin(x / 4.3) * np.cos(z / 5.1)
        share = ease(far, SLOPE_FROM, SLOPE_TO)
        up = self.raised(x, z)
        outer = parts.OUTSIDE * (1.0 - up) + swell * (1.0 - up) * ease(ring, 30.0, 40.0) + FOREST_FLOOR * share
        level = np.where(ring < 0.0, 0.0, outer) - 0.06
        level = np.where(ring < 0.0, level + swell * ease(-ring, 12.0, 20.0) * 0.5, level)
        for a in self.wet:
            level = np.where(np.maximum(np.abs(x - a[0]), np.abs(z - a[1])) < CELL / 2 - 0.5, -2.2, level)
        here, foot = off_line(x, z, self.line)
        under = foot & (here > parts.EDGE_IN) & (here < parts.EDGE_OUT)
        beds = [np.interp(np.clip(here + step, parts.EDGE_IN, parts.EDGE_OUT), [p[0] for p in parts.PROFILE], [p[1] for p in parts.PROFILE]) for step in (-SPACING, 0.0, SPACING)]
        return np.where(under, np.minimum(level, np.minimum.reduce(beds) - LIP), level)

    def hidden(self, x, z):
        """Deep under the wall, where no ground is needed."""
        here, foot = off_line(x, z, self.line)
        return foot & (here > parts.EDGE_IN + 2.5) & (here < parts.EDGE_OUT - 2.5)


def on_ground(key, row, hill):
    """Whether a baked room stands on the town's own ground: at height 0, or at any height on the hillside the town states."""
    return row[4] == 0 and (row[5] == 0 or (hill is not None and hill.holds(key)))


def rooms_of(space, whole=False):
    """The rooms of the frame: those on its ground by cell, or all of them in rows."""
    with gzip.open("data/world/edges.json.gz") as handle:
        held = json.load(handle)["frames"][space]["rooms"]
    names = {}
    for path in ("021", "022", "119"):
        for block in Path("data/map/rooms/%s.txt" % path).read_text(encoding="utf-8").split("\nroom ")[1:]:
            name = block.split("\n", 1)[0].removeprefix("room ")
            found = [row[3:] for row in block.split("\n") if row.startswith("id ")]
            if found:
                names[name] = found[0]
    if whole:
        return [((row[0] + 0.5, round(2 * row[1]) / 2 + 0.5), {"id": names.get(key, key), "floor": row[4] * grid.LEVEL_HEIGHT + row[5]}) for key, row in held.items()]
    hill = hillside_spec.on_map("data/map").get(space)
    return {(row[0] + 0.5, round(2 * row[1]) / 2 + 0.5): {"id": names.get(key, key), "terrain": row[9]} for key, row in held.items()
            if on_ground(names.get(key, key), row, hill)}


def kept_cells(ground, rooms):
    waters = {tuple(int(v // CELL) for v in at) for at in ground.wet}
    out = []
    for i in range(-9, 9):
        for j in range(-9, 9):
            x, z = np.meshgrid(np.linspace(i * CELL, (i + 1) * CELL, 9), np.linspace(j * CELL, (j + 1) * CELL, 9))
            here, _ = off_line(x, z, ground.line)
            if np.all(around(x, z, ground.line) < 0.0) and ((i, j) in waters or np.all(np.abs(here) > -parts.EDGE_IN)):
                out.append((i, j))
    return out


def cuts(kept):
    """The land's window less the kept cells, in rows of whole cells."""
    rows = {}
    for i, j in kept:
        rows.setdefault(j, []).append(i)
    far = 3200.0
    top, foot = min(rows) * CELL, (max(rows) + 1) * CELL
    out = [[-far, -far, 2 * far, far + top], [-far, foot, 2 * far, far - foot]]
    for j in sorted(rows):
        at = -far
        for i in [*sorted(rows[j]), None]:
            end = far if i is None else i * CELL
            if end > at:
                out.append([at, j * CELL, end - at, CELL])
            at = far if i is None else (i + 1) * CELL
    return [[round(v, 2) for v in row] for row in out]


def land(ground, kept):
    wide = round(2 * REACH / SPACING) + 1
    axis = np.linspace(-REACH, REACH, wide)
    x, z = np.meshgrid(axis, axis)
    level = ground.level(x, z)
    per = round(CELL / SPACING)
    first = round(REACH / SPACING)
    laid = np.ones((wide - 1, wide - 1), int)
    for i, j in kept:
        laid[first + j * per:first + (j + 1) * per, first + i * per:first + (i + 1) * per] = INSIDE
    hidden, far = ground.hidden(x, z), np.hypot(x, z) > REACH + 1.0
    for gone in (hidden, far):
        laid[gone[:-1, :-1] & gone[1:, :-1] & gone[:-1, 1:] & gone[1:, 1:]] = 0
    steep = np.hypot(*np.gradient(level, SPACING))
    soil = np.clip(0.55 * ease(steep, 0.5, 1.2), 0, 1)
    return {"spacing": SPACING, "reach": REACH, "tile": TILE, "level": packed(level * 100), "soil": packed(soil * 100), "paved": packed(ground.paved(x, z) * 100), "laid": packed(laid)}


def wall(rng):
    out, last = [], ""
    for at, (_, (middle, turn, radius, long)) in enumerate(pieces()):
        last = GATE_KIND if at == GATE_PIECE else rng.choice([k for k in "bcd" if k != last])
        out.append(wall_piece(last, middle, turn, radius, long, WHOLE))
    return out


def wall_piece(kind, middle, turn, radius, long, toe):
    return {"kind": kind, "at": [round(float(middle[0]), 3), round(float(middle[1]), 3)], "turn": round(turn, 5), "curve": [round(radius, 3), round(long / parts.WALL_LONG, 5), toe]}


def stream(ground):
    """The middle line of the water in the fosse: one closed line round the whole ring, under the bridge as everywhere."""
    ring = []
    for row in LINE:
        for middle, turn, radius, long in runs(row):
            for x in np.linspace(-long / 2, long / 2, 7 if radius else 3)[:-1]:
                at = turn + x / radius if radius else turn
                away = np.array((math.sin(at), math.cos(at)))
                base = middle + away * radius if radius else middle + x * np.array((math.cos(turn), -math.sin(turn)))
                ring.append(base + away * parts.FOSSE_AT)
    ring.append(ring[0])
    return [[[round(float(v), 2) for v in p] for p in ring]]


def river_line():
    points = np.array(RIVER)
    padded = np.vstack([2 * points[0] - points[1], points, 2 * points[-1] - points[-2]])
    out = []
    for a, b, c, d in zip(padded, padded[1:], padded[2:], padded[3:], strict=False):
        steps = max(2, round(float(np.linalg.norm(c - b)) / 30.0))
        for t in np.arange(steps) / steps:
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array([*out, points[-1]])


def meadow(x, z, start=205.0):
    """The open meadow that falls from the foot of the hill to the river, as seen from the great platform: 1 inside, 0 outside."""
    far = np.hypot(x, z)
    away = np.abs(np.arctan2(x, z) - MEADOW_TURN) + 0.03 * np.sin(far / 31.0) + 0.02 * np.sin(far / 13.0 + 1.0)
    return ease(MEADOW_WIDE - away, 0.0, 0.07) * ease(far, start, start + 85.0) * (1.0 - ease(far, 640, 760))


def valley(x, z, off):
    far = np.hypot(x, z)
    rolls = 7.0 * np.sin(x / 113 + 1.3) * np.sin(z / 141 + 0.4) + 5.0 * np.sin((0.8 * x + 0.6 * z) / 71 + 2.0) + 11.0 * np.sin(x / 330 + 0.5) * np.cos(z / 290 + 0.9) - 4.0
    hills = 34.0 * np.sin(x / 1130 + 2.1) * np.sin(z / 960 + 0.7) + 16.0 * np.sin((x - 0.7 * z) / 520)
    ground = FOREST_FLOOR + parts.OUTSIDE + rolls * ease(far, 225, 460) + hills * ease(far, 900, 2300)
    share = np.maximum(np.exp(-(off / 190.0) ** 2) * ease(far, 250, 420), 0.92 * meadow(x, z))
    return ground * (1 - share) + (RIVER_LEVEL - 1.5 + 3.0 * np.minimum(off / 62.0, 3.0)) * share


def forest(line, ground):
    rng = np.random.default_rng(1224)
    steps = math.ceil(PICTURES_TO / FOREST_GAP / 0.866)
    j, i = np.meshgrid(np.arange(-steps, steps + 1), np.arange(-steps, steps + 1), indexing="ij")
    x = ((i + 0.5 * (j % 2)) * FOREST_GAP).ravel() + rng.uniform(-6, 6, i.size)
    z = (j * FOREST_GAP * 0.866).ravel() + rng.uniform(-6, 6, i.size)
    far = np.hypot(x, z)
    off = near_line(x, z, line)
    stay = (far > FOREST_FROM + 16 * rng.random(far.size)) & (far < PICTURES_TO) & (off > RIVER_HALF + 14 + 26 * rng.random(far.size)) & ((far < 620) | (rng.random(far.size) < 0.8))
    stay &= np.random.default_rng(7).random(far.size) > 0.97 * meadow(x, z, 60.0)
    stay &= near_line(x, z, [p[:2] for p in ground.causeway]) > 13.0
    x, z, far, off = x[stay], z[stay], far[stay], off[stay]
    size = np.where(far < 165, rng.uniform(0.42, 0.62, far.size), rng.uniform(0.6, 0.98, far.size)) * np.where(far > 620, 1.1, 1.0)
    level = np.where(far < REACH, ground.level(x, z) - 0.2, valley(x, z, off) - 0.3)
    turn, tone = rng.uniform(0, math.tau, far.size), rng.random(far.size)
    rows = np.stack([x * 20, level * 20, z * 20, turn * 1000, size * 1000, tone * 1000], axis=1)
    near = far < FOREST_TO
    groups = [{"file": FOLDER + "mallorn-wood-trunk", "wear": "", "rows": packed(rows[near])}]
    for wear, low, high in (("mass", 0.0, 0.5), ("mass_deep", 0.5, 0.78), ("mass_green", 0.78, 1.01)):
        groups.append({"file": FOLDER + "mallorn-wood-crown", "wear": wear, "rows": packed(rows[near & (tone >= low) & (tone < high)])})
    return {"groups": groups, "pictures": packed(rows[far >= FOREST_TO]), "picture": FOLDER + "mallorn-far"}


def sheet(line):
    rings = [165.0 * (OUTER / 165.0) ** (i / 52) for i in range(53)]
    steps = 224
    turn = math.tau * np.arange(steps + 1) / steps
    x, z = (np.array([[r * f(t) for t in turn] for r in rings]) for f in (math.sin, math.cos))
    far, off = np.hypot(x, z), near_line(x, z, line)
    open_ = ease(off, RIVER_HALF + 18, RIVER_HALF + 70)
    leafy = ease(far, PICTURES_TO - 130, PICTURES_TO - 20)
    level = valley(x, z, off) - 0.7 + 20.5 * leafy * open_ + 70.0 * (far / OUTER) ** 2
    return {"steps": steps, "rings": [round(r, 2) for r in rings], "level": packed(level.ravel() * 20), "leafy": packed((leafy * open_).ravel() * 1000)}


def ribbon(line):
    way = np.gradient(line, axis=0)
    side = np.stack([way[:, 1], -way[:, 0]], axis=1) / np.linalg.norm(way, axis=1)[:, None]
    half = RIVER_HALF * (1.0 + 0.16 * np.sin(np.arange(len(line)) * 0.9))[:, None]
    lift = 70.0 * (np.hypot(line[:, 0], line[:, 1]) / OUTER) ** 2
    return [[round(float(v), 2) for v in (*a, RIVER_LEVEL + 0.5 + up, *b)] for a, b, up in zip(line - side * half, line + side * half, lift, strict=True)]


def spots(rng, ground, count, box):
    """Chance places with what the ground says of each."""
    x, z = np.array([(rng.uniform(box[0], box[1]), rng.uniform(box[2], box[3])) for _ in range(count)]).T
    way = near_line(x, z, [p[:2] for p in ground.causeway])
    return zip(x, z, around(x, z, ground.line), ground.level(x, z), ground.paved(x, z), way, strict=True)


def in_room(x, z, rooms, more):
    return any(max(abs(x - a[0]), abs(z - a[1])) < CELL / 2 + more for a in rooms)


def grove(rng, ground, rooms):
    """Mallorns on the open ground between the rooms, inside the wall and on the shelf outside it."""
    held, trunks = [spot(cell) for cell in rooms], [spot(tree[0]) for tree in TREES]
    out = []
    for x, z, ring, level, paved, way in spots(rng, ground, 9000, (-150, 150, -150, 150)):
        if not (ring < -11.0 or 33.0 < ring < 52.0) or paved > 0.01 or way < 13.0:
            continue
        if in_room(x, z, held, 1.2) or any(math.hypot(x - t[0], z - t[1]) < 11.0 for t in trunks) or any(math.hypot(x - row[0], z - row[1]) < 8.5 for row in out):
            continue
        out.append((x, z, level - 0.15, rng.uniform(0, math.tau), rng.uniform(0.32, 0.55) if ring > 0 else rng.uniform(0.45, 0.8), ring < 0))
    inside = []
    for row in out:
        if row[5] and all(math.hypot(row[0] - other[0], row[1] - other[1]) >= GROVE_APART for other in inside):
            inside.append(row)
    return [[round(float(v), 3) for v in row[:5]] for row in out if not row[5] or row in inside]


def lawn(rng, ground, rooms):
    held = {"grass": [], "elanor": [], "niphredil": []}
    taken, trunks = [spot(cell) for cell, row in rooms.items() if row["id"] not in LAWN_ROOMS], [spot(tree[0]) for tree in TREES]
    beds = [(rng.uniform(-70, 75), rng.uniform(-70, 75), rng.uniform(3, 8), rng.choice(("elanor", "niphredil"))) for _ in range(44)] + [(-8, 8, 6, "niphredil"), (-3, 12, 5, "elanor")]
    beds += [(a + rng.uniform(-6, 6), b + rng.uniform(-6, 6), 4.0, kind) for (a, b), kind in ((spot((420.0, -149.2)), "elanor"), (spot((422.6, -149.6)), "niphredil"))]
    for x, z, ring, level, paved, _ in spots(rng, ground, 16000, (-80, 80, -80, 124)):
        if not (ring < -10.0 or (24.5 < ring < 40.0 and z > 60.0)) or paved > 0.2:
            continue
        if in_room(x, z, taken, 0.0) or any(math.hypot(x - t[0], z - t[1]) < 4.0 for t in trunks):
            continue
        kind = "grass"
        for a, b, wide, flower in beds:
            if math.hypot(x - a, z - b) < wide * (0.6 + 0.5 * rng.random()):
                kind = flower
        held[kind].append((x * 20, ((max(-0.03, level) if ring < 0 else level) + float(ground.hillside(x, z))) * 100, z * 20, rng.uniform(0, 6283), rng.uniform(750, 1350), 0))
    return [{"file": FOLDER + "lawn-" + kind, "wear": "blades", "until": LAWN_TO, "rows": packed(rows)} for kind, rows in held.items()]


def gate_frame():
    """Where the gate's piece stands: the foot of its lane on the wall's line, the way along the wall and the way out."""
    middle, turn, _, _ = pieces()[GATE_PIECE][1]
    out = away(turn)
    return middle, np.array((out[1], -out[0])), out


def on_gate(across, off):
    foot, along, out = gate_frame()
    return foot + along * across + out * off


def gate_seat():
    """The two leaves of the Great Gates in the frame of the way's own door (WayObject.window_transform()): the middle of the east side of the bridge's room, X to the north and Z to the east."""
    foot = on_gate(0.0, parts.LEAF_AT)
    door = spot(BRIDGE_ROOM) + np.array((CELL / 2, 0.0))
    turn = (math.radians(GATE_TURN) - math.pi / 2) % math.tau
    hinge = parts.LEAF_WIDE + 0.005
    leaves = [{"hinge": [round(side * hinge, 3), 0.03, 0.0], "axis": [0.0, -side, 0.0], "stretch": [-side, 1.0, 1.0]} for side in (-1.0, 1.0)]
    hung = {"path": "res://assets/%sgate-leaf.glb" % FOLDER, "size": [2 * parts.LEAF_WIDE, parts.LEAF_HIGH, parts.LEAF_THICK], "offset": [0.0, 0.0, 0.0], "shade": 0, "leaves": leaves, "stands": {"a": {"turned": False, "foot": 0.0, "out": 0.0}}}
    return {"seats": {"a": {"at": [round(float(door[1] - foot[1]), 3), round(float(foot[0] - door[0]), 3)], "turn": round(turn, 5)}}, "leaf": {"look": "", "hung": hung}}


def walks():
    """The stops of one who walks between two rooms where the straight line would cross the turf: along the landing to the middle of the lane, and out of the lane's inner end."""
    stops = {"21954|21955": ((-2.0, 12.0), (0.0, 11.0)), "21955|21956": ((0.0, parts.MOUTH_IN - 0.6),)}
    return {rooms: [[round(float(v), 2) for v in on_gate(*at)] for at in line] for rooms, line in stops.items()}


def clear():
    """The ground of the room behind the gate that the lane's inner end takes, in strips from the room's middle (x, z, width, depth): no post, bush or tree stands there."""
    strips = []
    for off in np.arange(-1.0, parts.MOUTH_IN - 1.5, -1.5):
        corners = np.array([on_gate(side * parts.PASS_HALF, d) for side in (-1, 1) for d in (off, off - 1.5)]) - spot(PATH_ROOM)
        low, high = corners.min(axis=0), corners.max(axis=0)
        strips.append([round(float(v), 2) for v in (*low, *(high - low))])
    return {"21956": strips}


def clearings():
    """The room over each flet that the trunk tree's leaves are kept out of, in the city's metres, with the tree at its corner."""
    out = []
    for name, (centre, down) in FRAMES.items():
        for cell, row in rooms_of(name, whole=True):
            if row["id"] not in CLEARED:
                continue
            x, z = (cell[0] - centre[0]) * CELL, -(cell[1] - centre[1]) * CELL
            floor = down + row["floor"]
            box = (x - CLEAR_HALF, floor - CLEAR_FOOT, z - CLEAR_HALF, x + CLEAR_HALF, floor + CLEARED[row["id"]], z + CLEAR_HALF)
            out.append((np.array((x, z)), [round(float(v), 2) for v in box]))
    return out


def tree_rows():
    boxes = clearings()
    rows = []
    for at, size, turn, stair in TREES:
        row = {"at": [round(float(v), 2) for v in spot(at)], "size": size, "turn": round(math.radians(turn), 4), "stair": stair}
        held = sorted(box for corner, box in boxes if np.allclose(np.abs(spot(at) - corner), CELL / 2))
        if held:
            row["clear"] = held
        rows.append(row)
    return rows


def frames_table(ground, rooms):
    """What the game asks before it draws: which land is cut away in each frame, and the flet each room stands on."""
    kept = kept_cells(ground, rooms)
    frames, flets = {}, {}
    for name, (centre, down) in FRAMES.items():
        frames[name] = {"city": "res://data/house_kit/lorien_city.json", "centre": list(centre), "down": down, "cuts": [[-3200.0, -3200.0, 6400.0, 6400.0]] if down else cuts(kept)}
        for cell, row in rooms_of(name, whole=True):
            if row["id"] not in FLETS:
                continue
            here = np.array(cell) - np.array(centre)
            corners = [[east, south] for east in (-1, 1) for south in (-1, 1) for tree in TREES if np.allclose(here + (east / 2, -south / 2), np.array(tree[0]) - np.array(CENTRE))]
            rail, said = FLETS[row["id"]]
            flets[row["id"]] = {"frame": name, "rail": rail, "said": said, "trunk": corners[0] if corners else [],
                                **({"living_wall": LIVING_WALL[row["id"]]} if row["id"] in LIVING_WALL else {}),
                                **({"stands": STANDS[row["id"]]} if row["id"] in STANDS else {}),
                                **({"chimes": CHIMES[row["id"]]} if row["id"] in CHIMES else {}),
                                **({"drapes": DRAPES[row["id"]]} if row["id"] in DRAPES else {}),
                                **({"dividers": DIVIDERS[row["id"]]} if row["id"] in DIVIDERS else {})}
    return {"_what": "The frames that Caras Galadhon is drawn round and the flets its rooms stand on (FEAT.751), written by tools/house_lab/lorien_city.py. said: the words of the room that give or refuse a rail. laid: rooms whose floor, walls and rails are parts of the city, by their words. gates: how a way's own door hangs in a gate of the city. clear: the ground of a room that the gate's lane keeps free.",
            "screen_opening": SCREEN_OPENING, "laid": LAID, "gates": {GATE_WAY: gate_seat()}, "walks": walks(), "clear": clear(), "frames": frames, "flets": {key: flets[key] for key in sorted(flets)}}


def scene():
    rng = random.Random("caras-galadhon")
    rooms = rooms_of("space:lorien")
    ground = Ground(rooms)
    kept = kept_cells(ground, rooms)
    line = river_line()
    return {"_what": "The dressing of Caras Galadhon round its rooms (FEAT.751), written by tools/house_lab/lorien_city.py; metres from the middle of the ring, x east, z south.",
            "land": land(ground, kept), "wall": wall(rng), "lamps": [[round(float(v), 2) for v in (*on_gate(x, z), y)] for x, y, z in parts.LAMPS], "wall_near": WALL_NEAR, "blades_to": BLADES_TO,
            "water": {"level": parts.WATER_LEVEL, "half": parts.STREAM_HALF, "lines": stream(ground)},
            "trees": tree_rows(),
            "stair": {"high": parts.HIGH, "steps": parts.STAIR_STEPS, "rise": parts.STEP_RISE, "turn": round(parts.STEP_TURN, 6)},
            "near_to": NEAR_TO, "mid_to": MID_TO, "grove": grove(rng, ground, rooms), "lawn": lawn(rng, ground, rooms),
            "forest": {**forest(line, ground), "sheet": sheet(line), "river": ribbon(line)}}


def main():
    parser = argparse.ArgumentParser(description="Writes the dressing of Caras Galadhon round its rooms")
    parser.add_argument("--out", default="data/house_kit")
    args = parser.parse_args()
    rooms = rooms_of("space:lorien")
    (Path(args.out) / "lorien_city.json").write_text(json.dumps(scene(), separators=(",", ":")) + "\n", encoding="utf-8")
    (Path(args.out) / "mallorn_frames.json").write_text(json.dumps(frames_table(Ground(rooms), rooms), indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
