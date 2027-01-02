from __future__ import annotations

import math
from dataclasses import dataclass, field
from fractions import Fraction

from tools.house_lab import broken_roof, mended_roof, past_walls
from tools.house_lab import framing as F
from tools.house_lab import hull as H
from tools.house_lab import parts as P
from tools.house_lab.footprint import EPS, Room
from tools.house_lab.wall_fit import Diagnostic

SIDE_NAMES = ("north", "south", "east", "west")
CHIMNEY_CAP = 1.5


@dataclass
class Range:
    key: str
    u0: Fraction
    u1: Fraction
    v0: Fraction
    v1: Fraction
    height: int
    kind: str = "gable"
    high: int = 0
    free: bool = False
    ends: list = field(default_factory=lambda: ["free", "free"])
    tall: Fraction = P.STOREY

    @property
    def top(self) -> float:
        return (self.height - 1) * float(P.LEVEL) + float(self.tall)

    def holds(self, u: Fraction, v: Fraction, closed: bool = False) -> bool:
        if closed:
            return self.u0 <= u <= self.u1 and self.v0 <= v <= self.v1
        return self.u0 < u < self.u1 and self.v0 < v < self.v1


class Frame:
    def __init__(self, axis: str):
        self.axis = axis

    def uv(self, x, z):
        return (x, z) if self.axis == "x" else (-z, x)

    def xz(self, u, v):
        return (u, v) if self.axis == "x" else (v, -u)

    def rect(self, r: Room):
        if self.axis == "x":
            return r.x0, r.x1, r.z0, r.z1
        return -r.z1, -r.z0, r.x0, r.x1

    @property
    def turn(self) -> float:
        return 0.0 if self.axis == "x" else 90.0

    def side(self, name: str) -> tuple[str, int]:
        if self.axis == "x":
            return {"west": ("u", 0), "east": ("u", 1), "north": ("v", -1), "south": ("v", 1)}[name]
        return {"south": ("u", 0), "north": ("u", 1), "west": ("v", -1), "east": ("v", 1)}[name]

    def name(self, side: tuple[str, int]) -> str:
        return next(n for n in SIDE_NAMES if self.side(n) == side)


def _height_at(rooms: list[Room], frame: Frame, u: Fraction, v: Fraction) -> int:
    best = 0
    for r in rooms:
        u0, u1, v0, v1 = frame.rect(r)
        if u0 < u < u1 and v0 < v < v1:
            best = max(best, r.storey + 1)
    return best


def derive_ranges(rooms: list[Room], axis: str, span: Fraction | None, plot: list[Room],
                  bands: tuple[Fraction, ...] = ()) -> tuple[Frame, list[Range]]:
    frame = Frame(axis)
    us, vs = set(), set()
    for r in rooms:
        u0, u1, v0, v1 = frame.rect(r)
        us |= {u0, u1}
        vs |= {v0, v1}
    lo, hi = min(frame.rect(r)[2] for r in plot), max(frame.rect(r)[3] for r in plot)
    lines = set(bands) if span else set()
    t = lo + span if span and not bands else hi
    while t < hi:
        lines.add(t)
        t += span
    vs |= lines
    us, vs = sorted(us), sorted(vs)
    strips: list[list] = []
    for v0, v1 in zip(vs, vs[1:]):
        vm = (v0 + v1) / 2
        profile = tuple(_height_at(rooms, frame, (u0 + u1) / 2, vm) for u0, u1 in zip(us, us[1:]))
        if strips and strips[-1][2] == profile and v0 not in lines:
            strips[-1][1] = v1
        else:
            strips.append([v0, v1, profile])
    out: list[Range] = []
    for v0, v1, profile in strips:
        cur: Range | None = None
        for (u0, u1), h in zip(zip(us, us[1:]), profile):
            if cur is not None and h == cur.height and cur.u1 == u0:
                cur.u1 = u1
                continue
            if h > 0:
                cur = Range("", u0, u1, v0, v1, h)
                out.append(cur)
            else:
                cur = None
    out.sort(key=lambda r: (r.v0, r.u0))
    for i, r in enumerate(out):
        r.key = f"r{i}"
    for r in out:
        vm = (r.v0 + r.v1) / 2
        for idx, u in ((0, r.u0 - EPS), (1, r.u1 + EPS)):
            h = _height_at(rooms, frame, u, vm)
            r.ends[idx] = "free" if h == 0 else ("lower" if h < r.height else ("taller" if h > r.height else "same"))
        sides = []
        for v in (r.v0 - EPS, r.v1 + EPS):
            hs = [_height_at(rooms, frame, (r.u0 + r.u1) / 2 + (r.u1 - r.u0) * k / 8, v) for k in range(-3, 4)]
            sides.append(min(hs) > r.height)
        if sides[0] != sides[1]:
            r.kind = "lean"
            r.high = -1 if sides[0] else 1
    return frame, out


def high_apex(r: Range) -> float:
    if r.kind == "gable":
        return 0.5
    return 1.0 if r.high < 0 else 0.0


class RoofBuilder:
    def __init__(self, fixture, m: P.Measures, rooms: list[Room], axis: str, span: Fraction, chimney, form: str, high: int,
                 pitch: float, eave: Fraction, covering: P.Covering, verge: Fraction):
        self.b = None
        self.fixture = fixture
        self.m = m
        self.rooms = rooms
        self.form = form
        self.frame, self.ranges = derive_ranges(rooms, axis, span if form in ("gable", "low") else None, list(fixture.rooms), fixture.roof_bands)
        self.chimney = chimney
        self.fields: list[dict] = []
        self.valleys: list[dict] = []
        self.gables: list[dict] = []
        self.parapets: list[dict] = []
        self.walls: list[dict] = []
        self.dormers: list[dict] = []
        self.wrong: list[Diagnostic] = []
        self.cover = covering
        self.eave, self.thick = float(eave), float(covering.thick)
        self.verge = 0.0 if form == "flat" else float(verge)
        boxes = [self.frame.rect(r) for r in rooms]
        self.plot = {("u", 0): min(b[0] for b in boxes), ("u", 1): max(b[1] for b in boxes),
                     ("v", -1): min(b[2] for b in boxes), ("v", 1): max(b[3] for b in boxes)}
        self.abut = {self.frame.side(name) for name in fixture.abut}
        word = fixture.gable_jetty
        self.step = float(P.jetty_size(m, word)) if word in P.JETTY_WORDS[1:] and m.jetty is not None else 0.0
        self.reach = {self.frame.side(name) for name, _ in fixture.reach if name in SIDE_NAMES}
        self.steps: list[dict] = []
        self.nominal = math.tan(math.radians(pitch))
        for r in self.ranges:
            r.tall = fixture.tall
            if form == "flat" or (form == "mono" and r.kind == "gable"):
                r.kind, r.high, r.free = "lean", r.high if r.kind == "lean" else high, True
        self.ends: dict[tuple[str, int], str] = {}
        self.choose_ends(fixture.roof_ends)
        self.slopes = {r.key: self.slope(r) for r in self.ranges}
        self.plates: list[tuple] = []
        for r in self.ranges:
            self.lay_fields(r)
        self.find_valleys()
        self.broken = broken_roof.BrokenRoof(self, fixture.broken) if fixture.broken else None
        self.mended = mended_roof.MendedRoof(self, fixture.mended, fixture.mended_on) if fixture.mended else None
        if self.step and not any(self.gable_step(r, idx) for r in self.ranges for idx in (0, 1)):
            self.wrong.append(Diagnostic("gable_jetty_no_end", fixture.key, P.q(0), P.q(0), "jetty",
                                         "no gable ends on a side the house may step out on"))
        if chimney is not None and self.covering(*(float(v) for v in chimney)) is None:
            self.wrong.append(Diagnostic("chimney_off_roof", "chimney", P.q(0), P.q(0), "chimney",
                                         "the chimney socket lies on no roof field"))

    def place(self, key, part, shape, source, u, y, v, size, yaw=0.0, pitch=0.0, storey=0, parent="", apex=None,
              material=None):
        x, z = self.frame.xz(u, v)
        self.b.add(key, part, shape, "cutaway", "roof", source, (x, y, z), size, yaw + self.frame.turn, pitch,
                   storey=storey, group="lid", parent=parent, apex=apex,
                   material=self.cover.material if part == "roof_plane" else material)

    def flush(self, axis: str, end: int, at) -> bool:
        return (axis, end) in self.abut and at == self.plot[(axis, end)]

    def stepped(self, r: Range, idx: int) -> float:
        at = r.u0 if idx == 0 else r.u1
        if r.kind != "gable" or r.ends[idx] != "free" or ("u", idx) not in self.reach or at != self.plot[("u", idx)]:
            return 0.0
        return self.step

    def gable_step(self, r: Range, idx: int) -> float:
        if self.form == "flat" or self.end(r, idx) == "hip" or r.ends[idx] not in ("free", "lower"):
            return 0.0
        return self.stepped(r, idx)

    def end(self, r: Range, idx: int) -> str:
        return self.ends.get((r.key, idx), "gable")

    def outreach(self, r: Range, idx: int) -> float:
        at = r.u0 if idx == 0 else r.u1
        if r.ends[idx] not in ("free", "lower") or self.flush("u", idx, at):
            return 0.0
        return self.eave if self.end(r, idx) == "hip" else self.verge + self.stepped(r, idx)

    def extent(self, r: Range) -> tuple[float, float]:
        return float(r.u0) - self.outreach(r, 0), float(r.u1) + self.outreach(r, 1)

    def hip_fits(self, r: Range, idx: int, twins_too: bool = False) -> bool:
        at = r.u0 if idx == 0 else r.u1
        if (r.kind != "gable" or self.form not in ("gable", "low") or r.ends[idx] != "free" or self.flush("u", idx, at)
                or self.stepped(r, idx)):
            return False
        half, length = float(r.v1 - r.v0) / 2, float(r.u1 - r.u0)
        if length < half or ((r.key, 1 - idx) in self.ends and length < 2 * half):
            return False
        zone = sorted((float(at), float(at) + (1 if idx == 0 else -1) * half))
        return not any(kind != "eave" and not ((twin := self.twin(r, side)) and (twins_too or (twin.key, idx) in self.ends)) and a < zone[1] - 1e-9 and c > zone[0] + 1e-9
                       for side in (-1, 1) for a, c, kind in self.pieces(r, side))

    def twin(self, r: Range, side: int) -> Range | None:
        edge = r.v1 if side > 0 else r.v0
        return next((n for n in self.ranges if n is not r and n.height == r.height and n.kind == "gable" and (n.u0, n.u1) == (r.u0, r.u1)
                     and n.v1 - n.v0 == r.v1 - r.v0 and (n.v0 if side > 0 else n.v1) == edge), None)

    def choose_ends(self, word: str) -> None:
        if word not in P.ROOF_ENDS[1:]:
            return
        for r in self.ranges:
            for idx in (0, 1):
                if self.hip_fits(r, idx, True):
                    self.ends[(r.key, idx)] = word
        changed = True
        while changed:
            changed = False
            for key in list(self.ends):
                r = next(x for x in self.ranges if x.key == key[0])
                del self.ends[key]
                if self.hip_fits(r, key[1]):
                    self.ends[key] = word
                else:
                    changed = True
        if not self.ends:
            self.wrong.append(Diagnostic("roof_ends_no_end", "roof", P.q(0), P.q(0), "roof",
                                         f"no roof end can be {word}: each end is flush, stepped, joined or too short"))

    def slope(self, r: Range) -> tuple[float, float, float]:
        span = float(r.v1 - r.v0)
        if r.kind == "lean" and r.free:
            edge = float(r.v0) if r.high < 0 else float(r.v1)
            return edge, r.top + self.nominal * span, self.nominal
        if r.kind == "lean":
            taller = r.top + float(P.LEVEL)
            high = min(r.top + self.nominal * span, taller - self.eave * self.nominal - 2 * self.thick)
            tan = (high - r.top) / span
            edge = float(r.v0) if r.high < 0 else float(r.v1)
            if math.degrees(math.atan(tan)) < P.LEAN_MIN_PITCH:
                self.wrong.append(Diagnostic("lean_to_too_flat", r.key, r.v0, r.v1, "roof",
                                             f"the lean-to pitch {math.degrees(math.atan(tan)):.1f} is under "
                                             f"{P.LEAN_MIN_PITCH:g} degrees below the taller wall"))
            return edge, high, tan
        half = span / 2
        return float(r.v0) + half, r.top + self.nominal * half, self.nominal

    def neighbours(self, r: Range, side: int) -> list[tuple[float, float, str]]:
        edge = r.v1 if side > 0 else r.v0
        lo, hi = self.extent(r)
        out = []
        for n in self.ranges:
            if n is r or (side > 0 and n.v0 != edge) or (side < 0 and n.v1 != edge):
                continue
            if n.height == r.height:
                a, c = self.extent(n)
                kind = "valley"
            elif n.height > r.height:
                a, c = float(n.u0), float(n.u1)
                kind = "wall"
            else:
                continue
            a, c = max(a, lo), min(c, hi)
            if c - a > 1e-9:
                out.append((a, c, kind))
        return sorted(out)

    def pieces(self, r: Range, side: int) -> list[tuple[float, float, str]]:
        lo, hi = self.extent(r)
        out, t = [], lo
        for a, c, kind in self.neighbours(r, side):
            if a > t + 1e-9:
                out.append((t, a, "eave"))
            out.append((a, c, kind))
            t = c
        if hi > t + 1e-9:
            out.append((t, hi, "eave"))
        return out

    def build(self, b) -> None:
        self.b = b
        for key, poly, plane, storey, source in self.plates:
            self.plate(key, poly, plane, storey, source)
        for r in self.ranges:
            self.range_roof(r)
        if self.fixture.dormers > 0 and self.form == "gable" and (self.broken is None or self.broken.stays_whole):
            self.place_dormers()
        if self.chimney is not None:
            self.place_chimney()
        if self.broken is not None:
            self.broken.lay()

    def plane(self, k: float, gu: float, gv: float) -> tuple[float, float, float]:
        return (k, gu, gv) if self.frame.axis == "x" else (k, gv, -gu)

    def knee(self, r: Range, idx: int, hr: float) -> float:
        return P.HALF_HIP_KNEE * (hr - r.top) if self.end(r, idx) == "half" else 0.0

    def planes(self, r: Range, sides: tuple, vr: float, hr: float, tan: float) -> dict:
        out = {("side", s): self.plane(hr + s * vr * tan, 0.0, -s * tan) for s in sides}
        for idx in (0, 1):
            if self.end(r, idx) != "gable":
                inward, at = (1 if idx == 0 else -1), float(r.u0 if idx == 0 else r.u1)
                out[("end", idx)] = self.plane(r.top + self.knee(r, idx, hr) - inward * at * tan, inward * tan, 0.0)
        return out

    def poly(self, u0: float, u1: float, v0: float, v1: float) -> list:
        return [self.frame.xz(u, v) for u, v in ((u0, v0), (u1, v0), (u1, v1), (u0, v1))]

    def plate(self, key: str, poly: list, plane: tuple, storey: int, source: dict) -> None:
        up = self.thick * math.sqrt(1 + plane[1] ** 2 + plane[2] ** 2)

        def heights(x: float, z: float) -> tuple[float, float]:
            low = plane[0] + plane[1] * x + plane[2] * z
            return low, low + up

        parts = past_walls.kept_parts(poly, self.fixture.higher, heights, float(P.STOREY))
        if self.broken is not None:
            parts = [left for part in parts for left in self.broken.cut(source["range"], part)]
        laid = [mended_roof.Piece(part) for part in parts] if self.mended is None else [piece for part in parts for piece in self.mended.cut(source, part)]
        for i, (part, mend, sunk) in enumerate(laid):
            self.b.add_hull(f"{key}/{i}" if i else key, "roof_plane", "cutaway", "roof", source,
                            H.column(part, plane, [(plane[0] + up - sunk, plane[1], plane[2])]), storey=storey, group="lid",
                            material=mend or self.cover.material)

    def within_parapet(self, r: Range, poly: list) -> list:
        if self.form != "flat":
            return poly
        (u0, u1), back = self.extent(r), float(P.PARAPET_BACK)
        inside = [self.frame.uv(x, z) for x, z in poly]
        return [self.frame.xz(min(max(u, u0 + back), u1 - back), min(max(v, float(r.v0) + back), float(r.v1) - back)) for u, v in inside]

    def field_row(self, key: str, r: Range, poly: list, frame: Frame, plane: tuple, ridge: float, ridge_y: float,
                  tan: float, kind: str, edge_at: float, seat: float) -> dict:
        poly = [(round(x, 6), round(z, 6)) for x, z in poly]
        us = [frame.uv(x, z)[0] for x, z in poly]
        return {"key": key, "range": r.key, "height": r.height, "top": r.top, "seat": seat, "axis": frame.axis,
                "plan": [min(p[0] for p in poly), max(p[0] for p in poly), min(p[1] for p in poly), max(p[1] for p in poly)],
                "poly": [list(p) for p in poly], "plane": list(plane), "ridge": ridge, "ridge_y": ridge_y, "tan": tan,
                "side": 1 if edge_at > ridge else -1, "edge": kind, "edge_at": edge_at, "u": [min(us), max(us)],
                "walkable": math.degrees(math.atan(tan)) <= P.WALK_PITCH + 1e-9}

    def eaves(self, r: Range) -> dict[int, float]:
        return {s: 0.0 if self.flush("v", s, r.v1 if s > 0 else r.v0) else self.eave for s in (-1, 1)}

    def lay_fields(self, r: Range) -> None:
        vr, hr, tan = self.slopes[r.key]
        storey = r.height - 1
        sides = (-1, 1) if r.kind == "gable" else (r.high * -1,)
        lo, hi = self.extent(r)
        planes = self.planes(r, sides, vr, hr, tan)
        eaves = self.eaves(r)
        source = {"rule": "roof field over the footprint", "range": r.key, "pitch_deg": round(math.degrees(math.atan(tan)), 4)}
        for side in sides:
            edge = float(r.v1 if side > 0 else r.v0)
            plane = planes[("side", side)]
            others = [p for k, p in planes.items() if k != ("side", side)]
            for a, c, kind in ([(lo, hi, "eave")] if self.form == "flat" else self.pieces(r, side)):
                reach = edge + side * eaves[side] if kind == "eave" else edge
                poly = H.lowest(self.poly(a, c, min(vr, reach), max(vr, reach)), plane, others)
                if not poly:
                    continue
                key = f"roof/{r.key}/{'s' if side > 0 else 'n'}-{a:g}-{c:g}"
                self.plates.append((key, self.within_parapet(r, poly), plane, storey, dict(source, side=side, edge=kind)))
                self.fields.append(self.field_row(key, r, poly, self.frame, plane, vr, hr, tan, kind, edge, r.top))
        cross = Frame("z" if self.frame.axis == "x" else "x")
        for idx in (0, 1):
            if ("end", idx) not in planes:
                continue
            inward, at = (1 if idx == 0 else -1), float(r.u0 if idx == 0 else r.u1)
            plane = planes[("end", idx)]
            knee = self.knee(r, idx, hr)
            wide = [0.0 if self.twin(r, side) else eaves[side] for side in (-1, 1)]
            poly = H.lowest(self.poly(lo, hi, float(r.v0) - wide[0], float(r.v1) + wide[1]), plane,
                            [p for k, p in planes.items() if k != ("end", idx)])
            if not poly:
                continue
            key = f"roof/{r.key}/{self.end(r, idx)}-{'lo' if idx == 0 else 'hi'}"
            ridge = cross.uv(*self.frame.xz(at + inward * (hr - r.top - knee) / tan, vr))[1]
            edge_at = cross.uv(*self.frame.xz(at, vr))[1]
            self.plates.append((key, poly, plane, storey, dict(source, end=self.end(r, idx))))
            self.fields.append(self.field_row(key, r, poly, cross, plane, ridge, hr, tan, "eave", edge_at, r.top + knee))

    def range_roof(self, r: Range) -> None:
        vr, hr, tan = self.slopes[r.key]
        theta = math.atan(tan)
        storey = r.height - 1
        sides = (-1, 1) if r.kind == "gable" else (r.high * -1,)
        lo, hi = self.extent(r)
        planes = self.planes(r, sides, vr, hr, tan)
        if r.kind == "gable":
            ua = float(r.u0) + (hr - r.top - self.knee(r, 0, hr)) / tan if ("end", 0) in planes else lo
            ub = float(r.u1) - (hr - r.top - self.knee(r, 1, hr)) / tan if ("end", 1) in planes else hi
            if self.broken is not None:
                ua, ub = self.broken.kept(r, 0, ua, ub)
            if ub - ua > 1e-6:
                if self.cover.key == "thatch":
                    self.straw_ridge(r, ua, ub, vr, hr, tan, storey)
                elif self.fixture.old and ub - ua >= 6.0:
                    mid = (ua + ub) / 2
                    sag = 0.15
                    half = (ub - ua) / 2 - 0.05
                    tilt = math.degrees(math.atan2(sag, half))
                    seg = math.hypot(half, sag)
                    ry = hr + float(P.RIDGE_SIZE) / 2 - sag / 2
                    self.b.add(f"roof/{r.key}/ridge-lo", "ridge", "box", "cutaway", "roof",
                               {"rule": "old ridge sags at mid-span", "range": r.key},
                               (self.frame.xz(mid - half / 2, vr)[0], ry, self.frame.xz(mid - half / 2, vr)[1]),
                               (seg, float(P.RIDGE_SIZE), float(P.RIDGE_SIZE)),
                               yaw=self.frame.turn, roll=-tilt, storey=storey, group="lid")
                    self.b.add(f"roof/{r.key}/ridge-hi", "ridge", "box", "cutaway", "roof",
                               {"rule": "old ridge sags at mid-span", "range": r.key},
                               (self.frame.xz(mid + half / 2, vr)[0], ry, self.frame.xz(mid + half / 2, vr)[1]),
                               (seg, float(P.RIDGE_SIZE), float(P.RIDGE_SIZE)),
                               yaw=self.frame.turn, roll=tilt, storey=storey, group="lid")
                else:
                    wide, lift = (float(v) for v in P.RIDGE_CAP)
                    crest = hr + self.thick * math.sqrt(1 + tan * tan)
                    caps = [self.plane(crest + lift + s * vr * tan, 0.0, -s * tan) for s in (-1, 1)]
                    self.b.add_hull(f"roof/{r.key}/ridge", "ridge", "cutaway", "roof",
                                    {"rule": "ridge caps the peak", "range": r.key},
                                    H.column(self.poly(ua + 0.04, ub - 0.04, vr - wide, vr + wide), (crest - wide * tan - 0.05, 0.0, 0.0), caps),
                                    storey=storey, group="lid")
        span = float(r.v1 - r.v0)
        rise = (hr - r.top)
        for idx, u in ((0, float(r.u0)), (1, float(r.u1))):
            if self.broken is not None and self.broken.torn(r, idx):
                continue
            if r.ends[idx] in ("free", "lower") and self.form != "flat" and self.end(r, idx) != "hip":
                inward = 1 if idx == 0 else -1
                key = f"roof/{r.key}/gable-{'lo' if idx == 0 else 'hi'}"
                step = self.gable_step(r, idx)
                outer = u - inward * step
                band = sorted((outer, outer + inward * float(self.m.wall_depth)))
                met = self.gable_meets_higher(r, outer, inward, hr)
                window = None if met else self.gable_window(r, idx, hr)
                v0, v1 = float(r.v0), float(r.v1)
                parts = [("", v0, v1, r.top, None)] if window is None else [
                    ("", v0, vr + window.start, r.top, None), ("/right", vr + window.end, v1, r.top, None),
                    ("/below", vr + window.start, vr + window.end, r.top, window.sill),
                    ("/above", vr + window.start, vr + window.end, window.head, None)]
                for tail, a, c, floor, lid in parts:
                    self.b.add_hull(key + tail, "gable", "cutaway", "roof", {"rule": "gable closes the end", "range": r.key},
                                    H.column(self.poly(band[0], band[1], a, c), (floor, 0.0, 0.0),
                                             [(lid, 0.0, 0.0)] if lid is not None else list(planes.values())), storey=storey, group="lid",
                                    material=self.wall_material(r))
                if F.framed(self.b) and r.kind == "gable" and self.end(r, idx) != "hip" and not self.flush("u", idx, u) and not met:
                    self.frame_gable(r, idx, outer, inward, vr, hr, window, storey)
                x, z = self.frame.xz(u, float(r.v0) + span / 2)
                self.gables.append({"key": key, "range": r.key, "line": "u", "at": u, "base": r.top,
                                    "rise": rise if self.end(r, idx) == "gable" else self.knee(r, idx, hr),
                                    "span": span, "xz": [x, z], "step": step, "end": self.end(r, idx),
                                    "outer": [list(self.frame.xz(outer, float(r.v0))), list(self.frame.xz(outer, float(r.v1)))]})
                if step:
                    board = float(P.SOFFIT_BOARD)
                    self.b.add_hull(f"roof/{r.key}/soffit-{'lo' if idx == 0 else 'hi'}", "soffit", "cutaway", "roof",
                                    {"rule": "a soffit closes the underside of the gable step", "range": r.key},
                                    H.column(self.poly(*sorted((outer, u)), float(r.v0), float(r.v1)),
                                             (r.top - board, 0.0, 0.0), [(r.top, 0.0, 0.0)]),
                                    storey=storey, group="lid")
                    self.steps.append({"key": key, "range": r.key, "side": self.frame.name(("u", idx)),
                                       "line": u if self.frame.axis == "x" else -u, "depth": step,
                                       "span": [float(r.v0), float(r.v1)], "top": r.top, "storey": storey})
            elif r.ends[idx] == "taller":
                u_in = u + (0.05 if idx == 0 else -0.05)
                self.place(f"roof/{r.key}/flashing-{'lo' if idx == 0 else 'hi'}", "flashing", "prism",
                           {"rule": "flashing against the taller wall", "range": r.key}, u_in, r.top + rise / 2,
                           float(r.v0) + span / 2, (span, rise + 0.2, 0.1), 90.0, storey=storey,
                           apex=high_apex(r))
        if self.cover.key == "thatch" and r.kind == "gable":
            eaves = self.eaves(r)
            top_y = r.top + self.thick * math.sqrt(1 + tan * tan)
            for side in (-1, 1):
                if eaves[side] <= 0.1:
                    continue
                v_wall = float(r.v1 if side > 0 else r.v0)
                edge = v_wall + side * eaves[side]
                low = hr - abs(edge - vr) * tan
                for a, c, kind in self.pieces(r, side):
                    if self.broken is not None:
                        a, c = self.broken.kept(r, side, a, c)
                    aa, cc = self.clear_lip(a + 0.02, c - 0.02, v_wall, edge, side, low, top_y)
                    if kind == "eave" and cc - aa > 0.6:
                        near, far = ([self.point(u, edge + side * out, low + up) for out, up in P.STRAW_LIP] for u in (aa, cc))
                        self.b.add_hull(f"roof/{r.key}/thatch-eave-{'s' if side > 0 else 'n'}-{aa:g}", "thatch_eave",
                                        "detail", "roof", {"rule": "the thatch ends in a thick cut lip", "range": r.key},
                                        H.bridge(near, far, open_sides=(3, 4)), storey=storey, group="lid")
        if r.free:
            self.high_wall(r, hr, tan, storey)
        if self.form == "flat":
            self.parapet_ring(r, hr, theta, storey)
        if r.kind == "lean" and not r.free:
            self.place(f"roof/{r.key}/flashing-high", "flashing", "box", {"rule": "flashing along the taller wall",
                       "range": r.key}, (lo + hi) / 2, hr + self.thick + 0.1, vr - r.high * 0.1, (hi - lo, 0.2, 0.2),
                       storey=storey)

    def gable_meets_higher(self, r: Range, outer: float, inward: int, hr: float) -> bool:
        if not self.fixture.higher:
            return False
        strip = self.poly(*sorted((outer, outer - inward * 0.2)), float(r.v0), float(r.v1))
        return not past_walls.kept_parts(strip, self.fixture.higher, lambda x, z: (r.top, hr), float(P.STOREY))

    def clear_lip(self, a: float, c: float, v_wall: float, edge: float, side: int, low: float, top_y: float) -> tuple[float, float]:
        if not self.fixture.higher or c <= a:
            return a, c
        outs, ups = zip(*P.STRAW_LIP, strict=True)
        strip = self.poly(a, c, *sorted((v_wall, edge + side * max(outs))))
        high = max(low + max(ups), top_y)
        parts = past_walls.kept_parts(strip, self.fixture.higher, lambda x, z: (low + min(ups), high), float(P.STOREY))
        longest = max(([self.frame.uv(x, z)[0] for x, z in part] for part in parts), key=lambda us: max(us) - min(us), default=[a, a])
        return min(longest), max(longest)

    def point(self, u: float, v: float, y: float) -> tuple[float, float, float]:
        x, z = self.frame.xz(u, v)
        return x, y, z

    def straw_ridge(self, r: Range, ua: float, ub: float, vr: float, hr: float, tan: float, storey: int) -> None:
        crest = hr + (self.thick + P.STRAW_LIFT) * math.sqrt(1 + tan * tan)
        lo, hi = ua + 0.04, ub - 0.04
        count = max(1, round((hi - lo) / P.STRAW_BLOCK))
        wide = (hi - lo) / count
        lean = math.sqrt(1 + tan * tan)
        sag = 0.24 if self.fixture.old and self.broken is not None and not self.broken.stays_whole and hi - lo >= 6.0 else 0.0

        def dip(u: float) -> float:
            return sag * math.sin(math.pi * (u - lo) / (hi - lo)) if sag else 0.0

        def at(side: int, u: float, down: float, out: float = 0.0) -> tuple[float, float, float]:
            return self.point(u, vr + side * (down + out * tan / lean), crest - dip(u) - down * tan + out / lean)

        def rod(key: str, side: int, a: tuple, c: tuple) -> None:
            long = math.hypot(c[0] - a[0], (c[1] - a[1]) * lean)
            du, dv = (c[1] - a[1]) * lean / long * P.SPAR / 2, (c[0] - a[0]) / long / lean * P.SPAR / 2
            ends = [[at(side, u - du, d + dv, -0.01), at(side, u, d, P.SPAR * 0.7), at(side, u + du, d - dv, -0.01)] for u, d in (a, c)]
            self.b.add_hull(key, "ridge_spar", "detail", "roof", {"rule": "hazel spars hold the ridge down", "range": r.key},
                            H.bridge(*ends, open_sides=(2,), lid=False, base=False), storey=storey, group="lid")

        for side in (-1, 1):
            name = f"roof/{r.key}/ridge-{'s' if side > 0 else 'n'}"
            for i in range(count):
                u = lo + i * wide
                edge = [(u, 0.0)] + [(u + share * wide, P.STRAW_REACH + drop) for share, drop in P.STRAW_SCALLOP] + [(u + wide, 0.0)]
                top, foot = ([at(side, *p, out) for p in edge] for out in (0.0, -P.STRAW_LIFT - 0.03))
                foot[0], foot[-1] = (self.point(v, vr, crest - dip(v) - (P.STRAW_LIFT + 0.03) * lean) for v in (u, u + wide))
                shut = {len(edge) - 1} | ({0} if i else set()) | ({len(edge) - 2} if i < count - 1 else set())
                self.b.add_hull(f"{name}-{i}", "thatch_ridge", "cutaway", "roof", {"rule": "cut straw blocks cap the peak", "range": r.key},
                                H.bridge(top, foot, open_sides=tuple(shut), base=False), storey=storey, group="lid")
                low, high = P.SPAR_LINES if i % 2 else P.SPAR_LINES[::-1]
                rod(f"{name}-spar-{i}", side, (u, low), (u + wide, high))
            for k, down in enumerate(P.SPAR_LINES):
                rod(f"{name}-rod-{k}", side, (lo, down), (hi, down))

    def spans(self, r: Range, side: int, keep) -> list[tuple[Fraction, Fraction]]:
        v = r.v0 - EPS if side < 0 else r.v1 + EPS
        cuts = sorted({r.u0, r.u1} | {u for room in self.rooms for u in self.frame.rect(room)[:2] if r.u0 < u < r.u1})
        out: list[tuple[Fraction, Fraction]] = []
        for a, c in zip(cuts, cuts[1:]):
            if keep(_height_at(self.rooms, self.frame, (a + c) / 2, v)):
                if out and out[-1][1] == a:
                    out[-1] = (out[-1][0], c)
                else:
                    out.append((a, c))
        return out

    def wall_material(self, r: Range) -> str | None:
        return "stone" if float(self.fixture.stone_to) >= r.top else None

    def high_wall(self, r: Range, hr: float, tan: float, storey: int) -> None:
        if self.form == "mono":
            spans = self.spans(r, r.high, lambda h: h <= r.height)
        else:
            spans = self.spans(r, r.high, lambda h: h == r.height)
        vr = float(r.v0 if r.high < 0 else r.v1)
        depth = float(self.m.wall_depth)
        inner = hr - depth * tan
        v = vr - r.high * depth / 2
        for a, c in spans:
            key = f"roof/{r.key}/high-wall-{float(a):g}-{float(c):g}"
            source = {"rule": "the high wall carries the one-sided roof", "range": r.key}
            self.place(key, "mono_wall", "box", source, float(a + c) / 2, (r.top + inner) / 2, v,
                       (float(c - a), inner - r.top, depth), storey=storey, material=self.wall_material(r))
            self.place(f"{key}/wedge", "mono_wall", "prism", source, float(a + c) / 2, (inner + hr) / 2, v,
                       (depth, hr - inner, float(c - a)), 90.0, storey=storey, parent=key,
                       apex=high_apex(r), material=self.wall_material(r))
            self.walls.append({"key": key, "range": r.key, "u": [float(a), float(c)], "at": vr, "base": r.top,
                               "inner": inner, "top": hr})

    def parapet_ring(self, r: Range, hr: float, theta: float, storey: int) -> None:
        surface = hr + self.thick / math.cos(theta)
        top = surface + float(P.ROOF_PARAPET)
        depth = float(self.m.wall_depth)
        edges = []
        for side in (-1, 1):
            for a, c in self.spans(r, side, lambda h: h < r.height):
                edges.append((f"v{0 if side < 0 else 1}-{float(a):g}", float(a + c) / 2,
                              float(r.v0 if side < 0 else r.v1) - side * depth / 2, (float(c - a), top - r.top, depth)))
        for idx in (0, 1):
            if r.ends[idx] in ("free", "lower"):
                inward = 1 if idx == 0 else -1
                at = r.u0 if idx == 0 else r.u1
                low, high = (float(v) - side * depth * any(at in span for span in self.spans(r, side, lambda h: h < r.height))
                             for side, v in ((-1, r.v0), (1, r.v1)))
                edges.append((f"u{idx}", float(at) + inward * depth / 2, (low + high) / 2, (depth, top - r.top, high - low)))
        for edge, u, v, size in edges:
            key = f"roof/{r.key}/parapet-{edge}"
            self.place(key, "roof_parapet", "box", {"rule": "a parapet stands round the flat roof", "range": r.key,
                       "edge": edge}, u, (r.top + top) / 2, v, size, storey=storey)
            self.parapets.append({"key": key, "range": r.key, "edge": edge, "base": r.top, "top": top,
                                  "surface": surface})

    def find_valleys(self) -> None:
        seen = set()
        for f in self.fields:
            if f["edge"] not in ("valley", "wall"):
                continue
            r = next(x for x in self.ranges if x.key == f["range"])
            line = f["edge_at"]
            a, c = f["u"]
            if f["edge"] == "valley":
                partner = [g for g in self.fields if g["range"] != f["range"] and g["edge"] == "valley"
                           and g["height"] == f["height"]
                           and abs(g["edge_at"] - line) < 1e-9 and g["u"][0] < c and a < g["u"][1]]
                if not partner:
                    continue
                g = partner[0]
                a, c = max(a, g["u"][0]), min(c, g["u"][1])
                ident = tuple(sorted((f["range"], g["range"]))) + (round(a, 4), round(c, 4))
                if ident in seen:
                    continue
                seen.add(ident)
            outlets = []
            for u in (a - float(EPS), c + float(EPS)):
                blocked = any(n.height > r.height and n.holds(P.q(round(u, 6)), P.q(round(line, 6)), closed=True)
                              or n.holds(P.q(round(u, 6)), P.q(round(line, 6))) for n in self.ranges)
                x, z = self.frame.xz(u, line)
                outlets.append({"at": [x, z], "open": not blocked})
            key = f"valley/{f['range']}-{a:g}-{c:g}"
            row = {"key": key, "kind": f["edge"], "height": r.top, "outlets": outlets,
                   "line": [list(self.frame.xz(a, line)), list(self.frame.xz(c, line))]}
            self.valleys.append(row)
            if not any(o["open"] for o in outlets):
                self.wrong.append(Diagnostic("valley_without_outlet", key, P.q(round(a, 6)), P.q(round(c, 6)), "roof",
                                             f"the {f['edge']} at {line:g} is closed by a taller wall at both ends"))

    def covering(self, x: float, z: float) -> dict | None:
        best = None
        for f in self.fields:
            if H.contains([tuple(p) for p in f["poly"]], x, z, 1e-9) and (best is None or f["top"] > best["top"]):
                best = f
        return best

    def place_chimney(self) -> None:
        x, z = (float(v) for v in self.chimney)
        f = self.covering(x, z)
        if f is None:
            return
        v = Frame(f["axis"]).uv(x, z)[1]
        low, high = f["top"], f["ridge_y"] + 1.2
        roof_y = f["ridge_y"] - abs(v - f["ridge"]) * f["tan"]
        storey = f["height"] - 1
        self.b.sockets.append({"key": "roof/chimney", "purpose": "chimney", "at": self.b.world(x, roof_y, z),
                               "source": {"rule": "chimney socket on the roof field", "field": f["key"]}})
        self.b.add("roof/chimney/anchor", "chimney_foot", "anchor", "anchor", "roof", {"rule": "the chimney leaves the roof here"},
                   (x, roof_y, z), (0.0, 0.0, 0.0), storey=storey)
        self.b.add("roof/chimney", "chimney", "box", "cutaway", "roof", {"rule": "chimney stands on its socket",
                   "socket": "roof/chimney"}, (x, (low + high) / 2, z), (1.2, high - low, 1.2), storey=storey,
                   group="lid", parent=f["key"])
        self.b.add("roof/chimney/cap", "chimney_cap", "box", "cutaway", "roof", {"rule": "cap on the chimney"},
                   (x, high + 0.1, z), (CHIMNEY_CAP, 0.2, CHIMNEY_CAP), storey=storey, group="lid", parent="roof/chimney")
        self.b.add("roof/chimney/pot", "chimney_pot", "cylinder", "detail", "roof", {"rule": "clay pot on the chimney"},
                   (x, high + 0.52, z), (0.45, 0.64, 0.45), storey=storey, group="lid", parent="roof/chimney")

    def gable_face(self, u: float, v: float, inward: int) -> F.Plane:
        x, z = self.frame.xz(u, v)
        x2, z2 = self.frame.xz(u - inward, v)
        return F.Plane((x, z), math.degrees(math.atan2(x2 - x, z2 - z)) % 360)

    def gable_window(self, r: Range, idx: int, hr: float) -> F.Gap | None:
        if not (self.fixture.gable_glass and F.framed(self.b) and self.fixture.face.windows and r.kind == "gable" and self.end(r, idx) != "hip" and r.ends[idx] == "free"):
            return None
        if self.flush("u", idx, r.u0 if idx == 0 else r.u1) or hr - r.top < 5.0:
            return None
        return F.Gap(-0.5, 0.5, r.top + 1.0, r.top + 2.3)

    def frame_gable(self, r: Range, idx: int, outer: float, inward: int, vr: float, hr: float, window: F.Gap | None,
                    storey: int) -> None:
        half, knee = float(r.v1 - r.v0) / 2, self.knee(r, idx, hr)
        if hr - r.top < 1.2 or half < 1.5:
            return
        face = self.gable_face(outer, vr, inward)
        key = f"roof/{r.key}/gable-{'lo' if idx == 0 else 'hi'}"
        side = self.frame.name(("u", idx))
        alone = bool(self.gable_step(r, idx)) or F.sill_top(self.b, r.top - float(r.tall), r.top) is None or any(word == side for word, _, _ in (*self.fixture.touch, *(self.fixture.party if r.height == 1 else ())))
        members = F.gable(half, r.top, hr, r.top + knee if knee else hr, window, alone, self.fixture.face.pattern)
        F.lay(self.b, face, key, members, {"rule": "timber framing on the gable end", "range": r.key}, storey, "roof", "lid")
        if window is None:
            return
        source = {"rule": "a window lights the roof", "range": r.key}
        x, z = F.point(face, 0.0, 0.0)
        self.b.add(f"{key}/window/anchor", "window", "anchor", "anchor", "roof", source, (x, r.top, z), (4.0, 0.0, 0.0), face.yaw,
                   storey=storey, group="lid")
        trim, col = 0.2, self.b.frame_colour()
        for name, t0, t1, y0, y1 in (("lintel", window.start, window.end, window.head, window.head + trim),
                                     ("sill", window.start, window.end, window.sill - trim, window.sill),
                                     ("jamb-left", window.start - trim, window.start, window.sill - trim, window.head + trim),
                                     ("jamb-right", window.end, window.end + trim, window.sill - trim, window.head + trim)):
            x, z = F.point(face, (t0 + t1) / 2, -0.05)
            self.b.add(f"{key}/window/{name}", "window", "box", "detail", "roof", source, (x, (y0 + y1) / 2, z), (t1 - t0, y1 - y0, 0.3),
                       face.yaw, storey=storey, group="lid", colour=col)
        x, z = F.point(face, 0.0, -0.2)
        self.b.add(f"{key}/window/glass", "blind_glass", "box", "detail", "roof", source, (x, (window.sill + window.head) / 2, z),
                   (window.end - window.start, window.head - window.sill, 0.1), face.yaw, storey=storey, group="lid")

    def place_dormers(self) -> None:
        want = min(self.fixture.dormers, 2)
        candidates = []
        for r in self.ranges:
            if r.kind != "gable":
                continue
            vr, hr, tan = self.slopes[r.key]
            if hr - r.top < 3.0:
                continue
            for side in (1, -1):
                if self.flush("v", side, r.v1 if side > 0 else r.v0):
                    continue
                for a, c, kind in self.pieces(r, side):
                    if kind == "eave" and c - a >= 6.0:
                        street_match = self.fixture.street and self.frame.name(("v", side)) == self.fixture.street
                        candidates.append((1 if street_match else 0, c - a, r, side, a, c, vr, hr, tan))
        if not candidates:
            return
        candidates.sort(key=lambda row: (row[0], row[1]), reverse=True)
        _, span_len, r, side, a, c, vr, hr, tan = candidates[0]
        count = 1 if span_len < 10.0 else want
        us = [(a + c) / 2] if count == 1 else [a + (c - a) * 0.3, a + (c - a) * 0.7]
        edge = float(r.v1 if side > 0 else r.v0)
        dw, dh, dd = 2.0, 1.5, 2.2
        v_front = edge - side * 1.1
        v_mid = v_front - side * (dd / 2)
        y_base = r.top + 1.1 * tan
        storey = r.height - 1
        src = {"rule": "dormer seated on the roof slope", "range": r.key}
        for i, uc in enumerate(us):
            key = f"roof/{r.key}/dormer-{i}"
            cx, cz = self.frame.xz(uc, v_mid)
            self.b.add(f"{key}/wall", "dormer_wall", "box", "detail", "roof", src,
                       (cx, y_base + dh / 2, cz), (dw, dh, dd), yaw=self.frame.turn, storey=storey, group="lid")
            wx, wz = self.frame.xz(uc, v_front + side * 0.04)
            self.b.add(f"{key}/window", "dormer_window", "box", "detail", "roof", src,
                       (wx, y_base + dh * 0.55, wz), (1.1, 0.9, 0.08), yaw=self.frame.turn, storey=storey, group="lid")
            self.b.add(f"{key}/roof", "dormer_roof", "prism", "detail", "roof", src,
                       (cx, y_base + dh + 0.45, cz), (dw + 0.4, 0.9, dd + 0.4), yaw=self.frame.turn, storey=storey,
                       group="lid", material=self.cover.material)
            self.dormers.append({"key": key, "range": r.key, "side": self.frame.name(("v", side)),
                                 "at": list(self.frame.xz(uc, v_front)), "y": round(y_base, 4)})

    def rows(self) -> dict:
        return {"axis": self.frame.axis, "form": self.form, "covering": self.cover.key,
                "ranges": [{"key": r.key, "u": [float(r.u0), float(r.u1)], "v": [float(r.v0), float(r.v1)],
                            "height": r.height, "top": r.top, "kind": r.kind, "free": r.free, "high": r.high,
                            "ends": list(r.ends), "cover_ends": [self.end(r, 0), self.end(r, 1)]}
                           for r in self.ranges],
                "fields": self.fields, "valleys": self.valleys, "gables": self.gables, "steps": self.steps, "parapets": self.parapets,
                "walls": self.walls, "dormers": self.dormers}
