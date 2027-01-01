"""What grows in a natural cave, chosen room by room: stalagmites, stalactites, columns, flowstone, rubble and small stones.

The walked part of a room stays free. Nothing stands on a walking line, an aisle beside it or where figures stand; what hangs over them ends
above a head. Dug and finished rooms grow nothing; natural rock in columns or worn by water grows only what
its words hang in it. Where a way up or down stands is the game's to know (RoomLayout): it leaves out what touches one.
A piece: {kind, x, z (the room's frame: east, south of its middle), y (over the room's floor: its foot, or its top if it hangs), yaw, scale, stretch}."""
from __future__ import annotations

import zlib
from dataclasses import dataclass

import numpy as np

from bake.cave_shell import carved_volume, isles, mesh, pits, worn
from bake.cave_shell import rooms as room_data
from bake.cave_shell.field import segment
from bake.cave_shell.query import STAND, WAY_HALF

HEAD = 2.7            # units over the floor a hanging tip keeps above the walked part
LEAST_TIP = 0.9       # and over any floor
GRID = 0.5
TAU = 2.0 * np.pi
GAP = 0.35            # units between two pieces
ROOF_LEAN = 2.0       # units a natural wall curls in by its top: what hangs keeps this far in
WALL_BAND = (0.35, 1.1)
WALL_FOOT = 1.2       # units over the ground from which what runs down a wall is set against the rock
CARVED_LOOKS = (0.4, 1.2, 2.0)   # units over the ground the carved rock is looked for at, so that nothing grows inside it
SINK = 0.12           # how far a foot goes into the floor
ROOF_SINK = 0.25      # how far a top goes into the ceiling
COLUMN_STRETCH = (0.75, 1.5)
FREE_PER_PIECE = {"passage": 32.0, "chamber": 18.0, "high": 14.0}
SECTORS = 4           # a room's sides, which take its pieces in turn so that no side stays bare
MOST = {"passage": 3, "chamber": 8, "high": 11}
STONES = {"passage": 2, "chamber": 4, "high": 5}   # clumps of small stones, over the pieces
NAMED_MORE, NAMED_LEAST = 3, 5   # how many more pieces a room whose text names dripstone grows, and the fewest it has
APRON_CORE, APRON_REACH, APRON_RISE, APRON_MOST = 0.7, 2.2, 0.42, 0.5   # a piece's foot, of its radius; how far and high the floor swells round it


@dataclass(frozen=True)
class Kind:
    """A piece that grows or lies in a cave: where it stands (floor, ceiling, column, wall), its radius, its height or how far it hangs, the
    units it keeps off the walked part, its scale range (least, most), its weights in a passage, a chamber and a high hall, its weight in a
    damp room (`wet`) and in a collapsed one (`fallen`: what fell, not what grew)."""
    name: str
    place: str
    radius: float
    size: float
    aisle: float
    least: tuple
    most: float
    weights: tuple
    wet: float = 1.0
    fallen: float = 0.0


KINDS = [
    Kind("stalagmite_tall", "floor", 0.6, 3.0, 0.7, (0.55, 1.0), 1.0, (0.3, 1.2, 1.6)),
    Kind("stalagmite_stout", "floor", 1.0, 2.0, 0.7, (0.6, 1.0), 1.0, (0.1, 1.0, 1.2)),
    Kind("stalagmite_cluster", "floor", 1.4, 2.0, 0.7, (0.6, 1.0), 1.0, (0.1, 0.9, 1.1)),
    Kind("stalagmite_broken", "floor", 1.1, 1.7, 0.7, (0.6, 1.0), 1.0, (0.1, 0.5, 0.6), fallen=0.4),
    Kind("stalagmite_nubs", "floor", 1.2, 0.35, 0.15, (0.6, 1.1), 1.1, (1.2, 1.2, 1.0), 1.3),
    Kind("flowstone_mound", "floor", 1.5, 0.7, 0.2, (0.6, 1.0), 1.0, (0.2, 0.7, 0.8), 2.5),
    Kind("rubble", "floor", 1.4, 1.5, 0.6, (0.45, 0.85), 1.0, (0.2, 0.4, 0.5), 0.6, fallen=3.0),
    Kind("stalactite_slender", "ceiling", 0.35, 1.5, 0.0, (0.6, 1.1), 1.1, (1.5, 1.6, 1.4), 1.3),
    Kind("stalactite_stout", "ceiling", 0.7, 1.4, 0.0, (0.6, 1.0), 1.0, (0.3, 0.8, 1.0)),
    Kind("stalactite_long", "ceiling", 0.4, 2.6, 0.0, (0.6, 1.0), 1.0, (0.0, 0.5, 1.3), 1.3),
    Kind("stalactite_cluster", "ceiling", 1.2, 1.6, 0.0, (0.6, 1.0), 1.0, (0.3, 1.0, 1.2), 1.3),
    Kind("stalactite_curtain", "ceiling", 1.6, 1.6, 0.0, (0.6, 1.0), 1.0, (0.2, 0.6, 0.8), 2.5),
    Kind("column_slender", "column", 0.7, 3.6, 0.9, (0.75, 1.0), 1.0, (0.0, 0.25, 0.6), 1.2),
    Kind("column_massive", "column", 1.3, 4.0, 1.1, (0.8, 1.0), 1.0, (0.0, 0.05, 0.4)),
    Kind("flowstone_wall", "wall", 1.6, 3.0, 0.4, (0.6, 1.0), 1.0, (0.1, 0.5, 0.7), 4.0),
]
STONE = Kind("stones", "floor", 0.8, 0.25, 0.1, (0.6, 1.2), 1.2, (0, 0, 0))
RIM = Kind("rim_stones", "floor", 0.8, 0.25, 0.0, (0.5, 1.0), 1.0, (0, 0, 0))
INDEX = {k.name: i for i, k in enumerate(KINDS + [STONE, RIM])}
GROWING = ("natural", "collapsed")
NAMED_ONLY = ("columnar", "water-worn")
HANGING = ("ceiling", "wall")
RIM_OUT = 0.3
RIM_COUNT = 6
MOUTH_SECTOR = 0.9
PAIR_KINDS = ("stalactite_long", "stalactite_slender", "stalactite_stout")
PAIR_APART = 6.0


def size_of(place, r):
    if not r.chamber:
        return 0
    return 2 if mesh.room_height(place, r) >= mesh.HEIGHT["high"] or r.reach else 1


def model_clearance(models, x, y):
    clearance = np.inf
    for _, box in models:
        clearance = np.minimum(clearance, mesh.past_box(box, x, y))
    return clearance


class RoomGrid:
    """A room's candidate points, with what each is: depth, distance off the walked part, floor and ceiling."""

    def __init__(self, f, r):
        self.f = f
        (cx, cy), (hx, hy) = r.centre, r.half
        xs = np.arange(cx - hx + GRID / 2, cx + hx, GRID)
        ys = np.arange(cy - hy + GRID / 2, cy + hy, GRID)
        self.X, self.Y = np.meshgrid(xs, ys)
        self.depth = -f(self.X, self.Y)
        off = np.full(self.X.shape, 1e9)
        for ax, ay, bx, by in f.lines + f.secret_lines:
            if min(ax, bx) > cx + hx + 8 or max(ax, bx) < cx - hx - 8 or min(ay, by) > cy + hy + 8 or max(ay, by) < cy - hy - 8:
                continue
            off = np.minimum(off, segment(self.X, self.Y, ax, ay, bx, by) - WAY_HALF)
        for o in f.members:
            off = np.minimum(off, np.hypot(self.X - o.centre[0], self.Y - o.centre[1]) - STAND)
        self.model_clearance = model_clearance(mesh.floor_model_boxes(f), self.X, self.Y)
        self.off = np.minimum(off, pits.off(f, self.X, self.Y))
        self.floor = mesh.floor_field(f, self.X, self.Y, -self.depth, mesh.SEED) - r.floor
        if r.wet:
            self.floor = np.maximum(self.floor, 0.0)
        base = mesh.heights(f, self.X, self.Y)[1]
        self.roof = mesh.roof_field(f, self.X, self.Y, -self.depth, base, mesh.SEED) - r.floor
        self.clear = self.depth
        self.rock = self.carved(r)
        self.head = HEAD * r.size.head
        e = 0.1
        gx, gy = -f(self.X + e, self.Y) + f(self.X - e, self.Y), -f(self.X, self.Y + e) + f(self.X, self.Y - e)
        size = np.maximum(np.hypot(gx, gy), 1e-9)
        self.fx, self.fy = gx / size, gy / size

    def carved(self, r):
        """The carved rock round the room, its roof and walls read into the grid; None where none is carved."""
        if not worn.on(self.f):
            return None
        rock = carved_volume.Around(self.f, r)
        if not rock.any:
            return None
        x, y = self.X.ravel(), self.Y.ravel()
        self.roof = rock.roof(x, y, (self.roof + r.floor).ravel()).reshape(self.X.shape) - r.floor
        self.clear = np.minimum(self.depth, rock.nearest(x, y, CARVED_LOOKS).reshape(self.X.shape))
        return rock


def allowed(g, k, scale):
    """Where `k` at `scale` may stand in the room."""
    radius = k.radius * scale
    if k.place == "wall":
        return (g.depth >= WALL_BAND[0]) & (g.depth <= WALL_BAND[1]) & (g.off >= radius + k.aisle) & (g.roof - g.floor >= k.size * scale + 0.3)
    if k.place == "floor":
        return (g.clear >= radius * 0.7 + 0.12 * k.size * scale) & (g.off >= radius + k.aisle)
    if k.place == "column":
        tall = g.roof - g.floor + SINK + ROOF_SINK
        fit = tall / (k.size * scale)
        return (g.clear >= radius + ROOF_LEAN * 0.5) & (g.off >= radius + k.aisle) & (fit >= COLUMN_STRETCH[0]) & (fit <= COLUMN_STRETCH[1])
    tip = g.roof + ROOF_SINK - k.size * scale
    return (g.depth >= radius + ROOF_LEAN) & (tip - g.floor >= LEAST_TIP) & ((g.off >= radius) | (tip - g.floor >= g.head))


def piece(g, r, k, at, scale, rng):
    (cx, cy) = r.centre
    x, y = float(g.X[at]), float(g.Y[at])
    yaw = float(rng.uniform(0.0, TAU))
    stretch = 1.0
    if k.place == "wall":
        yaw = float(np.arctan2(g.fx[at], -g.fy[at]))
        into, deep = (float(g.fx[at]), float(g.fy[at])), float(g.depth[at])
        back = g.rock.back(x - into[0] * deep, y - into[1] * deep, into, np.linspace(WALL_FOOT, max(k.size * scale, WALL_FOOT), 5)) if g.rock is not None else 0.0
        x, y = x - into[0] * back, y - into[1] * back
    elif k.name == "stalactite_curtain":
        yaw = float(np.arctan2(g.fx[at], -g.fy[at]))
    if k.place == "ceiling":
        height = float(g.roof[at]) + ROOF_SINK
    else:
        height = float(g.floor[at]) - SINK
    if k.place == "column":
        stretch = (float(g.roof[at]) + ROOF_SINK - height) / (k.size * scale)
    return {"kind": k.name, "x": round(x - cx, 3), "z": round(cy - y, 3), "y": round(height, 3),
            "yaw": round(yaw % TAU, 3), "scale": round(scale, 3), "stretch": round(stretch, 3)}


def kinds_named(name):
    families = ("stalactite_", "stalagmite_", "flowstone_") if name == "dripstone" else (name + "_",)
    return [k for k in KINDS if k.name.startswith(families)]


def hanging_kinds(r):
    return [k for name in r.named_growth for k in kinds_named(name) if k.place in HANGING]


def hangs_by_name(r):
    return r.owner == "natural" and r.form in NAMED_ONLY and bool(hanging_kinds(r))


def over_water_kinds(r):
    if not room_data.open_water(r) or r.owner != "natural" or r.form not in ("natural",) + NAMED_ONLY:
        return []
    return [k for k in hanging_kinds(r) if k.place == "ceiling"]


def clear_of_bridge_openings(f, g, r):
    keep = np.ones(g.X.shape, bool)
    for deck in f.place.rooms.values():
        if deck.storey > r.storey and room_data.deck_over_water(deck, r):
            x0, y0, x1, y1 = room_data.overlap(deck, r)
            reach = max(k.radius for k in KINDS if k.place == "ceiling")
            keep &= (x0 - reach > g.X) | (x1 + reach < g.X) | (y0 - reach > g.Y) | (y1 + reach < g.Y)
    return keep


def pair_spots(g, r, keep, radius):
    mirrored = keep & keep[:, ::-1] & (r.centre[0] > g.X)
    apart = 2.0 * (r.centre[0] - g.X)
    mirrored &= (apart >= 2.0 * radius + GAP) & (apart <= PAIR_APART)
    if not mirrored.any():
        return None
    score = g.depth - np.abs(g.Y - r.centre[1]) - 0.5 * apart
    row, column = np.unravel_index(np.argmax(np.where(mirrored, score, -1e9)), g.X.shape)
    return (row, column), (row, g.X.shape[1] - 1 - column)


def plan_pair(g, r, keep, rng):
    kinds = {k.name: k for k in KINDS}
    for name in PAIR_KINDS:
        k = kinds[name]
        for scale in (k.most, k.least[0]):
            spots = pair_spots(g, r, keep & allowed(g, k, scale) & (g.model_clearance >= k.radius * scale), k.radius * scale)
            if spots:
                yaw = float(rng.uniform(0.0, TAU))
                return [dict(piece(g, r, k, at, scale, rng), yaw=round(yaw, 3)) for at in spots]
    return []


def plan_room(f, r):
    """The pieces of room `r`, the same on every bake."""
    over_water = over_water_kinds(r) if r.wet else []
    if (r.wet and not over_water) or (not r.wet and not (r.form in GROWING or hangs_by_name(r))):
        return []
    g = RoomGrid(f, r)
    clear = clear_of_bridge_openings(f, g, r) if r.wet else np.ones(g.X.shape, bool)
    rng = np.random.default_rng(zlib.crc32(("formations:" + r.id).encode()))
    which = size_of(f.place, r)
    label = ("passage", "chamber", "high")[which]
    free = float(((g.depth > 0.4) & (g.off > 0.5)).sum()) * GRID * GRID
    area = max(1, round(r.width * r.height))
    count = min(MOST[label] * area, int(free / FREE_PER_PIECE[label] + rng.uniform(0.0, 1.0)))
    if r.wet and r.paired:
        return plan_pair(g, r, clear, rng)
    if r.named_growth:
        count = min((MOST[label] + NAMED_MORE) * area, max(count + NAMED_MORE * area, NAMED_LEAST * area))
    if r.form == "collapsed":
        weights = np.array([k.fallen for k in KINDS], float)
    elif r.wet or r.form in NAMED_ONLY:
        hanging = over_water or hanging_kinds(r)
        weights = np.array([k.weights[which] if k in hanging else 0.0 for k in KINDS], float)
    else:
        weights = np.array([k.weights[which] * (k.wet if r.tone == "damp" else 1.0) for k in KINDS], float)
    taken, out = [], []
    bearing = np.floor((np.arctan2(g.Y - r.centre[1], g.X - r.centre[0]) + np.pi + rng.uniform(0.0, TAU)) / TAU * SECTORS).astype(int) % SECTORS
    turn = [int(rng.integers(SECTORS))]

    def place_one(k, scale):
        keep = allowed(g, k, scale) & (g.model_clearance >= k.radius * scale) & clear
        radius = k.radius * scale
        for x, y, other in taken:
            keep = keep & (np.hypot(g.X - x, g.Y - y) >= radius + other + GAP)
        if not keep.any():
            return False
        side = keep & (bearing == turn[0] % SECTORS)
        keep = side if side.any() else keep
        score = rng.random(g.X.shape) - np.clip(g.depth, 0.0, 8.0) * 0.09
        for x, y, other in taken:
            score += 0.35 * np.exp(-((np.hypot(g.X - x, g.Y - y) - radius - other) / 2.5) ** 2)
        at = np.unravel_index(np.argmax(np.where(keep, score, -1e9)), g.X.shape)
        out.append(piece(g, r, k, at, scale, rng))
        taken.append((float(g.X[at]), float(g.Y[at]), radius if k.place != "ceiling" else radius * 0.6))
        turn[0] += 1
        return True

    if r.form == "natural":
        for family in r.named_growth:
            variants = [k for k in kinds_named(family) if k.name != "stalagmite_broken" and (not r.wet or k in over_water)]
            if not variants:
                continue
            rng.shuffle(variants)
            for k in variants:
                if place_one(k, float(rng.uniform(k.least[0], k.most))) or place_one(k, k.least[0]):
                    break

    for _ in range(count - len(out)):
        for _try in range(4):
            if weights.sum() <= 0:
                break
            i = int(rng.choice(len(KINDS), p=weights / weights.sum()))
            k = KINDS[i]
            if place_one(k, float(rng.uniform(k.least[0], k.most))):
                if k.place in ("column", "wall") or k.name == "stalactite_curtain":
                    weights[i] *= 0.25
                break
            weights[i] = 0.0
    for _ in range(STONES[label] * area if free > 12.0 and r.form in GROWING and not r.wet else 0):
        place_one(STONE, float(rng.uniform(STONE.least[0], STONE.most)))
    return out


def rim_stones(f, r):
    """The stones on the rim of each opening the shell cuts in room `r`'s floor (ways.shaft_boxes()): just outside its outline
    (ways.opening_field() = RIM_OUT), none in the sector of the way's mouth, where one steps off."""
    from bake.ways import way_records
    from bake.cave_shell import ways
    out = []
    models = mesh.floor_model_boxes(f)
    for (k, direction), anchor in getattr(f.place, "way_spots", {}).items():
        if k != r.id or direction != "down" or anchor.get("hidden"):
            continue
        box = ways.hole_box(anchor, r)
        mx, my = (box[0] + box[2]) / 2.0, (box[1] + box[3]) / 2.0
        ax, ay = way_records.arrow_spot(anchor, r.way_frame)
        mouth = np.arctan2(ay - my, ax - mx)
        rng = np.random.default_rng(zlib.crc32(("rim:" + r.id + ":" + direction).encode()))
        start = rng.uniform(0.0, TAU)
        for i in range(RIM_COUNT):
            angle = start + TAU * (i + rng.uniform(-0.25, 0.25)) / RIM_COUNT
            if abs((angle - mouth + np.pi) % TAU - np.pi) < MOUTH_SECTOR:
                continue
            dx, dy = np.cos(angle), np.sin(angle)
            lo, hi = 0.0, max(box[2] - box[0], box[3] - box[1]) + 2.0
            for _ in range(24):
                mid = (lo + hi) / 2.0
                lo, hi = (mid, hi) if ways.opening_field(mx + dx * mid, my + dy * mid, box) < RIM_OUT else (lo, mid)
            x, y = np.array([mx + dx * lo]), np.array([my + dy * lo])
            if f(x, y)[0] > 0.0:
                continue
            ground = float(mesh.floor_field(f, x, y, f(x, y), mesh.SEED)[0]) - r.floor
            scale = float(rng.uniform(RIM.least[0], RIM.least[1]))
            if model_clearance(models, x[0], y[0]) < RIM.radius * scale:
                continue
            out.append({"kind": RIM.name, "x": round(float(x[0]) - r.centre[0], 3), "z": round(r.centre[1] - float(y[0]), 3),
                        "y": round(ground - SINK, 3), "yaw": round(float(rng.uniform(0.0, TAU)), 3), "scale": round(scale, 3), "stretch": 1.0})
    return out


def room_pieces(f, r):
    return [] if isles.smooth(f, r) else plan_room(f, r) + rim_stones(f, r)


def aprons(f, plans):
    """The floor's build-up round what stands on it (aprons.py), from the rooms' pieces. Small stones lie on the ground and raise none."""
    kinds = {k.name: k for k in KINDS}
    out = []
    for r in f.members:
        for p in plans.get(r.id, ()):
            k = kinds.get(p["kind"])
            if k is None or k.place not in ("floor", "column"):
                continue
            core = k.radius * p["scale"] * APRON_CORE
            out.append((r.centre[0] + p["x"], r.centre[1] - p["z"], core * APRON_REACH + 0.5, min(APRON_MOST, core * APRON_RISE + 0.06), core))
    return out
