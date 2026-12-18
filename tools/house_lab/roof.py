from __future__ import annotations

import math
from dataclasses import dataclass, field
from fractions import Fraction

from tools.house_lab import parts as P
from tools.house_lab.footprint import EPS, Room
from tools.house_lab.wall_fit import Diagnostic

SIDE_NAMES = ("north", "south", "east", "west")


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

    @property
    def top(self) -> float:
        return (self.height - 1) * float(P.LEVEL) + float(P.STOREY)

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


def derive_ranges(rooms: list[Room], axis: str, span: Fraction | None, plot: list[Room]) -> tuple[Frame, list[Range]]:
    frame = Frame(axis)
    us, vs = set(), set()
    for r in rooms:
        u0, u1, v0, v1 = frame.rect(r)
        us |= {u0, u1}
        vs |= {v0, v1}
    lo, hi = min(frame.rect(r)[2] for r in plot), max(frame.rect(r)[3] for r in plot)
    lines = set()
    t = lo + span if span else hi
    while t < hi:
        lines.add(t)
        t += span
    vs |= lines
    us, vs = sorted(us), sorted(vs)
    bands: list[list] = []
    for v0, v1 in zip(vs, vs[1:]):
        vm = (v0 + v1) / 2
        profile = tuple(_height_at(rooms, frame, (u0 + u1) / 2, vm) for u0, u1 in zip(us, us[1:]))
        if bands and bands[-1][2] == profile and v0 not in lines:
            bands[-1][1] = v1
        else:
            bands.append([v0, v1, profile])
    out: list[Range] = []
    for v0, v1, profile in bands:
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
    def __init__(self, b, rooms: list[Room], axis: str, span: Fraction, chimney, form: str, high: int, pitch: float,
                 eave: Fraction, covering: P.Covering):
        self.b = b
        self.rooms = rooms
        self.form = form
        self.frame, self.ranges = derive_ranges(rooms, axis, span if form in ("gable", "low") else None, list(b.fixture.rooms))
        self.chimney = chimney
        self.fields: list[dict] = []
        self.valleys: list[dict] = []
        self.gables: list[dict] = []
        self.parapets: list[dict] = []
        self.walls: list[dict] = []
        self.wrong: list[Diagnostic] = []
        self.cover = covering
        self.eave, self.thick = float(eave), float(covering.thick)
        self.verge = 0.0 if form == "flat" else float(P.ROOF_STAND_IN.verge)
        boxes = [self.frame.rect(r) for r in rooms]
        self.plot = {("u", 0): min(b[0] for b in boxes), ("u", 1): max(b[1] for b in boxes),
                     ("v", -1): min(b[2] for b in boxes), ("v", 1): max(b[3] for b in boxes)}
        self.abut = {self.frame.side(name) for name in b.fixture.abut}
        word = b.fixture.gable_jetty
        self.step = float(P.jetty_size(b.m, word)) if word in P.JETTY_WORDS[1:] and b.m.jetty is not None else 0.0
        self.reach = {self.frame.side(name) for name, _ in b.fixture.reach if name in SIDE_NAMES}
        self.steps: list[dict] = []
        self.nominal = math.tan(math.radians(pitch))
        for r in self.ranges:
            if form == "flat" or (form == "mono" and r.kind == "gable"):
                r.kind, r.high, r.free = "lean", r.high if r.kind == "lean" else high, True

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
        if r.kind != "gable" or r.ends[idx] != "free" or ("u", idx) not in self.reach or float(at) != self.plot[("u", idx)]:
            return 0.0
        return self.step

    def extent(self, r: Range) -> tuple[float, float]:
        lo = float(r.u0) - (self.verge + self.stepped(r, 0) if r.ends[0] in ("free", "lower") and not self.flush("u", 0, r.u0) else 0.0)
        hi = float(r.u1) + (self.verge + self.stepped(r, 1) if r.ends[1] in ("free", "lower") and not self.flush("u", 1, r.u1) else 0.0)
        return lo, hi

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

    def build(self) -> None:
        for r in self.ranges:
            self.range_roof(r)
        self.find_valleys()
        if self.step and not self.steps:
            self.wrong.append(Diagnostic("gable_jetty_no_end", self.b.fixture.key, P.q(0), P.q(0), "jetty",
                                         "no gable ends on a side the house may step out on"))
        if self.chimney is not None:
            self.place_chimney()

    def range_roof(self, r: Range) -> None:
        vr, hr, tan = self.slope(r)
        theta = math.atan(tan)
        storey = r.height - 1
        sides = (-1, 1) if r.kind == "gable" else (r.high * -1,)
        lo, hi = self.extent(r)
        for side in sides:
            edge = float(r.v1 if side > 0 else r.v0)
            eave = 0.0 if self.flush("v", side, r.v1 if side > 0 else r.v0) else self.eave
            for a, c, kind in ([(lo, hi, "eave")] if self.form == "flat" else self.pieces(r, side)):
                end = edge + side * (eave - math.sin(theta) * self.thick if kind == "eave" else 0.0)
                key = f"roof/{r.key}/{'s' if side > 0 else 'n'}-{a:g}-{c:g}"
                vm = (vr + end) / 2
                ym = hr - abs(vm - vr) * tan
                vc = vm + side * math.sin(theta) * self.thick / 2
                yc = ym + math.cos(theta) * self.thick / 2
                source = {"rule": "roof field over the footprint", "range": r.key, "side": side, "edge": kind,
                          "pitch_deg": round(math.degrees(theta), 4)}
                self.place(key, "roof_plane", "box", source, (a + c) / 2, yc, vc,
                           (c - a, self.thick, abs(end - vr) / math.cos(theta)), 0.0 if side > 0 else 180.0,
                           math.degrees(theta), storey)
                reach = end + side * math.sin(theta) * self.thick if kind == "eave" else end
                ua, va = self.frame.xz(a, min(vr, reach))
                ub, vb = self.frame.xz(c, max(vr, reach))
                self.fields.append({"key": key, "range": r.key, "height": r.height, "top": r.top, "axis": self.frame.axis,
                                    "plan": [min(ua, ub), max(ua, ub), min(va, vb), max(va, vb)], "ridge": vr,
                                    "ridge_y": hr, "tan": tan, "side": side, "edge": kind, "edge_at": edge,
                                    "u": [a, c], "walkable": math.degrees(theta) <= P.WALK_PITCH + 1e-9})
        for side in sides:
            if self.form != "flat" and self.flush("v", side, r.v1 if side > 0 else r.v0):
                self.close_flush(r, side, theta, storey)
        if r.kind == "gable":
            self.place(f"roof/{r.key}/ridge", "ridge", "box", {"rule": "ridge caps the peak", "range": r.key},
                       (lo + hi) / 2, hr + float(P.RIDGE_SIZE) / 2, vr,
                       (hi - lo, float(P.RIDGE_SIZE), float(P.RIDGE_SIZE)), storey=storey)
        span = float(r.v1 - r.v0)
        rise = (hr - r.top)
        for idx, u in ((0, float(r.u0)), (1, float(r.u1))):
            if r.ends[idx] in ("free", "lower") and self.form != "flat":
                inward = 1 if idx == 0 else -1
                apex = high_apex(r)
                key = f"roof/{r.key}/gable-{'lo' if idx == 0 else 'hi'}"
                step = self.stepped(r, idx)
                uc = u - inward * step + inward * float(P.WALL_DEPTH) / 2
                self.place(key, "gable", "prism", {"rule": "gable closes the end", "range": r.key}, uc, r.top + rise / 2,
                           float(r.v0) + span / 2, (span, rise, float(P.WALL_DEPTH)), 90.0, storey=storey, apex=apex,
                           material=self.wall_material(r))
                x, z = self.frame.xz(u, float(r.v0) + span / 2)
                self.gables.append({"key": key, "range": r.key, "line": "u", "at": u, "base": r.top, "rise": rise,
                                    "span": span, "xz": [x, z], "step": step})
                if step:
                    self.steps.append({"key": key, "range": r.key, "side": self.frame.name(("u", idx)),
                                       "line": u if self.frame.axis == "x" else -u, "depth": step,
                                       "span": [float(r.v0), float(r.v1)], "top": r.top, "storey": storey})
            elif r.ends[idx] == "taller":
                u_in = u + (0.05 if idx == 0 else -0.05)
                self.place(f"roof/{r.key}/flashing-{'lo' if idx == 0 else 'hi'}", "flashing", "prism",
                           {"rule": "flashing against the taller wall", "range": r.key}, u_in, r.top + rise / 2,
                           float(r.v0) + span / 2, (span, rise + 0.2, 0.1), 90.0, storey=storey,
                           apex=high_apex(r))
        if r.free:
            self.high_wall(r, hr, tan, storey)
        if self.form == "flat":
            self.parapet_ring(r, hr, theta, storey)
        if r.kind == "lean" and not r.free:
            self.place(f"roof/{r.key}/flashing-high", "flashing", "box", {"rule": "flashing along the taller wall",
                       "range": r.key}, (lo + hi) / 2, hr + self.thick + 0.1, vr - r.high * 0.1, (hi - lo, 0.2, 0.2),
                       storey=storey)

    def close_flush(self, r: Range, side: int, theta: float, storey: int) -> None:
        edge = float(r.v1 if side > 0 else r.v0)
        depth, rise = math.sin(theta) * self.thick, self.thick / math.cos(theta)
        if depth <= 1e-9:
            return
        for a, c, kind in self.pieces(r, side):
            a, c = max(a, float(r.u0)), min(c, float(r.u1))
            if kind != "eave" or c - a <= 1e-9:
                continue
            key = f"roof/{r.key}/flush-{'s' if side > 0 else 'n'}-{a:g}-{c:g}"
            source = {"rule": "closes the wall top under a roof that ends flush on the plot line", "range": r.key}
            low = math.tan(theta) * depth
            v = edge - side * depth / 2
            self.place(key, "gable", "box", source, (a + c) / 2, r.top + low / 2, v, (depth, low, c - a), 90.0,
                       storey=storey, material=self.wall_material(r))
            self.place(f"{key}/cap", "gable", "prism", source, (a + c) / 2, r.top + (low + rise) / 2, v,
                       (depth, rise - low, c - a), 90.0, storey=storey, parent=key, apex=1.0 if side < 0 else 0.0,
                       material=self.wall_material(r))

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
        return "stone" if float(self.b.fixture.stone_to) >= r.top else None

    def high_wall(self, r: Range, hr: float, tan: float, storey: int) -> None:
        if self.form == "mono":
            spans = self.spans(r, r.high, lambda h: h <= r.height)
        else:
            spans = self.spans(r, r.high, lambda h: h == r.height)
        vr = float(r.v0 if r.high < 0 else r.v1)
        depth = float(P.WALL_DEPTH)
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
        depth = float(P.WALL_DEPTH)
        edges = []
        for side in (-1, 1):
            for a, c in self.spans(r, side, lambda h: h < r.height):
                edges.append((f"v{0 if side < 0 else 1}-{float(a):g}", float(a + c) / 2,
                              float(r.v0 if side < 0 else r.v1) - side * depth / 2, (float(c - a), top - r.top, depth)))
        for idx in (0, 1):
            if r.ends[idx] in ("free", "lower"):
                inward = 1 if idx == 0 else -1
                edges.append((f"u{idx}", float(r.u0 if idx == 0 else r.u1) + inward * depth / 2, float(r.v0 + r.v1) / 2,
                              (depth, top - r.top, float(r.v1 - r.v0))))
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
            x0, x1, z0, z1 = f["plan"]
            if x0 <= x <= x1 and z0 <= z <= z1 and (best is None or f["top"] > best["top"]):
                best = f
        return best

    def place_chimney(self) -> None:
        x, z = (float(v) for v in self.chimney)
        f = self.covering(x, z)
        if f is None:
            self.wrong.append(Diagnostic("chimney_off_roof", "chimney", P.q(0), P.q(0), "chimney",
                                         "the chimney socket lies on no roof field"))
            return
        u, v = self.frame.uv(x, z)
        low, high = f["top"], f["ridge_y"] + 1.2
        roof_y = f["ridge_y"] - abs(v - f["ridge"]) * f["tan"]
        storey = f["height"] - 1
        self.b.sockets.append({"key": "roof/chimney", "purpose": "chimney", "at": self.b.world(x, roof_y, z),
                               "source": {"rule": "chimney socket on the roof field", "field": f["key"]}})
        self.b.add("roof/chimney", "chimney", "box", "cutaway", "roof", {"rule": "chimney stands on its socket",
                   "socket": "roof/chimney"}, (x, (low + high) / 2, z), (1.2, high - low, 1.2), storey=storey,
                   group="lid", parent=f["key"])
        self.b.add("roof/chimney/cap", "chimney_cap", "box", "cutaway", "roof", {"rule": "cap on the chimney"},
                   (x, high + 0.1, z), (1.5, 0.2, 1.5), storey=storey, group="lid", parent="roof/chimney")

    def rows(self) -> dict:
        return {"axis": self.frame.axis, "form": self.form, "covering": self.cover.key,
                "ranges": [{"key": r.key, "u": [float(r.u0), float(r.u1)], "v": [float(r.v0), float(r.v1)],
                            "height": r.height, "top": r.top, "kind": r.kind, "free": r.free, "high": r.high,
                            "ends": list(r.ends)}
                           for r in self.ranges],
                "fields": self.fields, "valleys": self.valleys, "gables": self.gables, "steps": self.steps, "parapets": self.parapets,
                "walls": self.walls}
