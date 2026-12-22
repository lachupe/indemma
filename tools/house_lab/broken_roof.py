from __future__ import annotations

import math
from typing import NamedTuple

from bake.edges import plots
from bake.room_rules.side_records.kit_house import HALF, HOLED
from tools.house_lab import hull as H
from tools.house_lab import parts as P

BAND = 0.75
CLEAR, FROM_CHIMNEY, FROM_END = 1.0, 0.6, 2.4
RAFTER, RAFTER_DEEP, RAFTER_EACH, SINK, SEAT = 0.16, 0.2, 1.05, 0.02, 0.4
BATTEN, STUB = 0.1, 0.6
BEAM, BEAM_DEEP, BEAM_BACK = 0.24, 0.3, 1.0
LIP, LIP_LOW = 0.45, 0.15
BARE_REACH = 2.3
CHIMNEY_HALF = 0.75
BOARD_DOWN, BOARD_THICK, BOARD_COLOUR = 0.14, 0.08, "1f1b18"
WIDE = ((-0.7, 0.8), (-1.5, 1.2), (-1.2, 1.7), (-1.7, 1.0), (-0.6, 0.7))
SMALL = ((-0.6, 0.9), (-1.2, 0.9), (-0.8, 0.4))
TALL = ((-0.8, 0.6), (-1.3, 1.1), (-0.7, 1.3), (-0.4, 0.5))
HOLES = (
    ((1, 0.28, 0.35, WIDE), (1, 0.76, 0.8, SMALL), (-1, 0.6, 0.3, TALL)),
    ((1, 0.34, 0.55, WIDE), (1, 0.8, 0.3, SMALL), (-1, 0.3, 0.4, TALL)),
    ((1, 0.7, 0.4, WIDE), (1, 0.24, 0.75, SMALL), (-1, 0.36, 0.5, TALL)),
    ((1, 0.62, 0.6, WIDE), (1, 0.2, 0.3, TALL), (-1, 0.72, 0.4, SMALL)),
)
SHIFTS = (0.0, *(sign * at / 2 for at in range(1, 13) for sign in (1, -1)))
TORN = ((1.3, 0.9, 1.6, 0.6, 0.2, 0.9, -0.3, -0.9, -0.2, -1.0, -1.7, -1.1, -1.9, -2.3, -1.6, -2.4),
        (1.1, 1.5, 0.7, 1.2, 1.9, 1.1, 0.4, 0.8, -0.1, 0.5, -0.5, -0.9, -0.3, -1.1, -0.6, -1.4))
TORN_LENGTH = 16.0


class Band(NamedTuple):
    near: float
    far: float
    left: tuple[float, float]
    right: tuple[float, float]


class Gap(NamedTuple):
    side: int
    bands: tuple[Band, ...]

    @property
    def outline(self) -> list[tuple[float, float]]:
        left = [(band.left[0], band.near) for band in self.bands] + [(self.bands[-1].left[1], self.bands[-1].far)]
        right = [(band.right[0], band.near) for band in self.bands] + [(self.bands[-1].right[1], self.bands[-1].far)]
        return left + right[::-1]

    @property
    def corners(self) -> list[tuple[float, float]]:
        return [at for b in self.bands for at in ((b.left[0], b.near), (b.right[0], b.near), (b.left[1], b.far), (b.right[1], b.far))]


def straw(shape: list[tuple[float, float]]) -> list[tuple[tuple[float, float], tuple[float, float]]]:
    lines = [tuple(0.5 * v for v in shape[0])]
    lines += [tuple(1.3 * (a + b) / 2 for a, b in zip(over, under, strict=True)) for over, under in zip(shape, shape[1:], strict=False)]
    lines.append(tuple(0.5 * v for v in shape[-1]))
    return [((over[0], under[0]), (over[1], under[1])) for over, under in zip(lines, lines[1:], strict=False)]


def shingled(shape: list[tuple[float, float]]) -> list[tuple[tuple[float, float], tuple[float, float]]]:
    return [((left, left), (right, right)) for left, right in shape]


class BrokenRoof:
    """Cuts the holes, or the half that is gone, out of the planes of one range and lays the bare timber under them."""

    def __init__(self, roof, mark: str):
        self.roof, (self.state, self.layout) = roof, plots.read_roof(mark)
        self.straw = roof.cover.key == "thatch"
        self.gaps: list[Gap] = []
        self.torn_end = -1
        ranges = [r for r in roof.ranges if r.kind == "gable"]
        self.range = max(ranges, key=lambda r: r.u1 - r.u0, default=None)
        if self.range is None:
            return
        r = self.range
        self.vr, self.hr, self.tan = roof.slopes[r.key]
        self.lean = math.sqrt(1 + self.tan ** 2)
        self.half = float(r.v1 - r.v0) / 2
        self.lo, self.hi = roof.extent(r)
        self.chimney = roof.frame.uv(*(float(v) for v in roof.chimney)) if roof.chimney is not None else None
        if self.state == HOLED:
            self.hole_it()
        elif self.state == HALF:
            self.tear_it()

    @property
    def stays_whole(self) -> bool:
        return not self.gaps

    def v(self, side: int, down: float) -> float:
        return self.vr + side * down

    def slope(self, side: int, lift: float = 0.0) -> tuple[float, float, float]:
        return self.roof.plane(self.hr + side * self.vr * self.tan + lift, 0.0, -side * self.tan)

    def hole_it(self) -> None:
        for side, share, drop, shape in HOLES[self.layout]:
            found = self.hole(side, share, drop, shape)
            self.gaps += [found] if found else []

    def hole(self, side: int, share: float, drop: float, shape: tuple) -> Gap | None:
        step, free = BAND / self.lean, self.half - 2 * CLEAR
        rows = list(shape[:max(0, int(free / step + 1e-9))])
        if len(rows) < 2:
            return None
        near = CLEAR + drop * (free - len(rows) * step)
        edges = straw(rows) if self.straw else shingled(rows)
        middle = float(self.range.u0) + share * float(self.range.u1 - self.range.u0)
        for shift in SHIFTS:
            at = middle + shift
            gap = Gap(side, tuple(Band(near + i * step, near + (i + 1) * step, tuple(at + v for v in left), tuple(at + v for v in right)) for i, (left, right) in enumerate(edges)))
            if self.fits(gap):
                return gap
        return None

    def fits(self, gap: Gap) -> bool:
        points = [(u, self.v(gap.side, down)) for u, down in gap.corners]
        us, vs = [p[0] for p in points], [p[1] for p in points]
        if self.meets(us, vs) or any(other.side == gap.side and min(u for u, _ in other.corners) - CLEAR < max(us) and max(u for u, _ in other.corners) + CLEAR > min(us) for other in self.gaps):
            return False
        plan = [self.roof.frame.xz(*p) for p in points]
        for higher in self.roof.fixture.higher:
            if min(x for x, _ in plan) < higher.east + CLEAR and max(x for x, _ in plan) > higher.west - CLEAR and min(z for _, z in plan) < higher.south + CLEAR and max(z for _, z in plan) > higher.north - CLEAR:
                return False
        return any(source["edge"] == "eave" and well_inside(poly, plan) for _key, poly, _plane, _storey, source in self.roof.plates
                   if source["range"] == self.range.key and source.get("side") == gap.side)

    def meets(self, us: list[float], vs: list[float]) -> bool:
        if self.chimney is None:
            return False
        reach = CHIMNEY_HALF + FROM_CHIMNEY
        (u, v) = self.chimney
        return min(us) < u + reach and max(us) > u - reach and min(vs) < v + reach and max(vs) > v - reach

    def tear_it(self) -> None:
        for end in ((1, 0) if self.layout % 2 == 0 else (0, 1)):
            r = self.range
            if r.ends[end] not in ("free", "lower") or self.roof.flush("u", end, r.u1 if end else r.u0):
                continue
            gaps = self.tear(end, 1 if end else -1)
            if gaps:
                self.gaps, self.torn_end = gaps, end
                return

    def tear(self, end: int, out: int) -> list[Gap]:
        r, reach = self.range, self.half + max(self.roof.eaves(self.range).values())
        count = math.ceil(reach * self.lean / BAND)
        middle, scale = float(r.u0 + r.u1) / 2, min(1.0, float(r.u1 - r.u0) / TORN_LENGTH)
        shapes = TORN if self.layout < 2 else TORN[::-1]
        lines = {side: [middle + out * scale * shape[int(i * len(shape) / count)] for i in range(count)] for side, shape in zip((1, -1), shapes, strict=True)}
        if self.chimney is not None:
            u, v = self.chimney
            wanted = CHIMNEY_HALF + FROM_CHIMNEY
            beside = [out * (at - u) for side, line in lines.items() for i, at in enumerate(line)
                      if abs(self.v(side, reach * (i + 0.5) / count) - v) < wanted + reach / count]
            shift = max(0.0, wanted - min(beside, default=wanted))
            lines = {side: [at + out * shift for at in line] for side, line in lines.items()}
        last = float(r.u1 if end else r.u0)
        if max(out * (at - last) for line in lines.values() for at in line) > -FROM_END:
            return []
        gone = self.hi + 1.0 if end else self.lo - 1.0
        ridge = sum(line[0] for line in lines.values()) / 2
        gaps = []
        for side, line in lines.items():
            joints = [ridge, *((a + b) / 2 for a, b in zip(line, line[1:], strict=False)), line[-1]]
            edges = list(zip(joints, joints[1:], strict=False)) if self.straw else [(at, at) for at in line]
            bands = [Band(reach * i / count, reach * (i + 1) / count, *((edge, (gone, gone)) if end else ((gone, gone), edge))) for i, edge in enumerate(edges)]
            gaps.append(Gap(side, tuple(bands)))
        return gaps

    def torn(self, r, end: int) -> bool:
        return r is self.range and end == self.torn_end

    def edge_of(self, band: Band) -> tuple[float, float]:
        return band.left if self.torn_end else band.right

    def kept(self, r, side: int, low: float, high: float) -> tuple[float, float]:
        """The stretch of the ridge (side 0) or of an eave that the torn end leaves standing."""
        if r is not self.range or self.torn_end < 0:
            return low, high
        ends = [self.edge_of(gap.bands[0])[0] for gap in self.gaps] if side == 0 else [self.edge_of(gap.bands[-1])[1] for gap in self.gaps if gap.side == side]
        return (low, min(high, *ends)) if self.torn_end else (max(low, *ends), high)

    def cut(self, key: str, poly: list) -> list[list]:
        if self.range is None or key != self.range.key:
            return [poly]
        parts = [[self.roof.frame.uv(x, z) for x, z in poly]]
        for gap in self.gaps:
            parts = [left for part in parts for left in self.outside(part, gap)]
        return [[self.roof.frame.xz(u, v) for u, v in part] for part in parts]

    def slab(self, part: list, side: int, near: float | None, far: float | None) -> list:
        if near is not None:
            part = H.clip(part, 0.0, -side, side * self.vr + near)
        return H.clip(part, 0.0, side, -side * self.vr - far) if far is not None and len(part) > 2 else part

    def beside(self, part: list, side: int, band: Band, edge: tuple[float, float], hand: int) -> list:
        lean = side * (edge[1] - edge[0]) / (band.far - band.near)
        return H.clip(part, hand, -hand * lean, -hand * (edge[0] - lean * self.v(side, band.near))) if len(part) > 2 else []

    def outside(self, part: list, gap: Gap) -> list[list]:
        rows = [(band, self.slab(part, gap.side, band.near, band.far)) for band in gap.bands]
        if not any(solid(self.beside(self.beside(row, gap.side, band, band.left, -1), gap.side, band, band.right, 1)) for band, row in rows):
            return [part]
        out = [self.slab(part, gap.side, None, gap.bands[0].near), self.slab(part, gap.side, gap.bands[-1].far, None)]
        for band, row in rows:
            out += [self.beside(row, gap.side, band, band.left, 1), self.beside(row, gap.side, band, band.right, -1)]
        return [piece for piece in out if solid(piece)]

    def lay(self) -> None:
        if self.stays_whole:
            return
        for at, gap in enumerate(self.gaps):
            if self.torn_end < 0:
                self.lay_hole(at, gap)
            else:
                self.lay_torn(at, gap)
            if self.straw:
                self.lay_lip(at, gap)
        if self.torn_end >= 0:
            self.lay_beam()
        self.lay_board()

    def add(self, name: str, part: str, rule: str, hull: tuple, layer_role: str = "cutaway", material: str | None = None) -> None:
        self.roof.b.add_hull(f"roof/{self.range.key}/{name}", part, layer_role, "roof", {"rule": rule, "range": self.range.key}, hull,
                             storey=self.range.height - 1, group="lid", material=material)

    def strip(self, name: str, part: str, rule: str, side: int, us: tuple[float, float], downs: tuple[float, float], low: float, high: float) -> None:
        poly = self.roof.poly(*us, *sorted(self.v(side, down) for down in downs))
        self.add(name, part, rule, H.column(poly, self.slope(side, low), [self.slope(side, high)]))

    def rafter(self, name: str, side: int, u: float, near: float, far: float) -> None:
        self.strip(name, "bare_rafter", "rafters run on under a broken roof", side, (u - RAFTER / 2, u + RAFTER / 2), (near, far), -SINK - RAFTER_DEEP * self.lean, -SINK)

    def batten(self, name: str, side: int, low: float, high: float, down: float) -> None:
        self.strip(name, "bare_batten", "battens broken off at the edge", side, (low, high), (down - BATTEN / 2, down + BATTEN / 2), -SINK - 0.015, SINK * 2)

    def lay_hole(self, at: int, gap: Gap) -> None:
        name = f"hole-{at}"
        first = float(self.range.u0) + RAFTER_EACH / 2
        for i in range(int(float(self.range.u1 - self.range.u0) / RAFTER_EACH)):
            u = first + i * RAFTER_EACH
            open_rows = [b for b in gap.bands if min(b.left) - RAFTER / 2 < u < max(b.right) + RAFTER / 2]
            if open_rows:
                self.rafter(f"{name}/rafter-{i}", gap.side, u, max(0.2, open_rows[0].near - SEAT), min(self.half, open_rows[-1].far + SEAT))
        if self.straw:
            return
        for i, (over, under) in enumerate(zip(gap.bands, gap.bands[1:], strict=False)):
            low, high = min(over.left[1], under.left[0]), max(over.right[1], under.right[0])
            if i % 3 == 1:
                self.batten(f"{name}/batten-{i}", gap.side, low - SEAT, high + SEAT, under.near)
                continue
            self.batten(f"{name}/batten-{i}-l", gap.side, low - SEAT, low + STUB, under.near)
            self.batten(f"{name}/batten-{i}-r", gap.side, high - STUB, high + SEAT, under.near)

    def bare(self) -> list[float]:
        out = 1 if self.torn_end else -1
        ends = [out * self.edge_of(band)[0] for gap in self.gaps for band in gap.bands]
        last = min(max(ends) + BARE_REACH, out * float(self.range.u1 if self.torn_end else self.range.u0) - 0.6)
        first = min(ends) + RAFTER
        return [out * (first + i * RAFTER_EACH) for i in range(int((last - first) / RAFTER_EACH) + 1)]

    def lay_torn(self, at: int, gap: Gap) -> None:
        out = 1 if self.torn_end else -1
        foot = gap.bands[-1].far - 0.15
        bare = self.bare()
        for i, u in enumerate(bare):
            open_rows = [b for b in gap.bands if out * u > min(out * v for v in self.edge_of(b)) - RAFTER / 2]
            if not open_rows:
                continue
            snapped = i == len(bare) - 1 and at == self.layout % 2
            self.rafter(f"torn-{at}/rafter-{i}", gap.side, u, max(0.0, open_rows[0].near - SEAT), self.half * 0.45 if snapped else foot)
        if self.straw:
            return
        for i, (over, under) in enumerate(zip(gap.bands, gap.bands[1:], strict=False)):
            if i % 2:
                edge = min(out * self.edge_of(over)[1], out * self.edge_of(under)[0])
                self.batten(f"torn-{at}/batten-{i}", gap.side, *sorted((out * (edge - SEAT), out * (edge + STUB * (1 + i % 3)))), under.near)

    def lay_beam(self) -> None:
        out = 1 if self.torn_end else -1
        start = min(out * self.edge_of(gap.bands[0])[0] for gap in self.gaps) - BEAM_BACK
        stop = max(out * u for u in self.bare()) + 0.5
        top = self.hr - RAFTER_DEEP * self.lean
        self.add("bare-ridge", "bare_ridge", "the ridge beam sticks out of a torn roof",
                 H.column(self.roof.poly(*sorted((out * start, out * stop)), self.vr - BEAM / 2, self.vr + BEAM / 2), (top - BEAM_DEEP, 0.0, 0.0), [(top, 0.0, 0.0)]))

    def lay_lip(self, at: int, gap: Gap) -> None:
        up = self.roof.thick * self.lean
        if self.torn_end < 0:
            line, closed = gap.outline, True
            middle = tuple(sum(p[i] for p in line) / len(line) for i in (0, 1))
            inner = [toward(p, middle) for p in line]
        else:
            out = 1 if self.torn_end else -1
            line, closed = [(self.edge_of(b)[0], b.near) for b in gap.bands] + [(self.edge_of(gap.bands[-1])[1], gap.bands[-1].far)], False
            inner = [(u + out * LIP * (1.0 if i % 2 else 0.7), down) for i, (u, down) in enumerate(line)]

        def section(i: int) -> list[tuple[float, float, float]]:
            (u, down), (tip, tip_down) = line[i], inner[i]
            y = self.hr - down * self.tan
            return [self.roof.point(u, self.v(gap.side, down), y + up), self.roof.point(u, self.v(gap.side, down), y),
                    self.roof.point(tip, self.v(gap.side, tip_down), self.hr - tip_down * self.tan + LIP_LOW * up)]

        for i in range(len(line) if closed else len(line) - 1):
            self.add(f"{'hole' if closed else 'torn'}-{at}/lip-{i}", "thatch_eave", "torn thatch thins out to a ragged lip",
                     H.bridge(section(i), section((i + 1) % len(line)), open_sides=(0,), lid=False, base=not closed and i == len(line) - 2),
                     material=self.roof.cover.material)

    def lay_board(self) -> None:
        r, b = self.range, self.roof.b
        inset = float(P.WALL_DEPTH) / 2
        poly = self.roof.poly(float(r.u0) + inset, float(r.u1) - inset, float(r.v0) + inset, float(r.v1) - inset)
        top = r.top - BOARD_DOWN
        self.add("dark-board", "dark_board", "a dark board shuts a broken roof until its room is known", H.column(poly, (top - BOARD_THICK, 0.0, 0.0), [(top, 0.0, 0.0)]))
        b.placements[-1]["colour"] = BOARD_COLOUR


def toward(point: tuple[float, float], middle: tuple[float, float]) -> tuple[float, float]:
    away = math.dist(point, middle)
    share = min(LIP, 0.4 * away) / away
    return point[0] + share * (middle[0] - point[0]), point[1] + share * (middle[1] - point[1])


def solid(poly: list) -> bool:
    return len(poly) > 2 and abs(H.area(poly)) > 1e-4


def well_inside(poly: list, points: list) -> bool:
    poly = H.ccw(poly)
    for a, b in zip(poly, [*poly[1:], poly[0]], strict=True):
        ex, ez = b[0] - a[0], b[1] - a[1]
        long = math.hypot(ex, ez)
        if long > 1e-6 and any((ex * (z - a[1]) - ez * (x - a[0])) / long < CLEAR - 1e-6 for x, z in points):
            return False
    return True


def shut(crown: dict) -> dict:
    board = [row for row in crown["placements"] if row["part"] == "dark_board"]
    if board:
        crown["placements"] = [row for row in crown["placements"] if row["part"] != "dark_board"]
        crown["board"] = board
    return crown
