from __future__ import annotations

import math
from dataclasses import dataclass, field, replace
from fractions import Fraction

from tools.house_lab import climb as C
from tools.house_lab import parts as P
from tools.house_lab import hull as H
from tools.house_lab.footprint import Door, Line, Opening, Room, Shared, Vertex, derive, room, run_vertices, tables_of, trim_ends, vertices_of
from tools.house_lab.roof import CHIMNEY_CAP, RoofBuilder
from tools.house_lab.wall_fit import Aperture, Diagnostic, Fit, Segment, aperture, fit_run

SCHEMA = 2
ROUND = 4
GRID = 10 ** -ROUND
TOUCH = 10.0 ** (1 - ROUND)
DOOR_STATES = {"closed": 0.0, "opening": 45.0, "open": 90.0, "return": 45.0}


@dataclass(frozen=True)
class Run:
    name: str
    start: tuple[Fraction, Fraction]
    end: tuple[Fraction, Fraction]
    apertures: tuple[Aperture, ...] = ()
    ends: tuple = (True, True)

    @property
    def length(self) -> Fraction:
        return abs(self.end[0] - self.start[0]) + abs(self.end[1] - self.start[1])

    @property
    def yaw(self) -> float:
        dx, dz = float(self.end[0] - self.start[0]), float(self.end[1] - self.start[1])
        return float(round(math.degrees(math.atan2(-dz, dx))) % 360)


@dataclass(frozen=True)
class Look:
    pitch: float | None = None
    eave: Fraction | None = None
    tint: float = 0.0
    covering: str = P.DEFAULT_COVERING


@dataclass(frozen=True)
class Face:
    pattern: str = ""
    infill: str = ""
    paint: str = ""
    frame_paint: str = ""
    windows: str = ""


@dataclass(frozen=True)
class Colonnade:
    hall: str
    spacing: Fraction
    inset: Fraction
    rows: int = 2


@dataclass(frozen=True)
class Stair:
    upper: str
    lower: str
    form: str = "axial"
    width: Fraction = P.q(0)
    base: str = "solid"
    toward: str = "end"


@dataclass(frozen=True)
class Fixture:
    key: str
    about: str
    runs: tuple[Run, ...] = ()
    rooms: tuple[Room, ...] = ()
    shared: tuple[Shared, ...] = ()
    openings: tuple[Opening, ...] = ()
    size: tuple[Fraction, Fraction] = (P.q(0), P.q(0))
    roof: str = ""
    roof_form: str = "gable"
    roof_high: str = ""
    roof_span: Fraction = P.CELL
    porch: str = ""
    chimney: tuple[Fraction, Fraction] | None = None
    detail: tuple[str, Fraction] | None = None
    lamp: tuple[str, Fraction] | None = None
    pivot: tuple[Fraction, Fraction] = (P.q(0), P.q(0))
    slope: Fraction = P.q(0)
    holes: tuple[tuple[Fraction, Fraction, Fraction, Fraction], ...] = ()
    tags: tuple[str, ...] = field(default=())
    family: str = P.DEFAULT_FAMILY
    setting: str = ""
    climbs: tuple[C.Climb, ...] = ()
    stone_to: Fraction = P.q(0)
    raised: Fraction = P.q(0)
    towers: tuple[str, ...] = ()
    round_towers: tuple[tuple[Fraction, Fraction], ...] = ()
    look: Look = Look()
    colonnades: tuple[Colonnade, ...] = ()
    art: str = ""
    stairs: tuple[Stair, ...] = ()
    touch: tuple[tuple[str, Fraction, Fraction], ...] = ()
    shown: tuple[tuple[int, Fraction, Fraction], ...] = ()
    moved: tuple[tuple[str, str, str, str, str], ...] = ()
    jetty: tuple[str, ...] = ()
    reach: tuple[tuple[str, Fraction], ...] = ()
    gable_jetty: str = ""
    ridge: str = ""
    street: str = ""
    roof_ends: str = ""
    face: Face = Face()
    dormers: int = 0
    old: bool = False

    @property
    def abut(self) -> tuple[str, ...]:
        return tuple(sorted({side for side, _, _ in self.touch}))


SIDES = ("north", "south", "east", "west")


def jetty_wrong(fixture: Fixture) -> list[Diagnostic]:
    if not fixture.jetty:
        return []
    m = P.MEASURES[fixture.family]
    upper = max([r.storey for r in fixture.rooms] or [0])
    out = []
    for word in fixture.jetty:
        if word not in P.JETTY_WORDS:
            out.append(Diagnostic("jetty_unknown", fixture.key, P.q(0), P.q(0), "jetty",
                                  f"jetty {word} is none of {', '.join(P.JETTY_WORDS)}"))
    if len(fixture.jetty) != upper:
        out.append(Diagnostic("jetty_storeys", fixture.key, P.q(0), P.q(0), "jetty",
                              f"{len(fixture.jetty)} jetty sizes for {upper} upper storeys"))
    stepped = any(w != "none" for w in fixture.jetty)
    if stepped and m.jetty is None:
        out.append(Diagnostic("jetty_family", fixture.key, P.q(0), P.q(0), "jetty",
                              f"the {fixture.family} family has no jetty sizes"))
    if stepped and not fixture.reach:
        out.append(Diagnostic("jetty_without_reach", fixture.key, P.q(0), P.q(0), "jetty",
                              "a jetty needs a side the house may step out on"))
    for side, _ in fixture.reach:
        if side not in SIDES or side in fixture.abut:
            out.append(Diagnostic("reach_side", fixture.key, P.q(0), P.q(0), "jetty",
                                  f"{side} is no free side of the house to step out on"))
    return out


def gable_jetty_wrong(fixture: Fixture) -> list[Diagnostic]:
    if fixture.gable_jetty and fixture.gable_jetty not in P.JETTY_WORDS:
        return [Diagnostic("gable_jetty_unknown", fixture.key, P.q(0), P.q(0), "jetty",
                           f"gable jetty {fixture.gable_jetty} is none of {', '.join(P.JETTY_WORDS)}")]
    if fixture.gable_jetty not in ("", "none") and not any(w != "none" for w in fixture.jetty):
        return [Diagnostic("gable_jetty_without_jetty", fixture.key, P.q(0), P.q(0), "jetty",
                           "a gable steps out only over a jettied storey")]
    return []


def face_wrong(fixture: Fixture) -> list[Diagnostic]:
    f = fixture.face
    out = []
    if f.pattern not in P.FACE_PATTERNS:
        out.append(Diagnostic("face_pattern_unknown", fixture.key, P.q(0), P.q(0), "face",
                              f"face pattern {f.pattern} is unknown"))
    if f.infill not in P.INFILLS:
        out.append(Diagnostic("face_infill_unknown", fixture.key, P.q(0), P.q(0), "face",
                              f"face infill {f.infill} is unknown"))
    if f.paint and f.paint not in P.PAINTS:
        out.append(Diagnostic("face_paint_unknown", fixture.key, P.q(0), P.q(0), "face",
                              f"face paint {f.paint} is unknown"))
    if f.frame_paint and f.frame_paint not in P.PAINTS:
        out.append(Diagnostic("face_frame_paint_unknown", fixture.key, P.q(0), P.q(0), "face",
                              f"frame paint {f.frame_paint} is unknown"))
    if f.windows not in P.WINDOW_STYLES:
        out.append(Diagnostic("face_windows_unknown", fixture.key, P.q(0), P.q(0), "face",
                              f"window style {f.windows} is unknown"))
    if fixture.dormers < 0 or fixture.dormers > 2:
        out.append(Diagnostic("dormers_out_of_range", fixture.key, P.q(0), P.q(0), "roof",
                              f"dormers {fixture.dormers} must be 0, 1 or 2"))
    return out


def jetty_steps(fixture: Fixture) -> dict[int, Fraction]:
    if jetty_wrong(fixture) or not fixture.jetty:
        return {}
    m = P.MEASURES[fixture.family]
    out, total = {}, P.q(0)
    for storey, word in enumerate(fixture.jetty, 1):
        total += P.jetty_size(m, word)
        out[storey] = total
    return out


def jettied(fixture: Fixture) -> tuple[Room, ...]:
    steps = jetty_steps(fixture)
    if not steps:
        return fixture.rooms
    w, d = fixture.size
    sides = {side for side, _ in fixture.reach}
    out = []
    for r in fixture.rooms:
        o = steps.get(r.storey, P.q(0))
        out.append(replace(r, x0=r.x0 - o if "west" in sides and r.x0 == 0 else r.x0,
                           x1=r.x1 + o if "east" in sides and r.x1 == w else r.x1,
                           z0=r.z0 - o if "north" in sides and r.z0 == 0 else r.z0,
                           z1=r.z1 + o if "south" in sides and r.z1 == d else r.z1))
    return tuple(out)


def _below(rooms: list[Room], r: Room) -> list[Room]:
    return [u for u in rooms if u.storey == r.storey - 1 and u.x0 < r.x1 and r.x0 < u.x1 and u.z0 < r.z1 and r.z0 < u.z1]


def overhangs(rooms: list[Room]) -> list[tuple[Room, str, Fraction, Fraction, Fraction, Fraction]]:
    out = []
    for r in rooms:
        under = _below(rooms, r)
        if r.storey == 0 or not under:
            continue
        x0, x1 = max(r.x0, min(u.x0 for u in under)), min(r.x1, max(u.x1 for u in under))
        z0, z1 = max(r.z0, min(u.z0 for u in under)), min(r.z1, max(u.z1 for u in under))
        for side, wall, edge, a, c in (("north", z0, r.z0, x0, x1), ("south", z1, r.z1, x0, x1),
                                       ("west", x0, r.x0, z0, z1), ("east", x1, r.x1, z0, z1)):
            if edge != wall:
                out.append((r, side, wall, abs(edge - wall), a, c))
    return out


def _shut(b: "Builder", side: str, storey: int) -> list[tuple[float, float]]:
    thick = float(b.m.bracket[1])
    by_key = {r.key: r for r in b.fixture.rooms}
    return [(float(o.at - o.span / 2) - thick, float(o.at + o.span / 2) + thick) for o in b.fixture.openings
            if o.kind == "door" and o.side == side and by_key[o.room].storey <= storey]


def _jetties(b: "Builder", rooms: list[Room]) -> None:
    for r, side, wall, depth, a, c in overhangs(rooms):
        _jetty(b, r.key, side, float(wall), float(depth), float(a), float(c),
               (r.storey - 1) * float(P.LEVEL) + float(P.STOREY), r.storey - 1, _shut(b, side, r.storey - 1))


def _jetty(b: "Builder", room: str, side: str, line: float, o: float, a: float, c: float, top: float, storey: int,
           shut: list[tuple[float, float]]) -> None:
    spacing, wide, deep = (float(v) for v in b.m.joist)
    every, thick = float(b.m.bracket[0]), float(b.m.bracket[1])
    out = {"north": -1.0, "west": -1.0, "south": 1.0, "east": 1.0}[side]
    along = side in ("north", "south")
    free = [t for t in _ticks(a, c, spacing, wide / 2) if not any(lo < t < hi for lo, hi in shut)]
    for i, t in enumerate(free):
        centre = (t, top - deep / 2, line + out * o / 2) if along else (line + out * o / 2, top - deep / 2, t)
        size = (wide, deep, o) if along else (o, deep, wide)
        b.add(f"jetty/{room}/{side}/joist{i}", "joist_end", "box", "frame", "frame",
              {"rule": "the joists of a jettied storey stand out under it", "room": room, "side": side},
              centre, size, storey=storey)
    theta = math.atan(2.0)
    length = (o - thick * math.sin(theta)) / math.cos(theta)
    if length <= 0:
        return
    rise = length * math.sin(theta) + thick * math.cos(theta)
    yaw = {"north": 0.0, "south": 180.0, "west": 90.0, "east": 270.0}[side]
    for i, t in enumerate(t for t in _ticks(a, c, every, thick / 2) if not any(lo < t < hi for lo, hi in shut)):
        y = top - deep - rise / 2
        centre = (t, y, line + out * o / 2) if along else (line + out * o / 2, y, t)
        b.add(f"jetty/{room}/{side}/bracket{i}", "jetty_bracket", "box", "frame", "frame",
              {"rule": "a bracket under a jettied storey carries it to the wall below", "room": room, "side": side},
              centre, (thick, thick, length), yaw, math.degrees(theta), storey=storey)


def _ticks(a: float, c: float, every: float, inset: float) -> list[float]:
    n = max(1, round((c - a - 2 * inset) / every))
    step = (c - a - 2 * inset) / n
    return [a + inset + step * i for i in range(n + 1)]


def stranded_wrong(fixture: Fixture) -> list[Diagnostic]:
    real = {r.key for r in fixture.rooms if not r.decorative}
    lit = {o.room for o in fixture.openings if o.kind == "window"}
    return [Diagnostic("window_without_front", room, P.q(0), P.q(0), "window",
                       f"{source} on {start} falls on a touching stretch and {room} has no free front left for its last window")
            for source, room, start, end, _ in fixture.moved if not end and room in real and room not in lit]


def _rot(heading: float, x: float, z: float) -> tuple[float, float]:
    a = math.radians(heading)
    c, s = round(math.cos(a), 12), round(math.sin(a), 12)
    return c * x + s * z, -s * x + c * z


def _xyz(point: tuple[float, float], y: float) -> tuple[float, float, float]:
    return point[0], y, point[1]


class Builder:
    def __init__(self, fixture: Fixture, heading: int, variants: dict[str, str], detail: bool, lift: float = 0.0):
        self.fixture = fixture
        self.kit = P.KITS[fixture.family]
        self.m = P.MEASURES[fixture.family]
        self.heading = heading % 360
        self.variants = variants
        self.detail = detail
        self.lift = lift
        self.levels = {r.key: r.levels for r in fixture.rooms}
        self.rooms = {r.key: r for r in jettied(fixture)}
        self.placements: list[dict] = []
        self.sockets: list[dict] = []
        self.markers: list[dict] = []
        self.stairs: list[dict] = []
        self.terraces: list[dict] = []

    def world(self, x: float, y: float, z: float) -> list[float]:
        px, pz = float(self.fixture.pivot[0]), float(self.fixture.pivot[1])
        wx, wz = _rot(self.heading, x - px, z - pz)
        return [round(wx, ROUND), round(y + self.lift, ROUND), round(wz, ROUND)]

    def infill_mat(self) -> str:
        if self.m.trim is not None and self.fixture.face.infill:
            return self.fixture.face.infill
        return "plaster"

    def infill_colour(self) -> str:
        return P.PAINTS.get(self.fixture.face.paint, "")

    def frame_colour(self) -> str:
        return P.PAINTS.get(self.fixture.face.frame_paint, "")

    def add(self, key: str, part: str, shape: str, role: str, layer: str, source: dict, centre, size, yaw: float = 0.0,
            pitch: float = 0.0, variant: str = "block", storey: int = 0, group: str = "", parent: str = "",
            roll: float = 0.0, apex: float | None = None, material: str | None = None, hull: tuple | None = None,
            colour: str = "") -> None:
        mat = material or P.material(part)
        col = colour
        if self.m.trim is not None and part in ("gable", "mono_wall", "dormer_wall"):
            if material is None and self.fixture.face.infill:
                mat = self.fixture.face.infill
            if not col and self.fixture.face.paint:
                col = self.infill_colour()
        row = {
            "key": key, "part": part, "variant": variant, "shape": shape, "role": role, "layer": layer, "source": source,
            "material": mat, "storey": storey, "group": group, "parent": parent,
            "local": {"origin": [round(float(v), ROUND) for v in centre], "yaw": round(yaw % 360, ROUND),
                      "pitch": round(pitch, ROUND)},
            "origin": self.world(*[float(v) for v in centre]), "yaw": round((yaw + self.heading) % 360, ROUND),
            "pitch": round(pitch, ROUND), "roll": round(roll, ROUND), "size": [round(float(v), ROUND) for v in size],
        }
        if col:
            row["colour"] = col
        if apex is not None:
            row["apex"] = apex
        if hull is not None:
            row["points"], row["faces"] = hull
        self.placements.append(row)

    def add_hull(self, key: str, part: str, role: str, layer: str, source: dict, hull: tuple, storey: int = 0,
                 group: str = "", parent: str = "", material: str | None = None) -> None:
        points, faces = hull
        lo, hi = H.bounds(points)
        centre = [(a + c) / 2 for a, c in zip(lo, hi)]
        rel = [[round(p[i] - centre[i], ROUND) for i in range(3)] for p in points]
        self.add(key, part, "hull", role, layer, source, centre, [c - a for a, c in zip(lo, hi)], storey=storey,
                 group=group, parent=parent, material=material, hull=(rel, faces))

    def clear_top(self, rooms) -> float:
        levels = max([self.levels.get(k, 1) for k in rooms if k] or [1])
        return (levels - 1) * float(P.LEVEL) + float(P.STOREY)

    def floor(self, key: str) -> float:
        r = self.rooms[key]
        return r.storey * float(P.LEVEL) - float(r.drop)

    def floor_under(self, keys, storey: int) -> float:
        return min([self.floor(k) for k in keys if k in self.rooms] or [storey * float(P.LEVEL)])

    def floor_at(self, keys, storey: int, x: float, z: float) -> float:
        inside = [k for k in keys if k in self.rooms and self.rooms[k].x0 <= x <= self.rooms[k].x1
                  and self.rooms[k].z0 <= z <= self.rooms[k].z1]
        return self.floor_under(inside or keys, storey)

    def ceiling(self, keys, storey: int) -> float:
        return storey * float(P.LEVEL) + self.clear_top(keys)

    def stone_bands(self, y0: float, y1: float) -> list[tuple[float, float, bool]]:
        line = float(self.fixture.stone_to)
        if y1 <= line + 1e-9:
            return [(y0, y1, True)]
        if y0 >= line - 1e-9:
            return [(y0, y1, False)]
        return [(y0, line, True), (line, y1, False)]

    def wall_bands(self, base: float, top: float, y0: float, y1: float) -> list[tuple[float, float, str]]:
        cuts = [(lo, hi, "stone" if stone else "") for lo, hi, stone in self.stone_bands(y0, y1)]
        if self.m.trim is None or self.fixture.face.pattern == "boards" or self.fixture.face.infill == "stone":
            return cuts
        foot = max(base, float(self.fixture.stone_to))
        rail = (foot, foot + float(self.m.trim))
        if rail[1] > top + 1e-9:
            return cuts
        out = []
        for lo, hi, kind in cuts:
            if kind:
                out.append((lo, hi, kind))
                continue
            for a, c, k in ((lo, min(hi, rail[0]), ""), (max(lo, rail[0]), min(hi, rail[1]), "rail"), (max(lo, rail[1]), hi, "")):
                if c - a > 1e-9:
                    out.append((a, c, k))
        return out

    def run_point(self, run, t: float, z: float) -> tuple[float, float]:
        return run_point(run, t, z)

    def box_on_run(self, run, key: str, part: str, role: str, layer: str, source: dict, t0: float, t1: float,
                   z0: float, z1: float, y0: float, y1: float, variant: str = "block", storey: int = 0, yaw: float = 0.0,
                   group: str = "", roll: float = 0.0, material: str | None = None, colour: str = "") -> None:
        box = on_run(run, t0, t1, z0, z1, y0, y1, yaw)
        if box is not None:
            self.add(key, part, "box", role, layer, source, *box, variant=variant, storey=storey, group=group,
                     roll=roll, material=material, colour=colour)


def run_point(run, t: float, z: float) -> tuple[float, float]:
    sx, sz = float(run.start[0]), float(run.start[1])
    a = math.radians(run.yaw)
    ux, uz = round(math.cos(a), 12), round(-math.sin(a), 12)
    nx, nz = round(math.sin(a), 12), round(math.cos(a), 12)
    return sx + ux * t + nx * z, sz + uz * t + nz * z


def on_run(run, t0: float, t1: float, z0: float, z1: float, y0: float, y1: float, yaw: float = 0.0):
    if t1 - t0 <= 1e-9 or z1 - z0 <= 1e-9 or y1 - y0 <= 1e-9:
        return None
    cx, cz = run_point(run, (t0 + t1) / 2, (z0 + z1) / 2)
    return (cx, (y0 + y1) / 2, cz), (t1 - t0, y1 - y0, z1 - z0), run.yaw + yaw


def _faces(line: Line, kit: P.Kit) -> tuple[str, str, str, str]:
    if line.kind in ("partition", "door", "secret"):
        return "interior", "", "interior", ""
    if line.shell == "dressing":
        return "exterior", "", "solid", kit.backing
    if line.shell == "rock":
        return "solid", kit.backing, "interior", ""
    return "exterior", "", "interior", ""


def _door_rows(b: Builder, line: Line, seg: Segment, door: Door, base: float, state: str, o: P.Opening) -> dict:
    part = P.PARTS[seg.part]
    depth, proj = float(P.WALL_DEPTH), (float(part.projection[0]) if line.kind == "exterior" else 0.0)
    mid = float(seg.start + seg.end) / 2
    c0, c1 = mid - float(o.clear) / 2, mid + float(o.clear) / 2
    clear, head = float(o.clear), float(o.head)
    s = door.swing
    if door.hidden:
        leaf = depth
        zf = 0.0 if s < 0 else -depth
    else:
        leaf = float(P.LEAF)
        zf = -depth if s < 0 else proj
    h = 1 if door.hinge == "low" else -1
    ht = c0 if h > 0 else c1

    def pose(alpha: float) -> list[list[float]]:
        a = math.radians(alpha)
        e = (h * math.cos(a), s * math.sin(a))
        n = (-h * math.sin(a), s * math.cos(a))
        pts = [(ht, zf), (ht + clear * e[0], zf + clear * e[1]),
               (ht + clear * e[0] + leaf * n[0], zf + clear * e[1] + leaf * n[1]), (ht + leaf * n[0], zf + leaf * n[1])]
        return [[round(p[0], 6), round(p[1], 6)] for p in pts]

    states = {name: {"angle": angle, "corners": pose(angle)} for name, angle in DOOR_STATES.items()}
    envelope = [min(ht - h * leaf, ht + h * clear), max(ht - h * leaf, ht + h * clear),
                min(zf, zf + s * (clear + leaf)), max(zf, zf + s * (clear + leaf))]
    near = [zf + s * (clear + 0.2), zf + s * (clear + 3.2)]
    far_face = proj if s < 0 else -depth
    far = [far_face - s * (0.8 if line.kind == "exterior" else 0.2), far_face - s * (3.8 if line.kind == "exterior" else 3.2)]
    key = f"{line.name}/{float(seg.start):g}-{float(seg.end):g}"
    return {"key": key, "run": line.name, "part": seg.part, "source": door.source, "hidden": door.hidden, "swing": s, "hinge": door.hinge,
            "pivot": b.world(*_xyz(b.run_point(line, ht, zf), base)), "axis": -s * h,
            "clear": [c0, c1], "span": [float(seg.start), float(seg.end)], "head": head, "base": base, "face": zf, "states": states, "envelope": envelope,
            "approach_swing": [c0, c1, min(near), max(near)], "approach_other": [c0, c1, min(far), max(far)],
            "state": state, "exterior": line.kind == "exterior",
            "foot": b.world(*_xyz(b.run_point(line, mid, 0.0), base))}


def _leaf(b: Builder, line: Line, row: dict, storey: int) -> None:
    corners = row["states"][row["state"]]["corners"]
    (t0, z0), (t1, z1) = corners[0], corners[1]
    (t3, z3) = corners[3]
    angle = math.degrees(math.atan2(-(z1 - z0), t1 - t0))
    ct = (t0 + t1 + t3 + corners[2][0]) / 4
    cz = (z0 + z1 + z3 + corners[2][1]) / 4
    x, z = b.run_point(line, ct, cz)
    base, head = row["base"], row["head"]
    source = {"rule": "leaf hinged on the way's door", "door": row["key"], "state": row["state"]}
    length = math.dist(corners[0], corners[1])
    thick = math.dist(corners[0], corners[3])
    if row["hidden"]:
        b.add(f"{row['key']}/leaf", "secret_leaf", "box", "leaf", "walls", source, (x, base + head / 2, z),
              (length, head, thick), line.yaw + angle, storey=storey)
        return
    b.add(f"{row['key']}/leaf", "door_leaf", "box", "leaf", "walls", source, (x, base + head / 2, z),
          (length, head, thick), line.yaw + angle, storey=storey)


def _on_touch(fixture: Fixture, line, t0: float, t1: float) -> bool:
    if not fixture.touch:
        return False
    a = math.radians(line.yaw)
    nx, nz = round(math.sin(a), 12), round(math.cos(a), 12)
    p0 = run_point(line, t0, 0.0)
    p1 = run_point(line, t1, 0.0)
    w, d = float(fixture.size[0]), float(fixture.size[1])
    if nz < -0.5 and abs(p0[1]) <= 1e-6:
        side, s0, s1 = "north", min(p0[0], p1[0]), max(p0[0], p1[0])
    elif nz > 0.5 and abs(p0[1] - d) <= 1e-6:
        side, s0, s1 = "south", min(p0[0], p1[0]), max(p0[0], p1[0])
    elif nx < -0.5 and abs(p0[0]) <= 1e-6:
        side, s0, s1 = "west", min(p0[1], p1[1]), max(p0[1], p1[1])
    elif nx > 0.5 and abs(p0[0] - w) <= 1e-6:
        side, s0, s1 = "east", min(p0[1], p1[1]), max(p0[1], p1[1])
    else:
        return False
    return any(ts == side and min(s1, float(hi)) - max(s0, float(lo)) > 1e-6 for ts, lo, hi in fixture.touch)


def _diag_bar(b: Builder, line, key: str, source: dict, storey: int, t0: float, y0: float, t1: float, y1: float,
              z0: float, z1: float, beam: float, colour: str) -> None:
    dt, dy = t1 - t0, y1 - y0
    length = math.hypot(dt, dy)
    if length <= beam:
        return
    cx, cz = run_point(line, (t0 + t1) / 2, (z0 + z1) / 2)
    angle = math.degrees(math.atan2(dy, dt))
    b.add(key, "brace", "box", "detail", "walls", source, (cx, (y0 + y1) / 2, cz), (length, beam, z1 - z0),
          yaw=line.yaw, roll=angle, storey=storey, colour=colour)


_FRAMED_PATTERNS = (
    "posts", "braces", "cross", "blocks", "fachwerk",
    "close_stud", "square_grid", "kopfband", "fussband", "strebe", "wilder_mann",
    "andreaskreuz_sill", "raute", "k_brace", "baluster_sill", "herringbone", "double_rail",
)


def _bay_framing(b: Builder, line, key: str, t0: float, t1: float, base: float, top: float, storey: int, source: dict) -> None:
    pattern = b.fixture.face.pattern
    if line.kind != "exterior" or b.m.trim is None or pattern not in _FRAMED_PATTERNS:
        return
    if _on_touch(b.fixture, line, t0, t1):
        return
    foot = max(base, float(b.fixture.stone_to)) + float(b.m.trim)
    head = base + top
    if head - foot < 0.8 or t1 - t0 < 0.6:
        return
    beam = P.FACE_BEAM
    relief = P.FACE_RELIEF
    fcol = b.frame_colour()
    src = dict(source, rule=f"bree face framing ({pattern})")
    b.box_on_run(line, f"{key}/top-rail", "top_rail", "detail", "walls", src, t0, t1, 0.0, relief, head - beam * 1.15, head,
                 storey=storey, colour=fcol)
    inner_top = head - beam * 1.15
    span = t1 - t0
    h = inner_top - foot
    seed = sum(ord(ch) for ch in f"{b.fixture.key}:{key}:{storey}")
    if pattern == "close_stud":
        sub_count = max(2, round(span / 0.85)) if span >= 1.4 else 1
        step = span / sub_count
        for i in range(1, sub_count):
            s = t0 + i * step
            b.box_on_run(line, f"{key}/stud-{i}", "stud", "detail", "walls", src, s - beam * 0.55, s + beam * 0.55, 0.0, relief * 0.9,
                         foot, inner_top, storey=storey, colour=fcol)
        return
    sub_count = max(1, round(span / 2.1)) if span >= 2.3 else 1
    if pattern in ("blocks", "fachwerk", "double_rail") and sub_count >= 2:
        weights = [0.72 + 0.56 * (((seed + i * 7) % 5) / 4.0) for i in range(sub_count)]
        total_w = sum(weights)
        cuts = [t0]
        acc = 0.0
        for w in weights:
            acc += w / total_w
            cuts.append(t0 + span * acc)
        cuts[-1] = t1
    else:
        step = span / sub_count
        cuts = [t0 + i * step for i in range(sub_count + 1)]
    for i in range(1, sub_count):
        s = cuts[i]
        b.box_on_run(line, f"{key}/stud-{i}", "stud", "detail", "walls", src, s - beam * 0.55, s + beam * 0.55, 0.0, relief * 0.9,
                     foot, inner_top, storey=storey, colour=fcol)
    if pattern == "posts":
        return
    if pattern == "square_grid":
        mid_y = foot + h * 0.5
        b.box_on_run(line, f"{key}/mid-rail", "mid_rail", "detail", "walls", src, t0, t1, 0.0, relief,
                     mid_y - beam * 0.65, mid_y + beam * 0.65, storey=storey, colour=fcol)
        return
    if pattern == "double_rail":
        r1 = foot + h * 0.34
        r2 = foot + h * 0.67
        rh = beam * 0.55
        b.box_on_run(line, f"{key}/rail-lo", "mid_rail", "detail", "walls", src, t0, t1, 0.0, relief, r1 - rh, r1 + rh, storey=storey, colour=fcol)
        b.box_on_run(line, f"{key}/rail-hi", "mid_rail", "detail", "walls", src, t0, t1, 0.0, relief, r2 - rh, r2 + rh, storey=storey, colour=fcol)
        for i in range(sub_count):
            a, c = cuts[i], cuts[i + 1]
            if c - a < 1.1:
                continue
            mid = (a + c) / 2
            if (i + storey) % 2 == 0:
                b.box_on_run(line, f"{key}/dr-s-{i}", "stud", "detail", "walls", src, mid - beam * 0.45, mid + beam * 0.45, 0.0, relief * 0.85,
                             r1 + rh, r2 - rh, storey=storey, colour=fcol)
            else:
                b.box_on_run(line, f"{key}/dr-s-{i}", "stud", "detail", "walls", src, mid - beam * 0.45, mid + beam * 0.45, 0.0, relief * 0.85,
                             r2 + rh, inner_top, storey=storey, colour=fcol)
        return
    if pattern in ("braces", "kopfband"):
        mid_y = foot + h * 0.5
        b.box_on_run(line, f"{key}/mid-rail", "mid_rail", "detail", "walls", src, t0, t1, 0.0, relief,
                     mid_y - beam * 0.65, mid_y + beam * 0.65, storey=storey, colour=fcol)
        if sub_count >= 2:
            a, c = cuts[0] + beam / 2, cuts[1] - beam / 2
            if c - a >= 0.9:
                _diag_bar(b, line, f"{key}/brace-l", src, storey, a, mid_y + beam * 0.5, min(c, a + 1.0), inner_top - beam * 0.3,
                          0.0, relief * 0.7, beam * 0.75, fcol)
            a2, c2 = cuts[-2] + beam / 2, cuts[-1] - beam / 2
            if c2 - a2 >= 0.9:
                _diag_bar(b, line, f"{key}/brace-r", src, storey, c2, mid_y + beam * 0.5, max(a2, c2 - 1.0), inner_top - beam * 0.3,
                          0.0, relief * 0.7, beam * 0.75, fcol)
        return
    if pattern == "fussband":
        mid_y = foot + h * 0.52
        b.box_on_run(line, f"{key}/mid-rail", "mid_rail", "detail", "walls", src, t0, t1, 0.0, relief,
                     mid_y - beam * 0.65, mid_y + beam * 0.65, storey=storey, colour=fcol)
        if sub_count >= 2:
            a, c = cuts[0] + beam / 2, cuts[1] - beam / 2
            if c - a >= 0.9:
                _diag_bar(b, line, f"{key}/fuss-l", src, storey, a, mid_y - beam * 0.5, min(c, a + 1.0), foot + beam * 0.3,
                          0.0, relief * 0.7, beam * 0.75, fcol)
            a2, c2 = cuts[-2] + beam / 2, cuts[-1] - beam / 2
            if c2 - a2 >= 0.9:
                _diag_bar(b, line, f"{key}/fuss-r", src, storey, c2, mid_y - beam * 0.5, max(a2, c2 - 1.0), foot + beam * 0.3,
                          0.0, relief * 0.7, beam * 0.75, fcol)
        return
    if pattern == "strebe":
        mid_y = foot + h * 0.5
        b.box_on_run(line, f"{key}/mid-rail", "mid_rail", "detail", "walls", src, t0, t1, 0.0, relief,
                     mid_y - beam * 0.6, mid_y + beam * 0.6, storey=storey, colour=fcol)
        if sub_count >= 2:
            a, c = cuts[0] + beam / 2, cuts[1] - beam / 2
            if c - a >= 0.9:
                _diag_bar(b, line, f"{key}/strebe-l", src, storey, a, foot + beam * 0.3, c, inner_top - beam * 0.3,
                          0.0, relief * 0.7, beam * 0.8, fcol)
            a2, c2 = cuts[-2] + beam / 2, cuts[-1] - beam / 2
            if c2 - a2 >= 0.9:
                _diag_bar(b, line, f"{key}/strebe-r", src, storey, c2, foot + beam * 0.3, a2, inner_top - beam * 0.3,
                          0.0, relief * 0.7, beam * 0.8, fcol)
        return
    if pattern == "k_brace":
        mid_y = foot + h * 0.5
        rh = beam * 0.65
        b.box_on_run(line, f"{key}/mid-rail", "mid_rail", "detail", "walls", src, t0, t1, 0.0, relief,
                     mid_y - rh, mid_y + rh, storey=storey, colour=fcol)
        if sub_count >= 2:
            a, c = cuts[0] + beam / 2, cuts[1] - beam / 2
            if c - a >= 0.9:
                _diag_bar(b, line, f"{key}/kb-lu", src, storey, a, mid_y + rh, min(c, a + 0.95), inner_top - beam * 0.3, 0.0, relief * 0.7, beam * 0.75, fcol)
                _diag_bar(b, line, f"{key}/kb-ll", src, storey, a, mid_y - rh, min(c, a + 0.95), foot + beam * 0.3, 0.0, relief * 0.7, beam * 0.75, fcol)
            a2, c2 = cuts[-2] + beam / 2, cuts[-1] - beam / 2
            if c2 - a2 >= 0.9:
                _diag_bar(b, line, f"{key}/kb-ru", src, storey, c2, mid_y + rh, max(a2, c2 - 0.95), inner_top - beam * 0.3, 0.0, relief * 0.7, beam * 0.75, fcol)
                _diag_bar(b, line, f"{key}/kb-rl", src, storey, c2, mid_y - rh, max(a2, c2 - 0.95), foot + beam * 0.3, 0.0, relief * 0.7, beam * 0.75, fcol)
        return
    if pattern == "wilder_mann":
        mid_y = foot + h * 0.48
        rh = beam * 0.65
        b.box_on_run(line, f"{key}/mid-rail", "mid_rail", "detail", "walls", src, t0, t1, 0.0, relief,
                     mid_y - rh, mid_y + rh, storey=storey, colour=fcol)
        ci = sub_count // 2
        a, c = cuts[ci] + beam / 2, cuts[ci + 1] - beam / 2
        if c - a >= 1.1:
            mid = (a + c) / 2
            b.box_on_run(line, f"{key}/wm-post", "stud", "detail", "walls", src, mid - beam * 0.5, mid + beam * 0.5, 0.0, relief * 0.9,
                         foot, inner_top, storey=storey, colour=fcol)
            _diag_bar(b, line, f"{key}/wm-arm-l", src, storey, mid, mid_y + rh, a, inner_top - beam * 0.3, 0.0, relief * 0.7, beam * 0.75, fcol)
            _diag_bar(b, line, f"{key}/wm-arm-r", src, storey, mid, mid_y + rh, c, inner_top - beam * 0.3, 0.0, relief * 0.7, beam * 0.75, fcol)
            _diag_bar(b, line, f"{key}/wm-leg-l", src, storey, mid, mid_y - rh, a, foot + beam * 0.3, 0.0, relief * 0.7, beam * 0.75, fcol)
            _diag_bar(b, line, f"{key}/wm-leg-r", src, storey, mid, mid_y - rh, c, foot + beam * 0.3, 0.0, relief * 0.7, beam * 0.75, fcol)
        return
    if pattern == "andreaskreuz_sill":
        sill_y = foot + h * 0.42
        rh = beam * 0.68
        b.box_on_run(line, f"{key}/mid-rail", "mid_rail", "detail", "walls", src, t0, t1, 0.0, relief,
                     sill_y - rh, sill_y + rh, storey=storey, colour=fcol)
        for i in range(sub_count):
            a, c = cuts[i] + beam / 2, cuts[i + 1] - beam / 2
            if c - a < 0.75:
                continue
            _diag_bar(b, line, f"{key}/ak-{i}-a", src, storey, a, foot + beam * 0.25, c, sill_y - rh - 0.04, 0.0, relief * 0.65, beam * 0.72, fcol)
            _diag_bar(b, line, f"{key}/ak-{i}-b", src, storey, c, foot + beam * 0.25, a, sill_y - rh - 0.04, 0.0, relief * 0.78, beam * 0.72, fcol)
        return
    if pattern == "baluster_sill":
        sill_y = foot + h * 0.40
        rh = beam * 0.68
        b.box_on_run(line, f"{key}/mid-rail", "mid_rail", "detail", "walls", src, t0, t1, 0.0, relief,
                     sill_y - rh, sill_y + rh, storey=storey, colour=fcol)
        for i in range(sub_count):
            a, c = cuts[i], cuts[i + 1]
            bw = c - a
            n_bal = max(1, round(bw / 0.65)) - 1
            for j in range(1, n_bal + 1):
                bx = a + bw * j / (n_bal + 1)
                b.box_on_run(line, f"{key}/bal-{i}-{j}", "stud", "detail", "walls", src,
                             bx - beam * 0.38, bx + beam * 0.38, 0.0, relief * 0.82, foot, sill_y - rh, storey=storey, colour=fcol)
        return
    if pattern == "raute":
        mid_y = foot + h * 0.44
        rh = beam * 0.65
        b.box_on_run(line, f"{key}/mid-rail", "mid_rail", "detail", "walls", src, t0, t1, 0.0, relief,
                     mid_y - rh, mid_y + rh, storey=storey, colour=fcol)
        ci = sub_count // 2
        a, c = cuts[ci] + beam / 2, cuts[ci + 1] - beam / 2
        if c - a >= 1.0:
            mx = (a + c) / 2
            y_lo = mid_y + rh + 0.06
            y_hi = inner_top - beam * 0.3
            my = (y_lo + y_hi) / 2
            _diag_bar(b, line, f"{key}/raute-1", src, storey, a, my, mx, y_hi, 0.0, relief * 0.7, beam * 0.72, fcol)
            _diag_bar(b, line, f"{key}/raute-2", src, storey, mx, y_hi, c, my, 0.0, relief * 0.7, beam * 0.72, fcol)
            _diag_bar(b, line, f"{key}/raute-3", src, storey, c, my, mx, y_lo, 0.0, relief * 0.7, beam * 0.72, fcol)
            _diag_bar(b, line, f"{key}/raute-4", src, storey, mx, y_lo, a, my, 0.0, relief * 0.7, beam * 0.72, fcol)
        return
    if pattern == "herringbone":
        mid_y = foot + h * 0.46
        rh = beam * 0.65
        b.box_on_run(line, f"{key}/mid-rail", "mid_rail", "detail", "walls", src, t0, t1, 0.0, relief,
                     mid_y - rh, mid_y + rh, storey=storey, colour=fcol)
        for i in range(sub_count):
            a, c = cuts[i] + beam / 2, cuts[i + 1] - beam / 2
            if c - a < 0.85:
                continue
            if i % 2 == 0:
                _diag_bar(b, line, f"{key}/hb-{i}", src, storey, a, mid_y + rh + 0.04, c, inner_top - beam * 0.3, 0.0, relief * 0.7, beam * 0.75, fcol)
            else:
                _diag_bar(b, line, f"{key}/hb-{i}", src, storey, c, mid_y + rh + 0.04, a, inner_top - beam * 0.3, 0.0, relief * 0.7, beam * 0.75, fcol)
        return
    if pattern == "cross":
        for i in range(sub_count):
            a, c = cuts[i] + beam / 2, cuts[i + 1] - beam / 2
            if c - a < 0.6:
                continue
            _diag_bar(b, line, f"{key}/cross-{i}-a", src, storey, a, foot + 0.1, c, inner_top - 0.1, 0.0, relief * 0.7, beam * 0.85, fcol)
            _diag_bar(b, line, f"{key}/cross-{i}-b", src, storey, c, foot + 0.1, a, inner_top - 0.1, relief * 0.7, relief * 1.4, beam * 0.85, fcol)
    elif pattern in ("blocks", "fachwerk"):
        mid_frac = 0.44 if storey % 2 == 0 else 0.54
        mid_y = foot + h * mid_frac
        rail_half = beam * 0.72
        b.box_on_run(line, f"{key}/mid-rail", "mid_rail", "detail", "walls", src, t0, t1, 0.0, relief,
                     mid_y - rail_half, mid_y + rail_half, storey=storey, colour=fcol)
        lo_top = mid_y - rail_half
        hi_bot = mid_y + rail_half
        for i in range(sub_count):
            a, c = cuts[i], cuts[i + 1]
            bw = c - a
            if bw < 0.8:
                continue
            mode = (seed + i * 3) % 4
            if mode == 0 and bw >= 1.15:
                sub_mid = a + bw * 0.48
                b.box_on_run(line, f"{key}/substud-hi-{i}", "stud", "detail", "walls", src,
                             sub_mid - beam * 0.45, sub_mid + beam * 0.45, 0.0, relief * 0.85,
                             hi_bot, inner_top, storey=storey, colour=fcol)
            elif mode == 1 and bw >= 1.15:
                sub_mid = a + bw * 0.52
                b.box_on_run(line, f"{key}/substud-lo-{i}", "stud", "detail", "walls", src,
                             sub_mid - beam * 0.45, sub_mid + beam * 0.45, 0.0, relief * 0.85,
                             foot, lo_top, storey=storey, colour=fcol)
            elif mode == 2 and pattern == "fachwerk" and bw >= 1.25 and (i == 0 or i == sub_count - 1):
                if i == 0:
                    _diag_bar(b, line, f"{key}/fw-knee-{i}", src, storey, a + beam / 2, hi_bot + beam * 0.2, min(c - beam / 2, a + 0.95), inner_top - beam * 0.3,
                              0.0, relief * 0.7, beam * 0.75, fcol)
                else:
                    _diag_bar(b, line, f"{key}/fw-knee-{i}", src, storey, c - beam / 2, hi_bot + beam * 0.2, max(a + beam / 2, c - 0.95), inner_top - beam * 0.3,
                              0.0, relief * 0.7, beam * 0.75, fcol)
            elif mode == 3 and bw >= 1.3 and hi_bot + 0.5 < inner_top:
                sub_y = hi_bot + (inner_top - hi_bot) * 0.52
                b.box_on_run(line, f"{key}/subrail-{i}", "mid_rail", "detail", "walls", src,
                             a, c, 0.0, relief * 0.85, sub_y - beam * 0.4, sub_y + beam * 0.4, storey=storey, colour=fcol)


def _window_dressing(b: Builder, line, key: str, t0: float, t1: float, c0: float, c1: float, sill: float, head: float,
                     skin: float, base: float, storey: int, source: dict) -> None:
    if line.kind != "exterior":
        return
    touching = _on_touch(b.fixture, line, t0, t1)
    fcol = b.frame_colour()
    if not touching:
        sill_src = dict(source, rule="protruding window sill and lintel hood")
        s0, s1 = max(t0, c0 - 0.14), min(t1, c1 + 0.14)
        sill_mat = "stone" if b.fixture.face.infill == "stone" or b.m.trim is None else "timber"
        sill_col = "" if sill_mat == "stone" else fcol
        b.box_on_run(line, f"{key}/sill-ledge", "window_sill", "detail", "walls", sill_src, s0, s1,
                     0.0, min(0.08, float(P.proud_of(b.fixture.family))), base + max(0.0, sill - 0.14), base + sill,
                     storey=storey, material=sill_mat, colour=sill_col)
        b.box_on_run(line, f"{key}/hood", "window_hood", "detail", "walls", sill_src, s0, s1,
                     0.0, min(0.07, float(P.proud_of(b.fixture.family))), base + head, base + head + 0.12,
                     storey=storey, material=sill_mat, colour=sill_col)
    style = b.fixture.face.windows
    if not style or style == "plain":
        return
    src = dict(source, rule=f"bree window style ({style})")
    if style == "shuttered" and not touching:
        sw = min((c1 - c0) / 2, max(0.0, c0 - t0), max(0.0, t1 - c1))
        if sw >= 0.25:
            b.box_on_run(line, f"{key}/shutter-l", "shutter", "detail", "walls", src, c0 - sw, c0 - 0.04, 0.0, P.FACE_RELIEF + 0.01,
                         base + sill, base + head, storey=storey)
            b.box_on_run(line, f"{key}/shutter-r", "shutter", "detail", "walls", src, c1 + 0.04, c1 + sw, 0.0, P.FACE_RELIEF + 0.01,
                         base + sill, base + head, storey=storey)
    elif style == "multipane":
        w = c1 - c0
        b.box_on_run(line, f"{key}/pane", "window_pane", "detail", "walls", src, c0, c1, -skin + 0.01, -skin + 0.03,
                     base + sill, base + head, storey=storey)
        v_cols = 3 if w >= 2.2 else 2 if w >= 1.4 else 1
        for i in range(1, v_cols + 1):
            mx = c0 + w * i / (v_cols + 1)
            b.box_on_run(line, f"{key}/mullion-v-{i}", "mullion", "detail", "walls", src, mx - 0.035, mx + 0.035, -skin, -skin + 0.06,
                         base + sill, base + head, storey=storey, colour=fcol)
        h = head - sill
        for k, frac in enumerate((0.33, 0.67)):
            my = base + sill + h * frac
            b.box_on_run(line, f"{key}/mullion-h-{k}", "mullion", "detail", "walls", src, c0, c1, -skin, -skin + 0.06,
                         my - 0.03, my + 0.03, storey=storey, colour=fcol)
    elif style == "bay":
        w = c1 - c0
        h = head - sill
        out = 0.24 if not touching and not any(w_ != "none" for w_ in b.fixture.jetty) else 0.08
        if not touching and out > 0.1:
            b.box_on_run(line, f"{key}/bay-sill", "window_sill", "detail", "walls", src, c0 - 0.12, c1 + 0.12,
                         0.0, out + 0.04, base + max(0.0, sill - 0.18), base + sill, storey=storey, material="timber", colour=fcol)
            b.box_on_run(line, f"{key}/bay-corbel-l", "bracket", "detail", "walls", src, c0 - 0.08, c0 + 0.08,
                         0.0, out * 0.8, base + max(0.0, sill - 0.42), base + max(0.0, sill - 0.18), storey=storey, material="timber", colour=fcol)
            b.box_on_run(line, f"{key}/bay-corbel-r", "bracket", "detail", "walls", src, c1 - 0.08, c1 + 0.08,
                         0.0, out * 0.8, base + max(0.0, sill - 0.42), base + max(0.0, sill - 0.18), storey=storey, material="timber", colour=fcol)
            b.box_on_run(line, f"{key}/bay-cheek-l", "window_sill", "detail", "walls", src, c0 - 0.08, c0 + 0.04,
                         0.0, out, base + sill, base + head, storey=storey, material="timber", colour=fcol)
            b.box_on_run(line, f"{key}/bay-cheek-r", "window_sill", "detail", "walls", src, c1 - 0.04, c1 + 0.08,
                         0.0, out, base + sill, base + head, storey=storey, material="timber", colour=fcol)
            b.box_on_run(line, f"{key}/bay-pane", "window_pane", "detail", "walls", src, c0, c1, out - 0.04, out - 0.01,
                         base + sill, base + head, storey=storey)
            for i in range(1, 3):
                mx = c0 + w * i / 3.0
                b.box_on_run(line, f"{key}/bay-mullion-v-{i}", "mullion", "detail", "walls", src, mx - 0.035, mx + 0.035,
                             out - 0.02, out + 0.03, base + sill, base + head, storey=storey, colour=fcol)
            for k, frac in enumerate((0.35, 0.7)):
                my = base + sill + h * frac
                b.box_on_run(line, f"{key}/bay-mullion-h-{k}", "mullion", "detail", "walls", src, c0, c1,
                             out - 0.02, out + 0.03, my - 0.03, my + 0.03, storey=storey, colour=fcol)
            b.box_on_run(line, f"{key}/bay-roof-low", "window_hood", "detail", "walls", src, c0 - 0.14, c1 + 0.14,
                         0.0, out + 0.06, base + head, base + head + 0.14, storey=storey, material="shingle")
            b.box_on_run(line, f"{key}/bay-roof-top", "window_hood", "detail", "walls", src, c0 - 0.08, c1 + 0.08,
                         0.0, out * 0.55, base + head + 0.14, base + head + 0.34, storey=storey, material="shingle")
        else:
            b.box_on_run(line, f"{key}/pane", "window_pane", "detail", "walls", src, c0, c1, -skin + 0.01, -skin + 0.03,
                         base + sill, base + head, storey=storey)
            mid = (c0 + c1) / 2
            b.box_on_run(line, f"{key}/mullion-v", "mullion", "detail", "walls", src, mid - 0.04, mid + 0.04, -skin, -skin + 0.06,
                         base + sill, base + head, storey=storey, colour=fcol)
    elif style == "boarded":
        h = head - sill
        for k, frac in enumerate((0.2, 0.5, 0.8)):
            by = base + sill + h * frac
            b.box_on_run(line, f"{key}/board-{k}", "window_board", "detail", "walls", src, c0, c1, -skin + 0.02, -skin + 0.08,
                         by - 0.09, by + 0.09, storey=storey, colour=P.PAINTS["grime"])


def _portcullis(b: Builder, line, key: str, c0: float, c1: float, head: float, skin: float, base: float, storey: int,
                source: dict) -> None:
    if line.kind != "exterior":
        return
    src = dict(source, rule="iron portcullis grille in gate arch")
    y0, y1 = base + max(0.4, head - 1.1), base + head
    bars = 5
    span = c1 - c0
    for i in range(bars):
        t = c0 + span * (i + 0.5) / bars
        b.box_on_run(line, f"{key}/portcullis-v-{i}", "portcullis", "detail", "walls", src, t - 0.04, t + 0.04,
                     -skin + 0.06, -skin + 0.14, y0, y1, storey=storey)
    for k, frac in enumerate((0.25, 0.7)):
        hy = y0 + (y1 - y0) * frac
        b.box_on_run(line, f"{key}/portcullis-h-{k}", "portcullis", "detail", "walls", src, c0, c1,
                     -skin + 0.05, -skin + 0.15, hy - 0.04, hy + 0.04, storey=storey)


def _segment_solids(b: Builder, line, result: Fit, index: int, doors: dict, door_rows: list, state: str) -> None:
    seg = result.segments[index]
    part = P.PARTS[seg.part]
    storey = getattr(line, "storey", 0)
    base = b.floor_under(line.rooms, storey)
    ends = line.ends
    low = float(ends[0].margin)
    high = float(line.length - ends[1].margin)
    t0, t1 = max(float(seg.start), low), min(float(seg.end), high)
    key = f"{line.name}/{float(seg.start):g}-{float(seg.end):g}"
    variant = b.variants.get(key, part.variants[0])
    if variant not in part.variants:
        raise ValueError(f"{key}: {seg.part} has no variant {variant} (has {', '.join(part.variants)})")
    source = {"run": line.name, "interval": [float(seg.start), float(seg.end)], "part": seg.part, "from": seg.source,
              "rule": "reserved aperture" if part.opening else ("fill bay" if part.length else "residual infill")}
    depth, skin, top = float(P.WALL_DEPTH), float(P.SKIN), b.ceiling(line.rooms, storey) - base
    outer, outer_part, inner, inner_part = _faces(line, b.kit)
    b.markers.append({"key": f"{key}/joint", "kind": "joint", "at": b.world(*_xyz(b.run_point(line, float(seg.start), 0.0), base))})
    b.add(f"{key}/anchor", seg.part, "anchor", "anchor", "walls", source,
          _xyz(b.run_point(line, float(seg.start + seg.end) / 2, 0.0), base), (float(seg.width), 0.0, 0.0), line.yaw,
          variant=variant, storey=storey)

    def box(name, part_key, role, a, c, z0, z1, y0, y1, layer="walls", src=None, var=variant):
        if line.kind != "exterior" or role not in ("exterior", "frame") or P.material(part_key) == "stone":
            b.box_on_run(line, f"{key}/{name}", part_key, role, layer, src or source, a, c, z0, z1, base + y0, base + y1, var,
                         storey)
            return
        railed = P.material(part_key) == "plaster" and z1 >= -1e-9
        cuts = (b.wall_bands(base, base + top, base + y0, base + y1) if railed else
                [(lo, hi, "stone" if stone else "") for lo, hi, stone in b.stone_bands(base + y0, base + y1)])
        infill_mat = b.infill_mat() if P.material(part_key) == "plaster" else None
        infill_col = b.infill_colour() if P.material(part_key) == "plaster" else ""
        frame_col = b.frame_colour() if P.material(part_key) == "timber" else ""
        for lo, hi, kind in cuts:
            pk = "base_course" if kind == "stone" else "sill_beam" if kind == "rail" else part_key
            mat = None if kind else infill_mat
            col = b.frame_colour() if kind == "rail" else ("" if kind == "stone" else (infill_col or frame_col))
            b.box_on_run(line, f"{key}/{name}" + ("/stone" if kind == "stone" and hi < base + y1 else "/rail" if kind == "rail" else ""),
                         pk, role, layer, src or source,
                         a, c, z0, z1, lo, hi, var, storey, material=mat, colour=col)

    if part.opening is None:
        box("exterior", outer_part or seg.part, outer, t0, t1, -skin, 0.0, 0.0, top)
        box("interior", inner_part or seg.part, inner, t0, t1, -depth, -skin, 0.0, top)
        if variant == "beam":
            box("beam", seg.part, "exterior", t0, t1, 0.0, 0.2, top * 0.5 - 0.15, top * 0.5 + 0.15)
        _bay_framing(b, line, key, t0, t1, base, top, storey, source)
        return
    door = doors.get(seg.source)
    o = door.opening if door and door.opening else part.opening
    mid = float(seg.start + seg.end) / 2
    c0, c1 = mid - float(o.clear) / 2, mid + float(o.clear) / 2
    rise = _sole(b, line, mid) - base
    sill, head = float(o.sill) + rise, float(o.head) + rise
    proj = float(part.projection[0]) * (2 if variant == "deep" else 1) if line.kind == "exterior" else 0.0
    if door and door.opening and (c0 <= t0 or c1 >= t1 or head >= top or c1 <= c0 or head <= sill):
        raise ValueError(f"{door.source}: recorded opening does not fit {key}")
    if seg.part in b.kit.hidden:
        for name, role, z0, z1 in (("exterior", outer, -skin, 0.0), ("interior", inner, -depth, -skin)):
            box(f"{name}-left", "secret_panel", role, t0, c0, z0, z1, 0.0, top)
            box(f"{name}-right", "secret_panel", role, c1, t1, z0, z1, 0.0, top)
            box(f"{name}-head", "secret_panel", role, c0, c1, z0, z1, head, top)
            box(f"{name}-sole", "secret_panel", role, c0, c1, z0, z1, 0.0, rise)
        row = _door_rows(b, line, seg, door, base + rise, state, o)
        door_rows.append(row)
        if row["state"] == "closed":
            _leaf(b, line, row, storey)
        else:
            _leaf(b, line, row, storey)
            box("clear", seg.part, "clear", c0, c1, -depth, 0.0, rise, head)
        _crossing(b, line, f"{key}/step", c0, c1, base, rise, storey, source)
        b.markers.append({"key": f"{key}/secret", "kind": "secret", "at": b.world(*_xyz(b.run_point(line, mid, 0.0), base))})
        return
    blind = isinstance(line, Line) and line.shell == "dressing" and door is None
    front = -skin if blind else -depth
    trim = b.m.trim if line.kind == "exterior" else None
    if trim is None:
        box("jamb-left", seg.part, "frame", t0, c0, front, proj, 0.0, top)
        box("jamb-right", seg.part, "frame", c1, t1, front, proj, 0.0, top)
        box("lintel", part.lintel or seg.part, "frame", c0, c1, front, proj, head, top)
        box("sill", seg.part, "frame", c0, c1, front, proj, 0.0, sill)
    else:
        _trimmed(box, b, seg.part, part.lintel or seg.part, (t0, c0, c1, t1), (sill, head, top), float(trim),
                 (front, skin, proj), "" if blind else inner)
    if blind:
        box("glass", "blind_glass", "frame", c0, c1, -skin, -skin + 0.1, sill, head)
        box("backing", b.kit.backing, "solid", t0, t1, -depth, -skin, 0.0, top)
        if line.kind == "exterior" and o.sill > 0:
            _window_dressing(b, line, key, t0, t1, c0, c1, sill, head, skin, base, storey, source)
        return
    box("clear", seg.part, "clear", c0, c1, -depth, 0.0, sill, head)
    if o.sill == 0:
        _crossing(b, line, f"{key}/step", c0, c1, base, rise, storey, source)
        if door is not None:
            row = _door_rows(b, line, seg, door, base + rise, state, o)
            door_rows.append(row)
            _leaf(b, line, row, storey)
            envelope = row["envelope"]
            box("swing", seg.part, "reserve", envelope[0], envelope[1], envelope[2], envelope[3], rise, head, "reserve",
                dict(source, rule="door swing"))
            for name in ("approach_swing", "approach_other"):
                a, c, z0, z1 = row[name]
                if line.kind == "exterior" and name == "approach_other":
                    continue
                box(name.replace("_", "-"), seg.part, "reserve", a, c, z0, z1, rise + 0.3, head, "reserve",
                    dict(source, rule="clear approach"))
        if line.kind == "exterior":
            if seg.part == "gate_arch":
                _portcullis(b, line, key, c0, c1, head, skin, base, storey, source)
            box("threshold", "threshold", "solid", c0 - 0.2, c1 + 0.2, proj, proj + 0.8, rise, rise + 0.15, "floor")
            if storey == 0 and float(b.fixture.stone_to) >= 0.9:
                stoop_src = dict(source, rule="stone entrance stoop and steps on basement house")
                step_out = 0.28 if any(w_ != "none" for w_ in b.fixture.jetty) else 0.78
                step_h = 0.22
                for idx in range(3):
                    z0 = proj + step_out * (idx / 3.0)
                    z1 = proj + step_out
                    y0 = rise - (idx + 1) * step_h
                    y1 = rise - idx * step_h
                    if y1 > 0.0:
                        b.box_on_run(line, f"{key}/stoop-{idx}", "threshold", "detail", "floor", stoop_src,
                                     c0 - 0.28, c1 + 0.28, z0, z1, max(0.0, y0), max(0.08, y1), storey=storey, material="stone")
                b.box_on_run(line, f"{key}/stoop-curb-l", "base_course", "detail", "walls", stoop_src,
                             c0 - 0.42, c0 - 0.26, proj, proj + step_out, 0.0, max(0.45, rise + 0.22), storey=storey, material="stone")
                b.box_on_run(line, f"{key}/stoop-curb-r", "base_course", "detail", "walls", stoop_src,
                             c1 + 0.26, c1 + 0.42, proj, proj + step_out, 0.0, max(0.45, rise + 0.22), storey=storey, material="stone")
            box("approach", seg.part, "reserve", c0, c1, proj + 0.8, proj + 3.8, rise + 0.3, head, "reserve",
                dict(source, rule="clear approach"))
    elif line.kind == "exterior":
        _window_dressing(b, line, key, t0, t1, c0, c1, sill, head, skin, base, storey, source)
        box("shutter-swing-left", seg.part, "reserve", c0 - float(o.clear) / 2, c0, proj, proj + float(o.clear) / 2,
            sill, head, "reserve", dict(source, rule="shutter swing"))
        box("shutter-swing-right", seg.part, "reserve", c1, c1 + float(o.clear) / 2, proj, proj + float(o.clear) / 2,
            sill, head, "reserve", dict(source, rule="shutter swing"))


def _trimmed(box, b: Builder, part: str, lintel: str, span: tuple, heights: tuple, trim: float, depths: tuple,
             inner: str) -> None:
    t0, c0, c1, t1 = span
    sill, head, top = heights
    front, skin, proj = depths
    a0, a1 = max(t0, c0 - trim), min(t1, c1 + trim)
    low = max(0.0, sill - trim) if sill > 0 else 0.0
    high = min(top, head + trim)
    pieces = [("jamb-left", part, "frame", a0, c0, low, high), ("jamb-right", part, "frame", c1, a1, low, high),
              ("lintel", lintel, "frame", c0, c1, head, high), ("sill", part, "frame", c0, c1, low, sill),
              ("field-left", b.kit.end, "frame", t0, a0, 0.0, top), ("field-right", b.kit.end, "frame", a1, t1, 0.0, top),
              ("field-head", b.kit.end, "frame", a0, a1, high, top), ("field-sill", b.kit.end, "frame", a0, a1, 0.0, low)]
    for name, key, role, x0, x1, y0, y1 in pieces:
        if x1 - x0 > 1e-6 and y1 - y0 > 1e-6:
            box(name, key, role, x0, x1, -skin if name.startswith("field") else front if not inner else -skin,
                0.0 if name.startswith("field") else proj, y0, y1)
    if not inner:
        return
    for name, x0, x1, y0, y1 in (("reveal-left", t0, c0, 0.0, top), ("reveal-right", c1, t1, 0.0, top),
                                 ("reveal-head", c0, c1, head, top), ("reveal-sill", c0, c1, 0.0, sill)):
        if x1 - x0 > 1e-6 and y1 - y0 > 1e-6:
            box(name, part, "frame", x0, x1, front, -skin, y0, y1)


def _sole(b: Builder, line: Line, t: float) -> float:
    if line.kind == "exterior":
        x, z = b.run_point(line, t, -float(P.WALL_DEPTH) / 2)
        return b.floor_at(line.rooms, line.storey, x, z)
    return max([b.floor(k) for k in line.rooms if k in b.rooms] or [line.storey * float(P.LEVEL)])


def _crossing(b: Builder, line: Line, key: str, c0: float, c1: float, base: float, rise: float, storey: int,
              source: dict) -> None:
    n = round(rise / float(P.RISER))
    if n == 0 or line.kind == "exterior":
        return
    depth, tread = float(P.WALL_DEPTH), float(P.TREAD)
    low = 1.0 if b.floor(line.rooms[1]) < b.floor(line.rooms[0]) else -1.0
    face = 0.0 if low > 0 else -depth
    rule = dict(source, rule="steps across a split level")
    for i in range(1, n):
        out = (n - i) * tread
        z0, z1 = sorted((face + low * (out - tread), face + low * out))
        b.box_on_run(line, f"{key}-{i}", "step", "solid", "floor", rule, c0, c1, z0, z1, base, base + i * float(P.RISER),
                     storey=storey)
        b.box_on_run(line, f"{key}-{i}/clear", "step", "reserve", "reserve", dict(source, rule="stair clear"), c0, c1, z0, z1,
                     base + i * float(P.RISER), base + i * float(P.RISER) + float(C.HEADROOM), storey=storey)


STAIR_FORMS = ("axial", "wall")
STAIR_BASES = ("solid", "arch")
WALL_STAIR_WIDTH = P.q(3)
PIER_RISE = 0.6


@dataclass(frozen=True)
class StairPiece:
    name: str
    kind: str
    t: tuple[float, float]
    d: tuple[float, float]
    y: tuple[float, float]


@dataclass(frozen=True)
class StairPlan:
    pieces: tuple[StairPiece, ...]
    walk: tuple[str, ...]
    landings: tuple[str, ...]
    opening: tuple[float, float]
    foot: StairPiece
    reach: tuple[float, float, float]
    walk_width: float


def deep_seam(rise: float) -> bool:
    return rise > float(P.STEPS_DROP) + 1e-9


def _soffit(low: float, h0: float, s: float) -> float:
    return low + h0 * (1 - math.sqrt(max(0.0, 1 - (1 - s) ** 2)))


def stair_plan(stair: Stair, t0: float, t1: float, high: float, low: float) -> StairPlan:
    n = round((high - low) / float(P.RISER))
    riser, tread, landing, cheek = float(P.RISER), float(P.TREAD), float(P.LANDING), float(P.CHEEK)
    if stair.form == "axial":
        w = float(stair.width) or t1 - t0 - 2 * float(P.WALL_DEPTH)
        c0 = (t0 + t1 - w) / 2
        walk_t = (c0 + cheek, c0 + w - cheek)
        steps, at = [], 0.0
        for k in range(1, n):
            depth = landing if k % P.FLIGHT == 0 else tread
            steps.append((k, k % P.FLIGHT == 0, walk_t, (at, at + depth)))
            at += depth
        sides = [((c0, c0 + cheek), None), ((c0 + w - cheek, c0 + w), None)]
        foot = (walk_t, (at, at + float(P.STAIR_FOOT)))
        reach = (c0, c0 + w, at + float(P.STAIR_FOOT))
    else:
        w = float(stair.width or WALL_STAIR_WIDTH)
        side = (w - cheek, w)
        walk_d = (0.0, w - cheek)
        steps = [(1, True, (t0 + cheek, t0 + w), walk_d)]
        at = t0 + w
        for k in range(2, n):
            depth = landing if (k - 1) % P.FLIGHT == 0 else tread
            steps.append((k, (k - 1) % P.FLIGHT == 0, (at, at + depth), walk_d))
            at += depth
        sides = [(None, side)]
        foot = ((at, at + float(P.STAIR_FOOT)), walk_d)
        reach = (t0, at + float(P.STAIR_FOOT), w)
    pieces: list[StairPiece] = []
    tops = {k: high - k * riser for k, _, _, _ in steps}
    bottoms: dict[int, float] = {}
    for k, is_landing, _, _ in steps:
        slab = low if stair.base == "solid" or is_landing else max(low, tops[k] - 2 * riser)
        bottoms[k] = slab
    arches: dict[int, float] = {}
    if stair.base == "arch":
        runs: list[list[int]] = [[]]
        for k, is_landing, _, _ in steps:
            if is_landing:
                runs.append([])
            else:
                runs[-1].append(k)
        for run in runs:
            if not run:
                continue
            h0 = bottoms[run[0]] - low
            for j, k in enumerate(run):
                y = _soffit(low, h0, (j + 0.5) / len(run))
                if y < bottoms[k] - 1e-6:
                    arches[k] = y
    for k, is_landing, wt, wd in steps:
        kind = "landing" if is_landing else "tread"
        pieces.append(StairPiece(f"{k}", kind, wt, wd, (bottoms[k], tops[k])))
        if k in arches:
            pieces.append(StairPiece(f"{k}/arch", "arch", wt, wd, (arches[k], bottoms[k])))
        under = arches.get(k, bottoms[k])
        if stair.form == "axial":
            for i, (ct, _) in enumerate(sides):
                pieces.append(StairPiece(f"{k}/cheek-{i}", "cheek", ct, wd, (under, tops[k] + float(P.BREAST))))
        else:
            pieces.append(StairPiece(f"{k}/cheek", "cheek", wt, sides[0][1], (under, tops[k] + float(P.BREAST))))
            if k == 1:
                pieces.append(StairPiece("1/back", "cheek", (t0, t0 + cheek), (0.0, w), (under, tops[k] + float(P.BREAST))))
    pieces = _piered(pieces, stair, steps, low)
    if stair.form == "wall" and stair.toward == "start":
        pieces = [replace(p, t=(t0 + t1 - p.t[1], t0 + t1 - p.t[0])) for p in pieces]
        foot = ((t0 + t1 - foot[0][1], t0 + t1 - foot[0][0]), foot[1])
    walk = tuple(p.name for p in pieces if p.kind in ("tread", "landing"))
    first = next(p for p in pieces if p.name == "1")
    foot_piece = StairPiece("foot", "foot", foot[0], foot[1], (low, low + float(C.HEADROOM)))
    return StairPlan(tuple(pieces), walk, tuple(p.name for p in pieces if p.kind == "landing"), first.t, foot_piece, reach,
                     min(min(p.t[1] - p.t[0], p.d[1] - p.d[0]) for p in pieces if p.kind in ("tread", "landing")))


def _piered(pieces: list[StairPiece], stair: Stair, steps, low: float) -> list[StairPiece]:
    cheek = float(P.CHEEK)
    axis = 1 if stair.form == "axial" else 0
    ends = [(wt, wd)[axis][1] for k, is_landing, wt, wd in steps if is_landing] + [(steps[-1][2], steps[-1][3])[axis][1]]
    out = []
    for p in pieces:
        if p.kind != "cheek" or p.name == "1/back":
            out.append(p)
            continue
        span = (p.t, p.d)[axis]
        cuts = [(span[0], span[1])]
        for e in ends:
            cuts = [c for a, b in cuts for c in ((a, min(b, e - cheek)), (max(a, e), b)) if c[1] - c[0] > 1e-6]
        for i, c in enumerate(cuts):
            name = p.name if len(cuts) == 1 else f"{p.name}-{i}"
            out.append(replace(p, name=name, t=c if axis == 0 else p.t, d=c if axis == 1 else p.d))
    rails = [p for p in pieces if p.kind == "cheek" and p.name != "1/back"]
    lanes = sorted({(p.t if axis == 1 else p.d) for p in rails})
    for i, e in enumerate(ends):
        top = max([p.y[1] for p in rails if (p.t, p.d)[axis][0] < e - 1e-6 and (p.t, p.d)[axis][1] > e - cheek + 1e-6] or [low])
        for j, lane in enumerate(lanes):
            span = (e - cheek, e)
            out.append(StairPiece(f"pier-{i}-{j}", "pier", span if axis == 0 else lane, lane if axis == 0 else span,
                                  (low, top + PIER_RISE)))
    return out


STAIR_PARTS = {"tread": "", "landing": "stair_landing", "arch": "stair_arch", "cheek": "balustrade"}


def _stair(b: Builder, line: Line, stair: Stair, t0: float, t1: float, low: float, high: float) -> tuple[float, float]:
    sign = 1.0 if b.floor(line.rooms[1]) < b.floor(line.rooms[0]) else -1.0
    face = 0.0 if sign > 0 else -float(P.WALL_DEPTH)
    plan = stair_plan(stair, t0, t1, high, low)
    key = f"stair/{stair.upper}/{stair.lower}"
    pier = next((P.COLUMNS[r.columns] for r in (b.rooms[stair.lower], b.rooms[stair.upper]) if r.columns), b.kit.posts["cross"])
    source = {"run": line.name, "interval": [0.0, float(line.length)], "part": "stair", "stair": key,
              "rule": f"a {stair.form} stair down the terrace"}

    def put(name: str, part: str, role: str, layer: str, src: dict, t, d, y) -> None:
        z0, z1 = sorted((face + sign * d[0], face + sign * d[1]))
        b.box_on_run(line, name, part, role, layer, src, t[0], t[1], z0, z1, y[0], y[1], storey=line.storey, group=key)

    for p in plan.pieces:
        part = pier if p.kind == "pier" else STAIR_PARTS[p.kind] or b.kit.tread
        src = dict(source, part="stair_pier") if p.kind == "pier" else source
        put(f"{key}/{p.name}", part, "solid", "stair", src, p.t, p.d, p.y)
        if p.kind in ("tread", "landing"):
            put(f"{key}/{p.name}/clear", part, "reserve", "reserve", dict(source, rule="stair clear"), p.t, p.d,
                (p.y[1], p.y[1] + float(C.HEADROOM)))
    put(f"{key}/foot", b.kit.tread, "reserve", "reserve", dict(source, rule="stair clear"), plan.foot.t, plan.foot.d, plan.foot.y)
    b.stairs.append({"key": key, "form": stair.form, "base": stair.base, "run": line.name, "upper": stair.upper,
                     "lower": stair.lower, "high": high, "low": low,
                     "walk": [f"{key}/{n}" for n in plan.walk], "landings": [f"{key}/{n}" for n in plan.landings],
                     "clears": {f"{key}/{n}": f"{key}/{n}/clear" for n in plan.walk}, "foot": f"{key}/foot",
                     "opening": list(plan.opening), "rooms": {k: [float(c) for c in (b.rooms[k].x0, b.rooms[k].z0,
                     b.rooms[k].x1, b.rooms[k].z1)] for k in (stair.upper, stair.lower)}})
    return plan.opening


def _rails(b: Builder, line: Line, t0: float, t1: float, opening: tuple[float, float] | None, high: float, sign: float,
           face: float, stair: str) -> list[str]:
    z0, z1 = sorted((face, face - sign * float(P.CHEEK)))
    source = {"run": line.name, "interval": [0.0, float(line.length)], "part": "balustrade",
              "rule": "a stone railing along the terrace edge"}
    spans = [(t0, t1)] if opening is None else [(t0, opening[0]), (opening[1], t1)]
    names = []
    for i, (a, c) in enumerate(s for s in spans if s[1] - s[0] > 1e-6):
        name = f"{line.name}/rail-{i}"
        b.box_on_run(line, name, "balustrade", "solid", "stair", source, a, c, z0, z1, high, high + float(P.BREAST),
                     storey=line.storey)
        names.append(name)
    b.terraces.append({"run": line.name, "high": high, "low": b.floor_under(line.rooms, line.storey), "rails": names,
                       "opening": list(opening) if opening else None, "stair": stair})
    return names


def _open(b: Builder, line: Line, result: Fit, seam: bool, stair: Stair | None = None) -> None:
    base = b.floor_under(line.rooms, line.storey)
    rise = _sole(b, line, 0.0) - base
    t0, t1 = float(line.ends[0].margin), float(line.length - line.ends[1].margin)
    top, header, depth = b.ceiling(line.rooms, line.storey) - base, float(P.HEADER), float(P.WALL_DEPTH)
    source = {"run": line.name, "interval": [0.0, float(line.length)], "part": "open_passage", "rule": "open passage"}
    b.add(f"{line.name}/0-{float(line.length):g}/anchor", "open_passage", "anchor", "anchor", "walls", source,
          _xyz(b.run_point(line, float(line.length) / 2, 0.0), base), (float(line.length), 0.0, 0.0), line.yaw,
          storey=line.storey)
    clear_top = base + top if seam else base + top - header
    if not seam:
        b.box_on_run(line, f"{line.name}/header", "open_passage", "frame", "walls", source, t0, t1, -depth, 0.0,
                     base + top - header, base + top, storey=line.storey)
    b.box_on_run(line, f"{line.name}/sole", "step", "solid", "floor", dict(source, rule="the top step of a split level"),
                 t0, t1, -depth, 0.0, base, base + rise, storey=line.storey)
    if not deep_seam(rise):
        b.box_on_run(line, f"{line.name}/clear", "open_passage", "clear", "walls", source, t0, t1, -depth, 0.0, base + rise,
                     clear_top, storey=line.storey)
        _crossing(b, line, f"{line.name}/step", t0, t1, base, rise, line.storey, source)
        return
    sign = 1.0 if b.floor(line.rooms[1]) < b.floor(line.rooms[0]) else -1.0
    face = 0.0 if sign > 0 else -depth
    opening = _stair(b, line, stair, t0, t1, base, base + rise) if stair else None
    if opening:
        b.box_on_run(line, f"{line.name}/clear", "open_passage", "clear", "walls", source, opening[0], opening[1], -depth,
                     0.0, base + rise, clear_top, storey=line.storey)
    _rails(b, line, t0, t1, opening, base + rise, sign, face, f"stair/{stair.upper}/{stair.lower}" if stair else "")


def yields(fixture: Fixture, v: Vertex) -> bool:
    return "" in v.rooms and (v.storey, v.at[0], v.at[1]) in fixture.shown


def post_face(fixture: Fixture, m: P.Measures, v: Vertex) -> tuple | None:
    if v.box is None or yields(fixture, v):
        return None
    if m.face is None or v.kind == "cross" or "" not in v.rooms:
        return v.box
    x0, z0, x1, z1 = v.box
    x, z = v.at
    return (max(x0, x - m.face), max(z0, z - m.face), min(x1, x + m.face), min(z1, z + m.face))


def _around(box: tuple, face: tuple | None) -> list[tuple[float, float, float, float]]:
    x0, z0, x1, z1 = (float(c) for c in box)
    if face is None:
        return [(x0, z0, x1, z1)]
    fx0, fz0, fx1, fz1 = (float(c) for c in face)
    pieces = [(x0, z0, fx0, z1), (fx1, z0, x1, z1), (fx0, z0, fx1, fz0), (fx0, fz1, fx1, z1)]
    return [p for p in pieces if p[2] - p[0] > 1e-6 and p[3] - p[1] > 1e-6]


def _posts(b: Builder, table: dict) -> None:
    for v in sorted(table.values(), key=lambda v: (v.storey, v.at)):
        if v.box is None:
            continue
        x0, z0, x1, z1 = (float(c) for c in v.box)
        base = b.floor_under(v.rooms, v.storey)
        top = b.ceiling(v.rooms, v.storey) - base
        source = {"vertex": v.key, "kind": v.kind, "part": v.part, "rooms": [k for k in v.rooms if k],
                  "rule": f"the {v.kind} vertex owns one post"}
        if v.part in COLUMN_SHAPES:
            _column(b, f"post/{v.key}", v.part, v.storey, source, (x0, z0, x1, z1), base, top)
            continue
        outer = "" in v.rooms
        source["outer"] = outer
        plain = P.material(v.part) == "stone" or not outer
        bands = [(base, base + top, False)] if plain else b.stone_bands(base, base + top)
        face = post_face(b.fixture, b.m, v)
        fcol = b.frame_colour() if outer else ""
        icol = b.infill_colour() if outer else ""
        imat = b.infill_mat() if outer else None
        if face is not None:
            fx0, fz0, fx1, fz1 = (float(c) for c in face)
            for lo, hi, stone in bands:
                b.add(f"post/{v.key}" + ("/stone" if stone and hi < base + top else ""), "quoin" if stone else v.part, "box",
                      "solid", "walls", source, ((fx0 + fx1) / 2, (lo + hi) / 2, (fz0 + fz1) / 2), (fx1 - fx0, hi - lo, fz1 - fz0),
                      storey=v.storey, colour="" if stone else fcol)
        fill = dict(source, rule=f"the {v.kind} post's depth behind its face" if face else "a touching side shows the neighbour's post")
        cuts = [(base, base + top, "")] if plain else b.wall_bands(base, base + top, base, base + top)
        for i, (a0, c0, a1, c1) in enumerate(_around(v.box, face)):
            for lo, hi, kind in cuts:
                pk = "base_course" if kind == "stone" else "sill_beam" if kind == "rail" else b.kit.end
                b.add(f"post/{v.key}/fill-{i}" + ("/stone" if kind == "stone" and hi < base + top else "/rail" if kind == "rail" else ""),
                      pk, "box", "solid", "walls", fill,
                      ((a0 + a1) / 2, (lo + hi) / 2, (c0 + c1) / 2), (a1 - a0, hi - lo, c1 - c0), storey=v.storey,
                      material=None if kind else imat, colour=fcol if kind == "rail" else ("" if kind == "stone" else icol))
        b.markers.append({"key": f"{v.key}/axes", "kind": "axes", "at": b.world(float(v.at[0]), base, float(v.at[1])),
                          "yaw": b.heading % 360})


TRUNK, ROOT, CROWN = 1.2, 2.6, 2.0
COLUMN_SHAPES = {P.COLUMNS["round"], P.COLUMNS["fluted"], P.COLUMNS["tree"], P.COLUMNS["ringed"]}
BANDS, RINGS, RING = 2, 3, 0.2


def _column(b: Builder, key: str, part: str, storey: int, source: dict, box: tuple[float, float, float, float], base: float,
            top: float) -> None:
    cx, cz = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
    width = box[2] - box[0]
    detail = dict(source, rule=f"detail of the {part} at {key}")
    if part == P.COLUMNS["tree"]:
        b.add(key, part, "cylinder", "solid", "walls", source, (cx, base + top / 2, cz), (TRUNK, top, TRUNK), storey=storey)
        b.add(f"{key}/root", "root", "frustum", "detail", "walls", detail, (cx, base + 0.6, cz), (ROOT, 1.2, ROOT),
              storey=storey, apex=TRUNK / ROOT)
        reach = CROWN / math.sin(math.radians(45))
        for yaw in (0.0, 90.0, 180.0, 270.0):
            a = math.radians(yaw)
            out = reach / 2 * math.cos(math.radians(45))
            b.add(f"{key}/branch-{yaw:g}", "branch", "box", "detail", "walls", detail,
                  (cx + math.sin(a) * out, base + top - CROWN + reach / 2 * math.sin(math.radians(45)), cz + math.cos(a) * out),
                  (0.5, 0.5, reach), yaw, -45.0, storey=storey)
        return
    shaft = width * 0.75
    b.add(key, part, "cylinder", "solid", "walls", source, (cx, base + top / 2, cz), (shaft, top, shaft), storey=storey)
    ringed = part == P.COLUMNS["ringed"]
    for name, y in (("base", base + 0.2), ("capital", base + top - 0.2))[:1 if ringed else 2]:
        b.add(f"{key}/{name}", f"column_{name}", "box", "detail", "walls", detail, (cx, y, cz), (width, 0.4, width),
              storey=storey)
    if ringed:
        for k in range(1, BANDS + 1):
            b.add(f"{key}/band-{k}", "column_band", "cylinder", "detail", "walls", detail,
                  (cx, base + top * k / (BANDS + 1), cz), (shaft + RING, RING, shaft + RING), storey=storey)
        for k in range(RINGS):
            ring = shaft + (width - shaft) * (k + 1) / RINGS
            b.add(f"{key}/ring-{k}", "column_ring", "cylinder", "detail", "walls", detail,
                  (cx, base + top - (RINGS - k - 0.5) * RING, cz), (ring, RING, ring), storey=storey)
    if part == P.COLUMNS["fluted"]:
        for i in range(8):
            a = math.radians(i * 45.0)
            b.add(f"{key}/flute-{i}", "flute", "box", "detail", "walls", detail,
                  (cx + math.sin(a) * shaft / 2, base + top / 2, cz + math.cos(a) * shaft / 2), (0.2, top - 0.8, 0.2),
                  i * 45.0, storey=storey)


def _vertex_row(b: Builder, v: Vertex) -> dict:
    base = v.storey * float(P.LEVEL)
    return {"key": v.key, "kind": v.kind, "storey": v.storey, "at": b.world(float(v.at[0]), base, float(v.at[1])),
            "local": [float(v.at[0]), float(v.at[1])],
            "rooms": [k for k in v.rooms if k], "outer": "" in v.rooms, "part": v.part, "through": v.through,
            "box": [float(c) for c in v.box] if v.box is not None else None,
            "face": [float(c) for c in face] if (face := post_face(b.fixture, b.m, v)) is not None else None,
            "legs": [{"axis": axis, "box": [float(c) for c in leg]} for axis, leg in v.legs]}


def hall_seam(line: Line, rooms: list[Room]) -> bool:
    halls = {r.key: r.hall for r in rooms}
    named = {halls.get(k) for k in line.rooms}
    return len(line.rooms) == 2 and len(named) == 1 and None not in named and "" not in named


def hall_blocks(rooms: list[Room]) -> list[tuple[str, int, list[Room]]]:
    groups: dict[tuple[str, int], list[Room]] = {}
    for r in rooms:
        if not r.decorative:
            groups.setdefault((r.hall or r.key, r.storey), []).append(r)
    return [(key, storey, members) for (key, storey), members in sorted(groups.items())]


def hall_rect(members: list[Room]) -> tuple[Fraction, Fraction, Fraction, Fraction]:
    return (min(r.x0 for r in members), min(r.z0 for r in members), max(r.x1 for r in members), max(r.z1 for r in members))


MAX_LEVELS = 3


def terrace(rooms: tuple[Room, ...], slope: Fraction) -> tuple[Room, ...]:
    def ground(r: Room) -> Fraction:
        return max(slope * r.x0, slope * r.x1)

    high = max(ground(r) for r in rooms if r.storey == 0)
    return tuple(replace(r, drop=(high - ground(r)) // P.RISER * P.RISER) if r.storey == 0 else r for r in rooms)


def _seam_rise(line: Line, by_key: dict[str, Room]) -> Fraction:
    keys = [k for k in line.rooms if k in by_key]
    return max(by_key[k].drop for k in keys) - min(by_key[k].drop for k in keys)


def _open_seam(lines: list[Line], by_key: dict[str, Room], a: str, c: str) -> Line | None:
    return next((line for line in lines if line.kind == "open" and set(line.rooms) == {a, c}
                 and by_key[a].hall and by_key[a].hall == by_key[c].hall), None)


def stair_wrong(rooms: list[Room], lines: list[Line], stairs: tuple[Stair, ...]) -> list[Diagnostic]:
    out = []
    by_key = {r.key: r for r in rooms}
    for s in stairs:
        name = f"stair/{s.upper}/{s.lower}"
        line = _open_seam(lines, by_key, s.upper, s.lower) if s.upper in by_key and s.lower in by_key else None
        if line is None or not deep_seam(float(_seam_rise(line, by_key))) or by_key[s.upper].drop >= by_key[s.lower].drop \
                or s.form not in STAIR_FORMS or s.base not in STAIR_BASES:
            out.append(Diagnostic("stair_off_a_terrace", name, P.q(0), P.q(0), "floor",
                                  f"{name} needs an open seam inside one hall that drops more than "
                                  f"{float(P.STEPS_DROP):g} from {s.upper} down to {s.lower}, a form in {STAIR_FORMS} "
                                  f"and a base in {STAIR_BASES}"))
            continue
        t0, t1 = float(line.ends[0].margin), float(line.length - line.ends[1].margin)
        low = by_key[s.lower]
        high = float(low.storey * P.LEVEL - by_key[s.upper].drop)
        plan = stair_plan(s, t0, t1, high, float(low.storey * P.LEVEL - low.drop))
        across = float(low.z1 - low.z0) if line.yaw % 180 == 0 else float(low.x1 - low.x0)
        room = across - 2 * float(P.WALL_DEPTH)
        r0, r1, deep = plan.reach
        if r0 < t0 - 1e-6 or r1 > t1 + 1e-6 or deep > room + 1e-6 or plan.walk_width < float(P.TREAD) - 1e-6:
            out.append(Diagnostic("stair_too_long", name, P.q(0), line.length, "floor",
                                  f"{name} reaches {deep:g} into {s.lower} and spans {r0:g}-{r1:g} along {line.name}; "
                                  f"{s.lower} gives {room:g} and the seam {t0:g}-{t1:g}"))
    return out


def drop_wrong(rooms: list[Room], lines: list[Line], stairs: tuple[Stair, ...] = ()) -> list[Diagnostic]:
    out = []
    by_key = {r.key: r for r in rooms}
    for r in rooms:
        if r.drop < 0 or r.drop >= P.STOREY or r.drop % P.RISER:
            out.append(Diagnostic("drop_off_the_risers", r.key, r.x0, r.x1, "floor",
                                  f"{r.key} drops {float(r.drop):g}; a drop is a whole number of {float(P.RISER):g} "
                                  f"risers, at least 0 and under a storey ({float(P.STOREY):g})"))
        under = [o.key for o in rooms if o.storey + o.levels == r.storey and o.x0 < r.x1 and r.x0 < o.x1
                 and o.z0 < r.z1 and r.z0 < o.z1]
        if r.drop and under:
            out.append(Diagnostic("drop_over_a_room", r.key, r.x0, r.x1, "floor",
                                  f"{r.key} drops {float(r.drop):g} into the ceiling of {', '.join(under)}"))
    joined: dict[str, set[str]] = {r.key: {r.key} for r in rooms}
    stair_pairs = {frozenset((s.upper, s.lower)) for s in stairs}

    def join(a: str, c: str) -> None:
        group = joined[a] | joined[c]
        for k in group:
            joined[k] = group

    for line in lines:
        keys = [k for k in line.rooms if k in by_key]
        if line.kind == "exterior" or len(keys) < 2 or not (line.kind in ("door", "secret", "open") or line.apertures):
            continue
        rise = _seam_rise(line, by_key)
        if rise <= P.STEPS_DROP or frozenset(keys) in stair_pairs:
            join(*keys)
        elif not hall_seam(line, rooms):
            out.append(Diagnostic("drop_without_a_stair", line.name, P.q(0), line.length, "floor",
                                  f"{' and '.join(keys)} differ by {float(rise):g}; steps cross at most "
                                  f"{float(P.STEPS_DROP):g}, a deeper seam needs a stair or a terrace edge"))
    for hall, storey, members in hall_blocks(rooms):
        if len(members) > 1 and members[0].hall and not {r.key for r in members} <= joined[members[0].key]:
            out.append(Diagnostic("drop_without_a_stair", hall, P.q(0), P.q(0), "floor",
                                  f"{hall} falls in terraces deeper than {float(P.STEPS_DROP):g} with no stair joining "
                                  f"{', '.join(sorted(r.key for r in members if r.key not in joined[members[0].key]))} "
                                  f"to {members[0].key}"))
    return out + stair_wrong(rooms, lines, stairs)


def hall_wrong(rooms: list[Room], shared: list[Shared]) -> list[Diagnostic]:
    out = []
    for r in rooms:
        for o in rooms:
            if o is not r and r.storey < o.storey < r.storey + r.levels and o.x0 < r.x1 and r.x0 < o.x1 and o.z0 < r.z1 and r.z0 < o.z1:
                out.append(Diagnostic("room_inside_a_tall_room", o.key, o.x0, o.x1, "hall",
                                      f"{o.key} stands inside the height of {r.key}, {r.levels} storeys tall"))
    for r in rooms:
        if not 1 <= r.levels <= MAX_LEVELS:
            out.append(Diagnostic("room_levels_out_of_range", r.key, r.x0, r.x1, "hall",
                                  f"{r.key} is {r.levels} storeys tall; a room is 1 to {MAX_LEVELS}"))
        if r.columns and r.columns not in P.COLUMNS:
            out.append(Diagnostic("unknown_column_kind", r.key, r.x0, r.x1, "hall", f"{r.key} asks for column kind {r.columns}"))
        if r.vault and (r.vault not in P.VAULTS or not r.hall):
            out.append(Diagnostic("unknown_vault_kind", r.key, r.x0, r.x1, "hall",
                                  f"{r.key} asks for vault {r.vault}; a hall takes one of {', '.join(P.VAULTS)}"))
    for r in rooms:
        for o in rooms:
            beside = (o.x0 <= r.x1 and r.x0 <= o.x1 and o.z0 <= r.z1 and r.z0 <= o.z1
                      and not (o.x0 < r.x1 and r.x0 < o.x1 and o.z0 < r.z1 and r.z0 < o.z1))
            if o is not r and beside and r.storey < o.storey < r.storey + r.levels:
                out.append(Diagnostic("room_beside_a_tall_room", o.key, o.x0, o.x1, "hall",
                                      f"{o.key} stands beside the height of {r.key}; their wall would have two owners"))
    levels = {r.key: r for r in rooms}
    for w in shared:
        a, c = levels.get(w.a), levels.get(w.b)
        if w.kind == "open" and a is not None and c is not None and a.levels != c.levels:
            out.append(Diagnostic("open_side_between_heights", f"{w.a}|{w.b}", a.x0, a.x1, "hall",
                                  f"{w.a} and {w.b} differ in height; an open side between them would open to the taller"))
    for key, storey, members in hall_blocks(rooms):
        x0, z0, x1, z1 = hall_rect(members)
        covered = [m for m in members if _over_it(m, rooms)]
        if covered and len(covered) < len(members):
            out.append(Diagnostic("room_over_part_of_a_hall", key, x0, x1, "hall",
                                  f"rooms stand over part of hall {key}; its lid would cover only the rest"))
        if len({m.levels for m in members}) > 1:
            out.append(Diagnostic("hall_of_mixed_heights", key, x0, x1, "hall", f"the rooms of hall {key} differ in height"))
        if len({m.columns for m in members}) > 1:
            out.append(Diagnostic("hall_of_mixed_columns", key, x0, x1, "hall", f"the rooms of hall {key} ask for different columns"))
        if len({m.vault for m in members}) > 1:
            out.append(Diagnostic("hall_of_mixed_vaults", key, x0, x1, "hall", f"the rooms of hall {key} ask for different vaults"))
        if sum((r.x1 - r.x0) * (r.z1 - r.z0) for r in members) != (x1 - x0) * (z1 - z0):
            out.append(Diagnostic("hall_not_a_rectangle", key, x0, x1, "hall", f"the rooms of hall {key} do not fill a rectangle"))
    return out


def floor_slab(storey: int, over_room: bool) -> tuple[float, float]:
    base = storey * float(P.LEVEL)
    if storey == 0 and not over_room:
        return base - float(P.FLOOR_DEPTH), base
    return base - float(P.JOIST_ZONE), base


def _over(rect: tuple[float, float, float, float], below: list[tuple[float, float, float, float]]
          ) -> list[tuple[tuple[float, float, float, float], bool]]:
    inside = [(max(rect[0], b[0]), max(rect[1], b[1]), min(rect[2], b[2]), min(rect[3], b[3])) for b in below]
    inside = [r for r in inside if r[2] - r[0] > 1e-6 and r[3] - r[1] > 1e-6]
    return [(r, False) for r in C.rect_minus(rect, inside)] + [(r, True) for r in inside]


TABLE = (2.0, 0.8, 1.2)
TABLE_MARGIN = 0.5


def _centre(members: list[Room]) -> tuple[float, float]:
    x0, z0, x1, z1 = (float(v) for v in hall_rect(members))
    return (x0 + x1) / 2, (z0 + z1) / 2


def table_along(rect: tuple[float, float, float, float]) -> tuple[float, float, float]:
    x0, z0, x1, z1 = rect
    return TABLE if x1 - x0 >= z1 - z0 else (TABLE[2], TABLE[1], TABLE[0])


def furnished_width(family: str) -> Fraction:
    return 2 * P.MEASURES[family].corner + P.q(TABLE[2]) + 2 * P.q(TABLE_MARGIN)


def _free_spot(rect: tuple[float, float, float, float], taken: list[tuple[float, float, float, float]], corner: float,
               margin: float = TABLE_MARGIN) -> tuple[float, float] | None:
    x0, z0, x1, z1 = rect
    size = table_along(rect)
    hx, hz = size[0] / 2 + margin, size[2] / 2 + margin
    inner = (x0 + corner + hx, z0 + corner + hz, x1 - corner - hx, z1 - corner - hz)
    if inner[0] > inner[2] or inner[1] > inner[3]:
        return None
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    xs = [inner[0] + 0.5 * i for i in range(int((inner[2] - inner[0]) / 0.5) + 1)]
    zs = [inner[1] + 0.5 * i for i in range(int((inner[3] - inner[1]) / 0.5) + 1)]
    spots = sorted(((x, z) for x in xs + [cx] for z in zs + [cz] if inner[0] <= x <= inner[2] and inner[1] <= z <= inner[3]),
                   key=lambda p: (round(math.hypot(p[0] - cx, p[1] - cz), 6), p))
    for x, z in spots:
        if not any(x - hx < t[2] and t[0] < x + hx and z - hz < t[3] and t[1] < z + hz for t in taken):
            return x, z
    return None


def _floors(b: Builder, rooms: list[Room], wells: dict[int, list[tuple[float, float, float, float]]],
            taken: dict[int, list[tuple[float, float, float, float]]]) -> None:
    for key, storey, members in hall_blocks(rooms):
        below = [tuple(float(v) for v in (r.x0, r.z0, r.x1, r.z1)) for r in rooms if r.storey == storey - 1]
        rule = "finished floor over the hall" if len(members) > 1 else "finished floor over the room"
        if storey != 0:
            rule = "real upper floor"
        risers = _risers(b, storey)
        level = len({m.drop for m in members}) == 1
        parts = [(hall_rect(members), members[0])] if level else [((m.x0, m.z0, m.x1, m.z1), m) for m in members]
        pieces = []
        for rect, m in parts:
            for part in C.rect_minus(tuple(float(v) for v in rect), wells.get(storey, [])):
                for r, over in _over(part, below):
                    y0, y1 = floor_slab(storey, over)
                    y0, y1 = y0 - y1 + b.floor(m.key), b.floor(m.key)
                    holes = [h for low, high, h in risers if low < y1 - GRID and high > y0 + GRID]
                    pieces += [(cut, y0, y1, key if level else m.key) for cut in C.rect_minus(r, holes)]
        for i, ((x0, z0, x1, z1), y0, y1, owner) in enumerate(pieces):
            name = f"floor/{key}" if len(pieces) == 1 else f"floor/{key}/{i}"
            b.add(name, b.kit.floor, "box", "solid", "floor", {"rule": rule, "room": owner},
                  ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), storey=storey)
    for key, storey, members in hall_blocks(rooms):
        if len(members) > 1:
            continue
        rect = tuple(float(v) for v in hall_rect(members))
        spot = _free_spot(rect, taken.get(storey, []) + wells.get(storey, []), float(b.m.corner))
        if spot is None:
            b.markers.append({"key": f"furnishing/{key}", "kind": "no_free_floor", "at": b.world(*_xyz(_centre(members), 0.0))})
            continue
        b.add(f"furnishing/{key}", "furnishing", "box", "furnishing", "props",
              {"rule": "one table per room along its long side, on free floor nearest the middle", "room": key},
              (spot[0], b.floor(members[0].key) + TABLE[1] / 2, spot[1]), table_along(rect), storey=storey)
    for r in rooms:
        w, d = float(r.x1 - r.x0), float(r.z1 - r.z0)
        cx, cz = float(r.x0) + w / 2, float(r.z0) + d / 2
        base = r.storey * float(P.LEVEL)
        if r.decorative:
            y0, y1 = floor_slab(r.storey, True)
            b.add(f"ceiling/{r.key}", "ceiling", "box", "solid", "floor",
                  {"rule": "ceiling closes the room below a decorative storey", "room": r.key},
                  (cx, (y0 + y1) / 2, cz), (w, y1 - y0, d), storey=r.storey - 1, group="lid")
        b.markers.append({"key": f"footprint/{r.key}", "kind": "outline",
                          "at": [b.world(float(x), base, float(z)) for x, z in ((r.x0, r.z0), (r.x1, r.z0), (r.x1, r.z1), (r.x0, r.z1))]})


def _climbs(b: Builder, rooms: list[Room]) -> tuple[list[dict], dict[int, list], dict[int, list]]:
    by_key = {r.key: r for r in rooms}
    rows, wells, taken = [], {}, {}
    for c in b.fixture.climbs:
        low, high = by_key[c.low], by_key[c.high]
        base = b.floor(low.key)
        height = b.floor(high.key) - base
        found = C.shape(c, base, height, b.floor(high.key) - float(P.JOIST_ZONE))
        key = f"climb/{c.low}-{c.high}"
        part = {"tread": b.kit.tread, "rung": "ladder_rung", "rail": "ladder_rail"}
        for piece in found.pieces:
            x0, z0, x1, z1 = C.plan_rect(c, piece.along, piece.across)
            taken.setdefault(low.storey, []).append((x0, z0, x1, z1))
            b.add(f"{key}/{piece.key}", part[piece.part], "box", "solid", "climb", {"rule": f"{c.kind} from {c.low} to {c.high}"},
                  ((x0 + x1) / 2, (piece.y[0] + piece.y[1]) / 2, (z0 + z1) / 2), (x1 - x0, piece.y[1] - piece.y[0], z1 - z0),
                  storey=low.storey, group=key)
        if found.hatch is not None:
            x0, z0, x1, z1 = C.plan_rect(c, *found.hatch)
            top = base + height
            b.add(f"{key}/hatch", "hatch", "box", "furnishing", "climb", {"rule": "the hatch stands open behind its well"},
                  ((x0 + x1) / 2, top + 0.7, (z0 + z1) / 2), (x1 - x0, 1.4, z1 - z0), storey=high.storey, group=key)
        wells.setdefault(high.storey, []).extend(found.wells)
        rows.append({"key": key, "kind": c.kind, "low": c.low, "high": c.high, "base": base, "top": base + height,
                     "rise": round(found.rise, ROUND), "wells": [[round(v, ROUND) for v in w] for w in found.wells],
                     "arrive": [round(v, ROUND) for v in C.to_plan(c, *found.arrive)],
                     "pieces": [f"{key}/{p.key}" for p in found.pieces if p.part == "tread"]})
    return rows, wells, taken


def _risers(b: Builder, storey: int | None = None) -> list[tuple[float, float, tuple[float, float, float, float]]]:
    from tools.house_lab import checks
    out = []
    for p in b.placements:
        if p["layer"] != "walls" or p["role"] not in checks.SOLID_ROLES or storey not in (None, p["storey"]):
            continue
        box = checks.aabb(dict(p, origin=p["local"]["origin"], yaw=p["local"]["yaw"]))
        if box is not None:
            out.append((round(box[0][1], ROUND), round(box[1][1], ROUND),
                        tuple(round(v, ROUND) for v in (box[0][0], box[0][2], box[1][0], box[1][2]))))
    return out


def _lid(b: Builder, key: str, part: str, source: dict, rect, y0: float, y1: float, storey: int, risers: list) -> None:
    holes = [r for low, top, r in risers if low < y1 - GRID and top > y0 + GRID]
    pieces = C.rect_minus(rect, holes)
    for i, (x0, z0, x1, z1) in enumerate(pieces):
        b.add(key if len(pieces) == 1 else f"{key}/{i}", part, "box", "solid", "ceiling", source,
              ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), storey=storey, group="lid")


def _over_it(r: Room, rooms: list[Room]) -> list[Room]:
    return [o for o in rooms if o.storey == r.storey + r.levels and o.x0 < r.x1 and r.x0 < o.x1 and o.z0 < r.z1 and r.z0 < o.z1]


def _ceilings(b: Builder, rooms: list[Room], risers: list, colonnades: dict | None = None) -> None:
    rib, step, thick = float(b.m.column) * 2, 0.8, 0.8
    slab = float(P.JOIST_ZONE)
    for key, storey, members in hall_blocks(rooms):
        if any(_over_it(m, rooms) for m in members):
            continue
        x0, z0, x1, z1 = (float(v) for v in hall_rect(members))
        base = storey * float(P.LEVEL) + b.clear_top([r.key for r in members])
        source = {"rule": "one ceiling over the hall", "room": key}
        row = (colonnades or {}).get((key, storey))
        if len(members) == 1 and row is None:
            _lid(b, f"ceiling/{key}", "slab_ceiling", dict(source, rule="flat ceiling over the chamber"), (x0, z0, x1, z1),
                 base, base + slab, storey, risers)
            continue
        axis = row["axis"] if row else "x"
        u0, v0, u1, v1 = (x0, z0, x1, z1) if axis == "x" else (z0, x0, z1, x1)

        def rect(a0: float, c0: float, a1: float, c1: float) -> tuple[float, float, float, float]:
            return (a0, c0, a1, c1) if axis == "x" else (c0, a0, c1, a1)

        if row:
            lines, rule = [u0] + row["stations"] + [u1], "stone rib over the colonnade's columns"
        else:
            lines, rule = sorted({float(v) for r in members for v in (r.x0, r.x1)}), "stone rib on the bay line"
        spans = []
        for line in lines:
            lo, hi = max(line - rib / 2, u0), min(line + rib / 2, u1)
            spans.append((lo, hi))
            _lid(b, f"ceiling/{key}/rib-{line:g}", "vault_rib", dict(source, rule=rule), rect(lo, v0, hi, v1), base,
                 base + thick + step, storey, risers)
        vault = members[0].vault or "barrel"
        cross = sorted({float(v) for r in members for v in ((r.z0, r.z1) if axis == "x" else (r.x0, r.x1))})
        cross = [v0] + row["rows"] + [v1] if row else cross
        for i, ((_, lo), (hi, _)) in enumerate(zip(spans, spans[1:])):
            for name, part, (a, c), y0, rule in _vault_bay(vault, v0, v1, row["rows"] if row else [], cross, rib, step):
                _lid(b, f"ceiling/{key}/bay-{i}/{name}", part, dict(source, rule=rule), rect(lo, a, hi, c), base + y0,
                     base + y0 + thick + (step if part == "vault_rib" else 0.0), storey, risers)
            for name, part, (a, c), (e, f), y0 in _web(vault, lo, hi, cross, rib, step):
                _lid(b, f"ceiling/{key}/bay-{i}/{name}", part, dict(source, rule="cross vault web over one bay"),
                     rect(a, e, c, f), base + y0, base + y0 + thick, storey, risers)


CORBEL_COURSES, CORBEL_RISE = 4, 0.6


def _vault_bay(vault: str, v0: float, v1: float, rows: list[float], cross: list[float], rib: float,
               step: float) -> list[tuple[str, str, tuple[float, float], float, str]]:
    if vault == "barrel":
        quarter = (v1 - v0) / 4
        return [(name, "vault_block", (a, c), y0, "vault block between ribs")
                for name, a, c, y0 in (("north", v0, v0 + quarter, 0.0), ("crown", v0 + quarter, v1 - quarter, step),
                                       ("south", v1 - quarter, v1, 0.0))]
    if vault == "corbel":
        n0, n1 = (rows[0], rows[-1]) if rows else (v0, v1)
        out = [(name, "vault_block", (a, c), 0.0, "flat stone over the aisle beside the corbelled nave")
               for name, a, c in (("aisle-near", v0, n0), ("aisle-far", n1, v1)) if c - a > 1e-6]
        width = (n1 - n0) / (2 * CORBEL_COURSES + 1)
        return out + [(f"course-{k}", "corbel_course", (n0 + k * width, n0 + (k + 1) * width),
                       min(k, 2 * CORBEL_COURSES - k) * CORBEL_RISE, "corbel course stepping in over the nave")
                      for k in range(2 * CORBEL_COURSES + 1)]
    return [(f"rib-{v:g}", "vault_rib", (v - rib / 2, v + rib / 2), 0.0, "stone rib along the row between bays")
            for v in cross[1:-1]]


def _web(vault: str, lo: float, hi: float, cross: list[float], rib: float,
         step: float) -> list[tuple[str, str, tuple[float, float], tuple[float, float], float]]:
    if vault != "cross":
        return []
    out = []
    for j, (a, c) in enumerate(zip(cross, cross[1:])):
        e = a + (rib / 2 if j else 0.0)
        f = c - (rib / 2 if j < len(cross) - 2 else 0.0)
        us = [lo + (hi - lo) * k / 3 for k in range(4)]
        vs = [e + (f - e) * k / 3 for k in range(4)]
        for m in range(3):
            for n in range(3):
                rise = (m == 1) + (n == 1)
                out.append((f"web-{j}/{m}{n}", "vault_web", (us[m], us[m + 1]), (vs[n], vs[n + 1]), rise * step))
    return out


PILASTER_DEPTH = 0.5


def least_colonnade_spacing(family: str) -> float:
    return float(P.MEASURES[family].column) * 4


def colonnade_frames(fixture: Fixture, rooms: list[Room]) -> tuple[list[dict], list[Diagnostic]]:
    blocks = {key: (storey, members) for key, storey, members in hall_blocks(rooms)}
    width = float(P.MEASURES[fixture.family].column) * 2
    least = least_colonnade_spacing(fixture.family)
    frames, wrong = [], []
    for c in fixture.colonnades:
        if c.hall not in blocks:
            wrong.append(Diagnostic("colonnade_of_no_hall", c.hall, P.q(0), P.q(0), "hall", f"no hall {c.hall} to hold a colonnade"))
            continue
        storey, members = blocks[c.hall]
        part = P.KITS[fixture.family].posts.get("cross")
        chosen = {m.columns for m in members} - {""}
        shape = P.COLUMNS.get(next(iter(chosen))) if len(chosen) == 1 else part
        if fixture.setting != "rock" or part != P.COLUMNS["square"]:
            wrong.append(Diagnostic("colonnade_without_columns", c.hall, P.q(0), P.q(0), "hall",
                                    f"a colonnade stands only in a rock hall of a kit with columns, not {fixture.family} "
                                    f"in {fixture.setting or 'the open'}"))
            continue
        x0, z0, x1, z1 = (float(v) for v in hall_rect(members))
        axis = "x" if x1 - x0 >= z1 - z0 else "z"
        u0, v0, u1, v1 = (x0, z0, x1, z1) if axis == "x" else (z0, x0, z1, x1)
        spacing, inset = float(c.spacing), float(c.inset)
        if spacing < least:
            wrong.append(Diagnostic("colonnade_too_dense", c.hall, c.spacing, c.spacing, "hall",
                                    f"columns {spacing:g} apart leave no vault between their ribs; at least {least:g}"))
            continue
        if c.rows < 2:
            wrong.append(Diagnostic("colonnade_of_one_row", c.hall, c.inset, c.inset, "hall",
                                    f"a colonnade stands in two rows or more, not {c.rows}"))
            continue
        if inset < float(P.WALL_DEPTH) + width or (v1 - v0 - 2 * inset) / (c.rows - 1) < width * 2:
            wrong.append(Diagnostic("colonnade_inset_out_of_hall", c.hall, c.inset, c.inset, "hall",
                                    f"{c.rows} rows {inset:g} in from the side walls leave no aisle or no nave in a hall "
                                    f"{v1 - v0:g} wide"))
            continue
        n = int((hall_rect(members)[2 if axis == "x" else 3] - hall_rect(members)[0 if axis == "x" else 1]) // c.spacing)
        edge = (u1 - u0 - n * spacing) / 2
        stations = [round(u0 + edge + k * spacing, ROUND) for k in range(1, n)]
        if not stations:
            wrong.append(Diagnostic("colonnade_too_short", c.hall, c.spacing, c.spacing, "hall",
                                    f"a hall {u1 - u0:g} long holds no column {spacing:g} apart"))
            continue
        frames.append({"hall": c.hall, "storey": storey, "axis": axis, "rect": [x0, z0, x1, z1], "part": shape,
                       "rows": [v0 + inset + (v1 - v0 - 2 * inset) * k / (c.rows - 1) for k in range(c.rows)],
                       "stations": stations, "spacing": spacing, "inset": inset, "members": [m.key for m in members]})
    return frames, wrong


def _face_at(lines: list[Line], storey: int, axis_point: tuple[float, float], inward: tuple[float, float]) -> float | None:
    px, pz = axis_point
    best = None
    for line in lines:
        if line.storey != storey or line.kind == "open":
            continue
        sx, sz, ex, ez = (float(v) for v in (*line.start, *line.end))
        if not (min(sx, ex) - GRID <= px <= max(sx, ex) + GRID and min(sz, ez) - GRID <= pz <= max(sz, ez) + GRID):
            continue
        a = math.radians(line.yaw)
        nx, nz = round(math.sin(a), 12), round(math.cos(a), 12)
        along = px * inward[0] + pz * inward[1]
        for z in (0.0, -float(P.WALL_DEPTH)):
            face = along + (nx * inward[0] + nz * inward[1]) * z
            best = face if best is None else max(best, face)
    return best


def _colonnades(b: Builder, frames: list[dict], lines: list[Line], ways: list) -> list[dict]:
    from tools.house_lab import checks
    width = float(b.m.column) * 2
    taken = checks.standing(b.placements)
    rows = []
    for f in frames:
        axis, storey = f["axis"], f["storey"]
        x0, z0, x1, z1 = f["rect"]
        u0, v0, u1, v1 = (x0, z0, x1, z1) if axis == "x" else (z0, x0, z1, x1)
        ceiling = b.ceiling(f["members"], storey)
        base = b.floor_under(f["members"], storey)
        top = ceiling - base

        def xz(u: float, v: float) -> tuple[float, float]:
            return (u, v) if axis == "x" else (v, u)

        def wall_box(u: float, v: float, sign_u: float, sign_v: float, along_u: bool) -> tuple | None:
            direction = xz(sign_u, sign_v)
            face = _face_at(lines, storey, xz(u, v), direction)
            if face is None:
                return None
            if along_u:
                v_lo, v_hi = sorted((face * sign_v, (face + PILASTER_DEPTH) * sign_v))
                bx0, bz0 = xz(u - width / 2, v_lo)
                bx1, bz1 = xz(u + width / 2, v_hi)
            else:
                u_lo, u_hi = sorted((face * sign_u, (face + PILASTER_DEPTH) * sign_u))
                bx0, bz0 = xz(u_lo, v - width / 2)
                bx1, bz1 = xz(u_hi, v + width / 2)
            return (min(bx0, bx1), min(bz0, bz1), max(bx0, bx1), max(bz0, bz1))

        def probe(box) -> list | None:
            return None if box is None else [[box[0], base + GRID, box[1]], [box[2], base + top - GRID, box[3]]]

        def column_box(u: float, v: float) -> tuple:
            cx, cz = xz(u, v)
            return (cx - width / 2, cz - width / 2, cx + width / 2, cz + width / 2)

        def drop(kind: str, at: float, pieces: list, extra: dict) -> bool:
            met, rows_of = [], []
            for name, point, box in pieces:
                hits = [checks.NO_WALL] if box is None else checks.meets(probe(box), taken, ways)
                met.extend(h for h in hits if h not in met)
                centre = point if box is None else ((box[0] + box[2]) / 2, (box[1] + box[3]) / 2)
                rows_of.append({"piece": name, "point": list(centre), "box": probe(box)})
            if met:
                dropped.append(dict(extra, kind=kind, at=at, met=met, pieces=rows_of, reason=f"meets {', '.join(met)}"))
            return bool(met)

        stations, dropped, keys = [], [], []
        sides = ["near"] + [f"row-{k}" for k in range(1, len(f["rows"]) - 1)] + ["far"]
        for i, u in enumerate(f["stations"]):
            pieces = [("column", side, xz(u, v), column_box(u, v)) for side, v in zip(sides, f["rows"])]
            pieces += [("pilaster", "near", xz(u, v0), wall_box(u, v0, 0.0, 1.0, True)),
                       ("pilaster", "far", xz(u, v1), wall_box(u, v1, 0.0, -1.0, True))]
            if drop("station", u, [(f"{kind} {side}", point, box) for kind, side, point, box in pieces], {}):
                continue
            stations.append(u)
            for kind, side, _, box in pieces:
                key = f"{'post/colonnade' if kind == 'column' else 'pilaster'}/{f['hall']}/{i}-{side}"
                keys.append(key)
                _colonnade_piece(b, key, kind, f, box, ceiling, u, side)
        for side, v in zip(sides, f["rows"]):
            for end, u, sign in (("start", u0, 1.0), ("end", u1, -1.0)):
                box = wall_box(u, v, sign, 0.0, False)
                if drop("end", v, [(f"{end} wall pilaster of the {side} row", xz(u, v), box)], {"wall": u}):
                    continue
                key = f"pilaster/{f['hall']}/{end}-{side}"
                keys.append(key)
                _colonnade_piece(b, key, "pilaster", f, box, ceiling, v, side)
        rows.append({"hall": f["hall"], "storey": storey, "axis": axis, "rows": f["rows"], "stations": stations,
                     "spacing": f["spacing"], "inset": f["inset"], "part": f["part"], "dropped": dropped, "keys": sorted(keys)})
    return rows


def _ways(run_rows: list[dict], door_rows: list[dict], rooms: list[Room]) -> list:
    from tools.house_lab import checks
    return checks.ways({"runs": run_rows, "doors": door_rows, "rooms": [{"key": r.key} for r in rooms]})


def _colonnade_piece(b: Builder, key: str, kind: str, f: dict, box: tuple, ceiling: float, at: float, side: str) -> None:
    base = b.floor_at(f["members"], f["storey"], (box[0] + box[2]) / 2, (box[1] + box[3]) / 2)
    top = ceiling - base
    source = {"hall": f["hall"], "part": f["part"] if kind == "column" else "pilaster", "at": at, "row": side,
              "rule": f"the colonnade of {f['hall']}, {f['spacing']:g} apart, {f['inset']:g} in from the walls"}
    x0, z0, x1, z1 = box
    if kind == "column":
        source["column"] = key[len("post/"):]
        source["colonnade"] = f["hall"]
        if f["part"] in COLUMN_SHAPES:
            _column(b, key, f["part"], f["storey"], source, box, base, top)
            return
        b.add(key, f["part"], "box", "solid", "walls", source, ((x0 + x1) / 2, base + top / 2, (z0 + z1) / 2),
              (x1 - x0, top, z1 - z0), storey=f["storey"])
        return
    b.add(key, "pilaster", "box", "solid", "walls", source, ((x0 + x1) / 2, base + top / 2, (z0 + z1) / 2), (x1 - x0, top, z1 - z0),
          storey=f["storey"])


BATTLEMENTS = "battlements"


def top_rooms(rooms: list[Room]) -> set[str]:
    return {r.key for r in rooms if not _over_it(r, rooms)}


def battlement_wrong(fixture: Fixture, rooms: list[Room], table: dict) -> list[Diagnostic]:
    out = []
    if fixture.roof != BATTLEMENTS and (fixture.towers or fixture.round_towers):
        out.append(Diagnostic("towers_without_battlements", fixture.key, P.q(0), P.q(0), "roof",
                              "towers and round towers stand only on a battlemented building"))
    tops = top_rooms(rooms)
    out += [Diagnostic("tower_not_a_top_room", key, P.q(0), P.q(0), "roof", f"tower {key} is not a top room of this building")
            for key in fixture.towers if key not in tops]
    corners = {v.at for v in table.values() if v.storey == 0 and v.kind == "outside" and "" in v.rooms}
    out += [Diagnostic("round_tower_off_a_corner", f"{float(x):g},{float(z):g}", x, x, "roof",
                       f"the round tower at {float(x):g},{float(z):g} stands on no outer corner")
            for x, z in fixture.round_towers if (x, z) not in corners]
    return out


def _battlements(b: Builder, rooms: list[Room], lines: list[Line], table: dict, door_rows: list[dict]) -> None:
    by_key = {r.key: r for r in rooms}
    tops = top_rooms(rooms)
    slab, depth = float(P.JOIST_ZONE), float(P.WALL_DEPTH)
    breast, merlon, crenel, high = (float(v) for v in (P.BREAST, P.MERLON, P.CRENEL, P.MERLON_HIGH))

    def walk_top(keys) -> float:
        tall = max((by_key[k] for k in keys if k), key=lambda r: r.levels)
        return tall.storey * float(P.LEVEL) + b.clear_top([tall.key]) + slab

    for v in sorted(table.values(), key=lambda v: v.key):
        keys = [k for k in v.rooms if k]
        if v.box is None or "" not in v.rooms or not keys:
            continue
        tall = max((by_key[k] for k in keys), key=lambda r: r.levels)
        if tall.key not in tops:
            continue
        x0, z0, x1, z1 = (float(c) for c in v.box)
        y0, y1 = v.storey * float(P.LEVEL) + b.clear_top(keys), walk_top(keys) + breast + high
        b.add(f"battlement/{v.key}", "merlon", "box", "solid", "walls", {"rule": "corner merlon over the post", "vertex": v.key},
              ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), storey=v.storey)
    for line in lines:
        keys = [k for k in line.rooms if k]
        if not keys:
            continue
        tall = max((by_key[k] for k in keys), key=lambda r: r.levels)
        lower = [by_key[k] for k in keys if by_key[k].levels < tall.levels]
        if tall.key not in tops or not (line.kind == "exterior" or lower):
            continue
        t0, t1 = float(line.ends[0].margin), float(line.length - line.ends[1].margin)
        y = walk_top(keys)
        source = {"rule": "parapet: the top edge's wall carried up", "run": line.name, "room": tall.key}
        b.box_on_run(line, f"battlement/{line.name}/parapet", "parapet", "solid", "walls", source, t0, t1, -depth, 0.0,
                     line.storey * float(P.LEVEL) + b.clear_top(line.rooms), y + breast, storey=line.storey)
        count = max(1, int((t1 - t0 + crenel) // (merlon + crenel)))
        gap = (t1 - t0 - count * merlon) / (count + 1)
        for i in range(count):
            a = t0 + gap + i * (merlon + gap)
            b.box_on_run(line, f"battlement/{line.name}/merlon-{i}", "merlon", "solid", "walls", dict(source, rule="merlon"),
                         a, a + merlon, -depth, 0.0, y + breast, y + breast + high, storey=line.storey)
    by_line = {line.name: line for line in lines}
    for row in door_rows:
        if row["part"] != "gate_arch":
            continue
        line = by_line[row["run"]]
        mid = sum(row["clear"]) / 2
        x, z = b.run_point(line, mid, 0.0)
        b.sockets.append({"key": f"gate/{row['key']}/portcullis", "purpose": "portcullis (model)", "door": row["key"],
                          "at": b.world(x, row["base"] + row["head"], z), "size": [row["clear"][1] - row["clear"][0], row["head"]],
                          "yaw": (line.yaw + b.heading) % 360})
        keys = [k for k in line.rooms if k]
        if any(k in tops for k in keys):
            b.sockets.append({"key": f"gate/{row['key']}/machicolation", "purpose": "machicolation over the gate (model)",
                              "door": row["key"], "at": b.world(x, walk_top(keys) + breast, z),
                              "size": [row["clear"][1] - row["clear"][0] + 2 * merlon, depth], "yaw": (line.yaw + b.heading) % 360})
    risers = _risers(b)
    for key, storey, members in hall_blocks(rooms):
        if any(m.key not in tops for m in members):
            continue
        x0, z0, x1, z1 = (float(v) for v in hall_rect(members))
        base = storey * float(P.LEVEL) + b.clear_top([m.key for m in members])
        _lid(b, f"walk/{key}", "roof_walk", {"rule": "flat walk over the top room", "room": key}, (x0, z0, x1, z1),
             base, base + slab, storey, risers)
        if key in b.fixture.towers or any(m.key in b.fixture.towers for m in members):
            b.sockets.append({"key": f"tower/{key}/cap", "purpose": "tower cap (model)", "at": b.world((x0 + x1) / 2, base + slab, (z0 + z1) / 2),
                              "size": [x1 - x0, z1 - z0], "yaw": b.heading % 360})
    for x, z in b.fixture.round_towers:
        b.sockets.append({"key": f"tower/round-{float(x):g},{float(z):g}", "purpose": "round corner tower (model)",
                          "at": b.world(float(x), 0.0, float(z)), "size": [float(P.CELL) / 2, float(P.CELL) / 2], "yaw": b.heading % 360})


def _band(b: Builder, line: Line, a: float, c: float) -> tuple[float, float, float, float]:
    pts = [b.run_point(line, t, z) for t in (a, c) for z in (-float(P.WALL_DEPTH), 0.0)]
    return (round(min(p[0] for p in pts), 6), round(min(p[1] for p in pts), 6),
            round(max(p[0] for p in pts), 6), round(max(p[1] for p in pts), 6))


def footing_depth(floor: float, ground: float) -> float:
    return floor - float(P.FLOOR_DEPTH) - ground


def _footing(b: Builder, lines: list[Line], fits: dict, floor: float) -> None:
    slope = float(b.fixture.slope)
    course = float(P.COURSE)
    covered = [_band(b, l, 0.0, float(l.length)) for l in lines if l.kind == "exterior" and l.storey < 0]
    for line in lines:
        if line.kind != "exterior" or line.storey != 0:
            continue
        length = float(line.length)
        top = b.floor_under(line.rooms, 0) - float(P.FLOOR_DEPTH)
        joints = sorted({0.0, length} | {float(s.start) for s in fits[line.name].segments if 0.0 < float(s.start) < length})
        for a, c in zip(joints, joints[1:]):
            band = _band(b, line, a, c)
            lower: dict = {}
            for low, _, r in _risers(b, 0):
                if low < top - GRID:
                    lower[r] = min(low, lower.get(r, low))
            pieces = [(r, top) for r in C.rect_minus(band, covered + list(lower))]
            for r, low in lower.items():
                clip = (max(band[0], r[0]), max(band[1], r[1]), min(band[2], r[2]), min(band[3], r[3]))
                if clip[0] < clip[2] - GRID and clip[1] < clip[3] - GRID:
                    pieces += [(cut, low) for cut in C.rect_minus(clip, covered)]
            for i, ((x0, z0, x1, z1), roof) in enumerate(pieces):
                ground = min(slope * x0, slope * x1)
                need = floor + roof - ground
                if need <= 1e-9:
                    continue
                bottom = roof - course * math.ceil(need / course - 1e-9)
                b.add(f"{line.name}/footing-{a:g}" + (f"/{i}" if i else ""), "footing", "box", "solid", "floor",
                      {"rule": "stepped footing to the ground", "run": line.name, "ground": round(ground, 4)},
                      ((x0 + x1) / 2, (bottom + roof) / 2, (z0 + z1) / 2), (x1 - x0, roof - bottom, z1 - z0))
            covered.append(band)


def _steps(b: Builder, door_line: Line, row: dict, floor: float, proj: float) -> None:
    slope = float(b.fixture.slope)
    c0, c1 = row["clear"]
    x, _ = b.run_point(door_line, (c0 + c1) / 2, proj + 1.0)
    sole = row["base"]
    drop = floor + sole - slope * x
    if drop <= 0.3:
        return
    n = math.ceil(drop / float(P.RISER) - 1e-9)
    rise = drop / n
    tread = float(P.TREAD)
    for i in range(1, n + 1):
        z0 = proj + 0.8 + (i - 1) * tread
        b.box_on_run(door_line, f"{row['key']}/step-{i}", "step", "solid", "floor",
                     {"rule": "steps from the level threshold to the ground", "door": row["key"]},
                     c0 - 0.2, c1 + 0.2, z0, z0 + tread, sole - drop - 0.3, sole - i * rise)


def _side_runs(lines: dict, side: str) -> list:
    runs = [r for n, r in lines.items() if r.kind == "exterior" and r.storey == 0 and (n == side or n.startswith(f"{side}-"))]
    return sorted(runs, key=lambda r: (r.start[0], r.start[1]))


def _on_side(lines: dict, side: str, t: float):
    runs = _side_runs(lines, side)
    ends = {r.end for r in runs}
    origin = next((r for r in runs if r.start not in ends), runs[0])
    for r in runs:
        offset = float(abs(r.start[0] - origin.start[0]) + abs(r.start[1] - origin.start[1]))
        if offset <= t <= offset + float(r.length):
            return r, t - offset
    return runs[0], t


def porch_pieces(fixture: Fixture, lines: dict, fits: dict) -> list[tuple]:
    if not fixture.porch:
        return []
    found = [(r, [s for s in fits[r.name].segments
                  if P.PARTS[s.part].family == "aperture" and P.PARTS[s.part].opening.sill == 0])
             for r in _side_runs(lines, fixture.porch)]
    run, doors = next((r, d) for r, d in found if d)
    door = doors[0]
    mid = float(door.start + door.end) / 2
    width, depth, top = 6.0, 3.0, float(P.STOREY)
    source = {"rule": "porch on the door's true centre", "door": f"{run.name}/{float(door.start):g}-{float(door.end):g}"}
    t0, t1 = mid - width / 2, mid + width / 2
    out = [("porch/envelope", "porch", "reserve", "reserve", dict(source, rule="porch envelope"),
            *on_run(run, t0, t1, 0.2, depth, 0.0, top), 0.0),
           ("porch/deck", "porch", "solid", "floor", source, *on_run(run, t0, t1, 1.0, depth, 0.0, 0.2), 0.0)]
    for name, t in (("left", t0 + 0.2), ("right", t1 - 0.2)):
        out.append((f"porch/post-{name}", "post", "solid", "porch", source,
                    *on_run(run, t - 0.2, t + 0.2, depth - 0.4, depth, 0.2, top - 1.1), 0.0))
    lean = math.atan2(0.6, depth)
    cx, cz = run_point(run, mid, depth / 2 + 0.1)
    out.append(("porch/roof", "lean_to", "cutaway", "roof", dict(source, rule="lean-to over the porch"),
                (cx, top - 0.9, cz), (width + 0.4, 0.2, depth / math.cos(lean) + 0.4), run.yaw, math.degrees(lean)))
    return out


def _porch(b: Builder, lines: dict, fits: dict) -> None:
    for key, part, role, layer, source, centre, size, yaw, pitch in porch_pieces(b.fixture, lines, fits):
        b.add(key, part, "box", role, layer, source, centre, size, yaw, pitch)


def detail_pieces(fixture: Fixture, lines: dict, detail: bool) -> list[tuple]:
    out = []
    if fixture.lamp:
        run, along = _on_side(lines, fixture.lamp[0], float(fixture.lamp[1]))
        x, z = run_point(run, along, 6.0)
        out.append(("street/lamp", "lamp", "reserve", "reserve", {"rule": "street lamp position kept clear", "run": run.name},
                    (x, 2.0, z), (0.6, 4.0, 0.6), run.yaw, 0.0))
    if fixture.detail and detail:
        run, t = _on_side(lines, fixture.detail[0], float(fixture.detail[1]))
        x, z = run_point(run, t, 0.9)
        out.append(("detail/sign", "sign_board", "detail", "detail",
                    {"rule": "removable detail on its socket", "socket": "detail/sign"}, (x, 3.0, z), (1.4, 0.7, 0.1),
                    run.yaw + 90.0, 0.0))
    return out


def _detail(b: Builder, lines: dict) -> None:
    f = b.fixture
    if f.detail and b.detail:
        run, t = _on_side(lines, f.detail[0], float(f.detail[1]))
        b.sockets.append({"key": "detail/sign", "purpose": "sign bracket", "at": b.world(*_xyz(run_point(run, t, 0.0), 3.4)),
                          "source": {"run": run.name, "along": t}})
    for key, part, role, layer, source, centre, size, yaw, pitch in detail_pieces(f, lines, b.detail):
        b.add(key, part, "box", role, layer, source, centre, size, yaw, pitch)


def lone_or_rooms(fixture: Fixture):
    rooms = list(jettied(fixture))
    if rooms:
        colonnaded = frozenset(c.hall for c in fixture.colonnades)
        lines, wrong = derive(rooms, list(fixture.shared), list(fixture.openings), fixture.family, fixture.setting == "rock",
                              colonnaded)
        return lines, wrong, vertices_of(rooms, fixture.family, colonnaded, fixture.shared)
    declared = [_as_line(r, fixture.family) for r in fixture.runs]
    table = run_vertices(declared, fixture.family)
    return trim_ends(declared, tables_of(table)), [], table


def _as_line(r: Run, family: str) -> Line:
    from tools.house_lab.wall_fit import end_of
    return Line(r.name, r.start, r.end, 0, "exterior", (), "full", r.apertures, (), (end_of(r.ends[0], family),
                end_of(r.ends[1], family)), -1)


def _fits(lines: list[Line], family: str) -> dict[str, Fit]:
    out = {}
    for line in lines:
        if line.kind == "open":
            seg = Segment(P.q(0), line.length, "open_passage", f"{line.name}/open")
            out[line.name] = Fit(line.name, line.length, (seg,), ())
        else:
            out[line.name] = fit_run(line.name, line.length, list(line.apertures), line.ends, family)
    return out


def plan_faults(doc: dict) -> list[dict]:
    from tools.house_lab import checks
    wrong = []
    solids = [(p["key"], checks.aabb(p)) for p in doc["placements"] if p["role"] in checks.SOLID_ROLES]
    for p in doc["placements"]:
        rule = p["source"].get("rule")
        if p["role"] != "reserve" or rule not in ("door swing", "clear approach", "stair clear"):
            continue
        box = checks.aabb(p)
        if box is None:
            continue
        for key, s in solids:
            if s is not None and checks.overlap(box, s) > 1e-6:
                code = {"door swing": "swing_blocked", "clear approach": "approach_blocked", "stair clear": "stair_blocked"}[rule]
                wrong.append({"code": code, "run": p["source"].get("run", ""), "interval": p["source"].get("interval", []),
                              "piece": p["key"], "reason": f"{key} stands in {p['key']}"})
                break
    reached = doc["jetty"]["reached"]
    for side, allow in past_reach(doc["jetty"]["words"], doc["jetty"]["reach"].items(), reached):
        wrong.append({"code": "past_reach", "run": side, "interval": [], "piece": "",
                      "reason": f"the house reaches {reached[side]:.2f} past its {side} plot line, allowed {allow:g}"})
    stepped = any(w != "none" for w in doc["jetty"]["words"])
    for side, past in checks.reach_past(doc).items() if stepped else ():
        if past > reached[side] + TOUCH:
            wrong.append({"code": "reach_unruled", "run": side, "interval": [], "piece": "",
                          "reason": f"the pieces reach {past:.2f} past the {side} plot line, the reach rule {reached[side]:.2f}"})
    return wrong


def past_reach(words, allowances, reached: dict[str, float]) -> list[tuple[str, float]]:
    if not any(w != "none" for w in words):
        return []
    return [(side, float(allow)) for side, allow in allowances if reached[side] > float(allow) + TOUCH]


HIGH_SIDES = {"x": {"north": -1, "south": 1}, "z": {"west": -1, "east": 1}}
RIDGE_WORDS = ("across", "along")


def ridge_axis(fixture: Fixture) -> str:
    if not fixture.roof or fixture.roof == BATTLEMENTS or not fixture.ridge or not fixture.street:
        return fixture.roof
    return "z" if (fixture.street in ("north", "south")) == (fixture.ridge == "across") else "x"


def roof_ends_wrong(fixture: Fixture) -> list[Diagnostic]:
    if not fixture.roof_ends or fixture.roof_ends in P.ROOF_ENDS:
        return []
    return [Diagnostic("roof_ends_word_unknown", "roof", P.q(0), P.q(0), "roof",
                       f"the roof ends are {fixture.roof_ends}; a roof ends in {' or '.join(P.ROOF_ENDS)}")]


def ridge_wrong(fixture: Fixture) -> list[Diagnostic]:
    if fixture.ridge and fixture.roof_form == "flat":
        return [Diagnostic("ridge_on_flat_roof", "roof", P.q(0), P.q(0), "roof",
                           f"the ridge runs {fixture.ridge}; a flat roof has no ridge")]
    if not fixture.ridge or fixture.ridge in RIDGE_WORDS:
        return []
    return [Diagnostic("ridge_word_unknown", "roof", P.q(0), P.q(0), "roof",
                       f"the ridge runs {fixture.ridge}; a ridge runs {' or '.join(RIDGE_WORDS)} the street")]


@dataclass(frozen=True)
class RoofLook:
    form: str
    covering: P.Covering
    pitch: float
    eave: Fraction
    high: int
    range: tuple[float, float] | None


def default_pitch(form: str, covering: P.Covering, span: tuple[float, float] | None) -> float:
    if span is None:
        return 0.0
    for wish in (covering.pitch_default, P.FORM_PITCH[form]):
        if span[0] <= wish <= span[1]:
            return wish
    return sum(span) / 2


def roof_look(fixture: Fixture) -> tuple[RoofLook, list[Diagnostic]]:
    look, form = fixture.look, fixture.roof_form
    if form not in P.ROOF_FORMS or look.covering not in P.COVERINGS:
        raise ValueError(f"{fixture.key}: no roof form {form} or covering {look.covering} "
                         f"(forms {', '.join(P.ROOF_FORMS)}; coverings {', '.join(P.COVERINGS)})")
    covering = P.COVERINGS[look.covering]
    span = P.pitch_range(form, look.covering)
    pitch = look.pitch if look.pitch is not None else default_pitch(form, covering, span)
    eave = look.eave if look.eave is not None else covering.eave_default
    axis = ridge_axis(fixture)
    high = HIGH_SIDES.get(axis, {}).get(fixture.roof_high, 0)
    wrong = []
    if not fixture.roof or fixture.roof == BATTLEMENTS:
        return RoofLook(form, covering, pitch, eave, high, span), wrong
    if span is None:
        wrong.append(Diagnostic("covering_cannot_lie_at_this_form", "roof", P.q(0), P.q(0), "roof",
                                f"{look.covering} lies at {covering.pitch[0]:g} to {covering.pitch[1]:g} degrees, "
                                f"a {form} roof at {P.ROOF_FORMS[form][0]:g} to {P.ROOF_FORMS[form][1]:g}"))
    elif not span[0] - 1e-9 <= pitch <= span[1] + 1e-9:
        wrong.append(Diagnostic("pitch_outside_covering", "roof", P.q(0), P.q(0), "roof",
                                f"a {form} roof of {look.covering} lies at {span[0]:g} to {span[1]:g} degrees, not {pitch:g}"))
    if not covering.eave[0] <= eave <= covering.eave[1]:
        wrong.append(Diagnostic("eave_outside_covering", "roof", P.q(0), P.q(0), "roof",
                                f"{look.covering} eaves reach {float(covering.eave[0]):g} to {float(covering.eave[1]):g}, "
                                f"not {float(eave):g}"))
    if (form == "mono") != bool(fixture.roof_high) or (fixture.roof_high and not high):
        wrong.append(Diagnostic("mono_without_its_high_side", "roof", P.q(0), P.q(0), "roof",
                                f"a {form} roof along {axis} names the high side {fixture.roof_high or 'nowhere'}; "
                                f"a one-sided roof names one of {', '.join(HIGH_SIDES.get(axis, {}))}"))
    if not P.wears(fixture.family, form, look.covering, fixture.roof_ends):
        wrong.append(Diagnostic("roof_not_of_family", "roof", P.q(0), P.q(0), "roof",
                                f"a {fixture.family} wears none of {P.ROOF_LOOKS[fixture.family]}, "
                                f"not a {form} {look.covering} roof with {fixture.roof_ends or P.ROOF_ENDS[0]} ends"))
    return RoofLook(form, covering, pitch, eave, high or -1, span), wrong


def roof_layout(fixture: Fixture) -> RoofBuilder | None:
    rooms = list(jettied(fixture))
    if not fixture.roof or fixture.roof == BATTLEMENTS or not rooms:
        return None
    roofing, _ = roof_look(fixture)
    return RoofBuilder(fixture, P.MEASURES[fixture.family], rooms, ridge_axis(fixture), fixture.roof_span, fixture.chimney,
                       roofing.form, roofing.high, roofing.pitch, roofing.eave, roofing.covering)


def reach(fixture: Fixture, roof: RoofBuilder | None, detail: bool = True) -> dict[str, float]:
    from tools.house_lab import checks
    w, d = (float(v) for v in fixture.size)
    out = {"north": 0.0, "south": 0.0, "west": 0.0, "east": 0.0}

    def grow(x0: float, z0: float, x1: float, z1: float) -> None:
        out["west"], out["east"] = max(out["west"], -x0), max(out["east"], x1 - w)
        out["north"], out["south"] = max(out["north"], -z0), max(out["south"], z1 - d)
    proud = float(P.proud_of(fixture.family))
    for r in jettied(fixture):
        grow(float(r.x0) - proud, float(r.z0) - proud, float(r.x1) + proud, float(r.z1) + proud)
    for f in roof.fields if roof else ():
        grow(*f["plan"][0::2], *f["plan"][1::2])
    if roof and fixture.chimney is not None:
        x, z = (float(v) for v in fixture.chimney)
        half = CHIMNEY_CAP / 2
        grow(x - half, z - half, x + half, z + half)
    if fixture.porch or fixture.detail or fixture.lamp:
        lines, wrong, _ = lone_or_rooms(fixture)
        fits = _fits(lines, fixture.family)
        if not wrong and not any(f.diagnostics for f in fits.values()):
            by_name = {line.name: line for line in lines}
            for _, _, role, _, _, centre, size, yaw, pitch in porch_pieces(fixture, by_name, fits) + detail_pieces(fixture, by_name, detail):
                e = checks.extents({"size": size, "yaw": yaw, "pitch": pitch, "origin": centre})
                if checks.reaching(role, e[4]):
                    grow(e[0], e[2], e[3], e[5])
    return out


def roof_wrong(fixture: Fixture) -> list[str]:
    wrong = [d.code for d in roof_look(fixture)[1] + roof_ends_wrong(fixture) + ridge_wrong(fixture) + jetty_wrong(fixture)
             + gable_jetty_wrong(fixture)]
    if wrong:
        return wrong
    roof = roof_layout(fixture)
    wrong = [d.code for d in roof.wrong] if roof else []
    if wrong:
        return wrong
    return ["past_reach" for _ in past_reach(fixture.jetty, fixture.reach, reach(fixture, roof))][:1]


def lift(fixture: Fixture) -> float:
    if fixture.rooms and fixture.slope:
        return max(float(fixture.slope) * float(x) for r in jettied(fixture) if r.storey == 0 for x in (r.x0, r.x1)) + float(P.PLINTH)
    return float(fixture.raised)


def build(fixture: Fixture, heading: int = 0, variants: dict[str, str] | None = None, detail: bool = True,
          door_state: str = "closed") -> dict:
    if fixture.family not in P.MEASURES or fixture.family not in P.FAMILY_PARTS:
        raise ValueError(f"{fixture.key}: no kit family {fixture.family} (has {', '.join(sorted(P.MEASURES))})")
    rooms = list(jettied(fixture))
    floor = lift(fixture)
    b = Builder(fixture, heading, dict(variants or {}), detail, floor)
    lines, wrong, table = lone_or_rooms(fixture)
    frames, colonnade_wrong = colonnade_frames(fixture, rooms)
    wrong += colonnade_wrong
    if rooms and fixture.slope:
        drop = footing_depth(floor, min(float(fixture.slope) * float(x) for r in rooms if r.storey == 0 for x in (r.x0, r.x1)))
        if drop > float(P.LEVEL) + 1e-9:
            wrong.append(Diagnostic("footing_deeper_than_a_storey", "footing", P.q(0), P.q(0), "floor",
                                    f"the downhill footing would show {drop:.2f} of stone, more than a storey "
                                    f"({float(P.LEVEL):g}); give the house a storey below"))
    fits = _fits(lines, fixture.family)
    roofing, roof_wrong = roof_look(fixture)
    wrong = wrong + hall_wrong(rooms, list(fixture.shared)) + drop_wrong(rooms, lines, fixture.stairs) + battlement_wrong(fixture, rooms, table) + roof_wrong + stranded_wrong(fixture) + jetty_wrong(fixture) + gable_jetty_wrong(fixture) + ridge_wrong(fixture) + roof_ends_wrong(fixture) + face_wrong(fixture)
    if fixture.roof and fixture.roof != BATTLEMENTS:
        wrong += [Diagnostic("tall_room_under_a_roof", r.key, r.x0, r.x1, "hall", f"{r.key} is {r.levels} storeys tall under a "
                             "roof the roof builder does not raise") for r in rooms if r.levels > 1]
    diagnostics = [d.row() for d in wrong] + [d.row() for line in lines for d in fits[line.name].diagnostics]
    by_name = {line.name: line for line in lines}
    door_rows: list[dict] = []
    run_rows = []
    for line in lines:
        result = fits[line.name]
        sx, sz = float(line.start[0]), float(line.start[1])
        ex, ez = float(line.end[0]), float(line.end[1])
        base = b.floor_under(line.rooms, line.storey)
        run_rows.append({"key": line.name, "kind": line.kind, "storey": line.storey, "shell": line.shell,
                         "length": float(line.length), "yaw": (line.yaw + b.heading) % 360, "loop": line.loop,
                         "base": base, "top": b.ceiling(line.rooms, line.storey), "rooms": list(line.rooms),
                         "local": {"start": [sx, sz], "yaw": line.yaw},
                         "start": b.world(sx, base, sz), "end": b.world(ex, base, ez),
                         "ends": [e.kind for e in line.ends], "margins": [float(e.margin) for e in line.ends],
                         "vertices": [table[(line.storey, line.start)].key if (line.storey, line.start) in table else "",
                                      table[(line.storey, line.end)].key if (line.storey, line.end) in table else ""],
                         "segments": [{"start": float(s.start), "end": float(s.end), "part": s.part, "from": s.source}
                                      for s in result.segments]})
    roof = None
    climb_rows: list[dict] = []
    colonnade_rows: list[dict] = []
    by_key = {r.key: r for r in rooms}
    stairs = {_open_seam(lines, by_key, s.upper, s.lower).name: s for s in fixture.stairs if not diagnostics}
    if not diagnostics:
        for line in lines:
            result = fits[line.name]
            if line.kind == "open":
                _open(b, line, result, hall_seam(line, rooms), stairs.get(line.name))
                continue
            doors = {d.source: d for d in line.doors}
            for i in range(len(result.segments)):
                _segment_solids(b, line, result, i, doors, door_rows, door_state)
        _posts(b, table)
        if rooms:
            colonnade_rows = _colonnades(b, frames, lines, _ways(run_rows, door_rows, rooms))
            climb_rows, wells, taken = _climbs(b, rooms)
            _floors(b, rooms, wells, taken)
            _jetties(b, rooms)
            if fixture.setting == "rock":
                _ceilings(b, rooms, _risers(b), {(r["hall"], r["storey"]): r for r in colonnade_rows})
            if fixture.roof == BATTLEMENTS:
                _battlements(b, rooms, lines, table, door_rows)
            if floor > 0:
                _footing(b, lines, fits, floor)
                for row in door_rows:
                    line = by_name[row["run"]]
                    if line.kind == "exterior":
                        _steps(b, line, row, floor, 0.2)
        else:
            _floor_strip(b)
        if fixture.roof and fixture.roof != BATTLEMENTS and rooms:
            roof = roof_layout(fixture)
            roof.build(b)
            diagnostics.extend(d.row() for d in roof.wrong)
            for st in roof.steps:
                _jetty(b, st["key"], st["side"], st["line"], st["depth"], st["span"][0], st["span"][1], st["top"],
                       st["storey"], _shut(b, st["side"], st["storey"]))
        _porch(b, by_name, fits)
        _detail(b, by_name)
    b.markers.append({"key": "pivot", "kind": "pivot", "at": b.world(float(fixture.pivot[0]), 0.0, float(fixture.pivot[1]))})
    tops = top_rooms(rooms)
    doc = {
        "schema": SCHEMA, "fixture": fixture.key, "about": fixture.about, "heading": b.heading,
        "variants": dict(sorted(b.variants.items())), "detail": detail, "door_state": door_state,
        "inputs": {"cell": float(P.CELL), "level": float(P.LEVEL), "storey": float(P.STOREY), "roof_pitch": roofing.pitch, "roof_range": list(roofing.range) if roofing.range else None,
                   "roof_form": roofing.form, "roof_covering": roofing.covering.key, "tint": fixture.look.tint,
                   "dormers": fixture.dormers, "old": fixture.old,
                   "face": {"pattern": fixture.face.pattern, "infill": fixture.face.infill, "paint": fixture.face.paint,
                            "frame_paint": fixture.face.frame_paint, "windows": fixture.face.windows},
                   "wall_depth": float(b.m.wall_depth), "corner": float(b.m.corner), "column": float(b.m.column), "proud": float(b.m.proud), "folk": P.FOLK["folk"],
                   "floor": floor, "stone_to": float(fixture.stone_to), "touch": [[side, float(lo), float(hi)] for side, lo, hi in fixture.touch], "shown": [[n, float(x), float(z)] for n, x, z in fixture.shown], "slope": float(fixture.slope), "family": fixture.family, "setting": fixture.setting, "stand_ins": {"roof": dict(P.ROOF_STAND_IN.row(), eave=float(roofing.eave), thick=float(roofing.covering.thick))}},
        "rooms": [{"key": r.key, "rect": [float(r.x0), float(r.z0), float(r.x1), float(r.z1)], "storey": r.storey,
                   "decorative": r.decorative, "hall": r.hall, "levels": r.levels, "top": r.key in tops,
                   "columns": r.columns, "vault": r.vault, "drop": float(r.drop), "floor": b.floor(r.key)} for r in rooms],
        "holes": [[float(v) for v in h] for h in fixture.holes],
        "ridge": {"words": fixture.ridge, "street": fixture.street},
        "roof_ends": {"word": fixture.roof_ends, "abut": list(fixture.abut)},
        "jetty": {"words": list(fixture.jetty), "gable": fixture.gable_jetty, "reach": {side: float(v) for side, v in fixture.reach},
                  "reached": reach(fixture, roof, detail),
                  "plot": [float(fixture.size[0]), float(fixture.size[1])],
                  "overhangs": [{"room": r.key, "side": side, "line": float(line), "depth": float(depth), "span": [float(a), float(c)]}
                                for r, side, line, depth, a, c in overhangs(rooms)]
                  + [{"room": st["key"], "side": st["side"], "line": st["line"], "depth": st["depth"], "span": st["span"]}
                     for st in (roof.steps if roof else [])]},
        "colonnades": colonnade_rows, "stairs": b.stairs, "terraces": b.terraces, "murals": [], "plain_bays": [], "art": fixture.art,
        "runs": run_rows, "vertices": [_vertex_row(b, v) for _, v in sorted(table.items())], "doors": door_rows, "climbs": climb_rows, "roof": roof.rows() if roof else None,
        "pivot_local": [float(fixture.pivot[0]), 0.0, float(fixture.pivot[1])],
        "moved": [{"source": source, "room": room, "from": start, "to": end, "rule": rule}
                  for source, room, start, end, rule in fixture.moved],
        "diagnostics": diagnostics,
        "placements": sorted(b.placements, key=lambda p: p["key"]),
        "sockets": sorted(b.sockets, key=lambda s: s["key"]),
        "markers": sorted(b.markers, key=lambda m: m["key"]),
    }
    if not diagnostics and fixture.art:
        _murals(b, doc)
    if not doc["diagnostics"]:
        more = plan_faults(doc)
        if more:
            doc["diagnostics"] = more
            doc["placements"], doc["sockets"] = [], []
    if doc["diagnostics"]:
        doc["placements"], doc["sockets"] = [], []
    return doc


def _murals(b: Builder, doc: dict) -> None:
    from tools.house_lab import murals
    pieces, rows, plain, wrong = murals.lay(doc)
    for piece in pieces:
        b.add(piece["key"], piece["part"], "box", "art", "art", piece["source"], piece["centre"], piece["size"], piece["yaw"],
              storey=piece["storey"], material=piece["material"])
        b.placements[-1]["colour"] = piece["colour"]
    doc["murals"] = rows
    doc["plain_bays"] = plain
    doc["diagnostics"] = wrong
    doc["placements"] = sorted(b.placements, key=lambda p: p["key"])


def _floor_strip(b: Builder) -> None:
    f = b.fixture
    w = float(f.size[0])
    b.add("floor/strip", b.kit.floor, "box", "solid", "floor", {"rule": "ground strip under a lone wall"},
          (w / 2, -float(P.FLOOR_DEPTH) / 2, -1.0), (w, float(P.FLOOR_DEPTH), 6.0))


def _q(v) -> Fraction:
    return P.q(v)


def _wall(key: str, about: str, openings: list[Aperture], ends=(False, False), length=None) -> Fixture:
    length = P.CELL if length is None else P.q(length)
    run = Run("south", (P.q(0), P.q(0)), (length, P.q(0)), tuple(openings), ends)
    return Fixture(key, about, runs=(run,), size=(length, P.q(0)), pivot=(length / 2, P.q(0)), tags=("stage2",))


def _w(room_key: str, side: str, at, kind: str = "window", span=4, source: str = "", hinge: str = "low") -> Opening:
    return Opening(room_key, side, _q(at), kind, _q(span), source or f"{kind}:{room_key}-{side}-{at}", hinge)


def _cottage() -> Fixture:
    c = P.CELL
    return Fixture("cottage", "1x1 cottage: door south, ridge east-west, porch, chimney, sign",
                   rooms=(room("cottage", 0, 0, c, c),),
                   openings=(_w("cottage", "south", 8, "door", source="way:south (fixture door)"),
                             _w("cottage", "east", 8, source="window:east"), _w("cottage", "west", 8, source="window:west"),
                             _w("cottage", "north", 12, source="window:north-1"),
                             _w("cottage", "north", 4, source="window:north-2")),
                   size=(c, c), roof="x", porch="south", chimney=(_q(11), _q(4)), detail=("south", _q("11.4")),
                   lamp=("south", _q(13)), pivot=(c / 2, c), tags=("stage1", "stage3"))


def _pair(key: str, about: str, kind: str, extra: dict | None = None, b_width=16, at=None, swing="b") -> Fixture:
    rooms = (room("a", 0, 0, 16, 16), room("b", 16, 0, 16 + b_width, 16))
    spec = Shared("a", "b", kind, _q(at) if at is not None else None, swing_into=swing, source=f"way:a-b ({kind})")
    openings = (_w("a", "south", 8, "door", source="way:a south"), _w("b", "south", 16 + b_width / 2 if b_width >= 8 else 18,
                                                                         "window", source="window:b south"))
    if b_width < 8:
        openings = openings[:1]
    base = dict(rooms=rooms, shared=(spec,), openings=openings, size=(_q(16 + b_width), _q(16)), pivot=(_q(8), _q(16)),
                tags=("stage2",))
    base.update(extra or {})
    return Fixture(key, about, **base)


def fixtures() -> dict[str, Fixture]:
    c = P.CELL
    rows = [
        _cottage(),
        _wall("wall16-solid", "16-unit solid wall", []),
        _wall("wall16-centred", "16-unit wall, centred 4-unit door surround", [aperture("door", 8, 4, "way:south")]),
        _wall("wall16-gate", "16-unit wall, centred 4.4 reserved span (gate)", [aperture("door", 8, "4.4", "way:south")]),
        _wall("wall16-offset", "16-unit wall, displaced entrance at 11", [aperture("door", 11, 4, "way:south")]),
        _wall("wall16-windows", "16-unit wall, two windows",
              [aperture("window", 4, 4, "window:1"), aperture("window", 12, 4, "window:2")]),
        _wall("wall16-surround", "16-unit wall: window, plain, door, plain, window",
              [aperture("window", 2, 4, "window:1"), aperture("door", 8, 4, "way:south"), aperture("window", 14, 4, "window:2")]),
        _wall("wall16-cornered", "16-unit wall between corner posts, displaced entrance",
              [aperture("door", 11, 4, "way:south")], ends=(True, True)),
        _wall("fail-corner", "intentional failure: a door into the corner post",
              [aperture("door", "2.5", 4, "way:south")], ends=(True, True)),
        _wall("fail-overlap", "intentional failure: two apertures on one interval",
              [aperture("door", 7, 4, "way:south"), aperture("window", 9, 4, "window:1")]),
        _wall("fail-span", "intentional failure: a 3-unit reserved span no surround joins",
              [aperture("door", 8, 3, "way:south")]),
        _pair("rooms-open", "two rooms, open passage on the shared side", "open"),
        _pair("rooms-partition", "two rooms, closed partition (T-junctions at both fronts), each with its own street door",
              "partition", {"openings": (_w("a", "south", 8, "door", source="way:a south"),
                                         _w("b", "south", 24, "door", source="way:b south"))}),
        _pair("rooms-door", "two rooms, hinged doorway in the partition, swinging into b", "door", at=8),
        _pair("rooms-secret", "two rooms, a secret way in the partition", "secret", at=8),
        Fixture("return-narrow", "narrow 4-unit returns of a bay projection on a room",
                rooms=(room("hall", 0, 0, 16, 16), room("bay", 16, 4, 20, 12)), shared=(Shared("bay", "hall", "open"),),
                openings=(_w("hall", "south", 8, "door", source="way:hall south"), _w("bay", "east", 8, source="window:bay")),
                size=(_q(20), _q(16)), pivot=(_q(8), _q(16)), tags=("stage2",)),
        Fixture("height-change", "a two-storey room beside a one-storey room: the wall top steps",
                rooms=(room("tall", 0, 0, 16, 16), room("tall-up", 0, 0, 16, 16, 1), room("low", 16, 0, 32, 16)),
                shared=(Shared("low", "tall", "door", _q(8), swing_into="low", source="way:tall-low"),),
                openings=(_w("tall", "south", 8, "door", source="way:tall south"), _w("tall-up", "south", 8),
                          _w("low", "south", 24)),
                size=(_q(32), _q(16)), roof="x", pivot=(_q(8), _q(16)), tags=("stage2", "stage3"),
                climbs=(C.Climb("stair", "tall", "tall-up", (_q(2), _q(4)), 90),)),
        _pair("fail-swing", "intentional failure: a door swinging into a 2-unit closet", "door",
              {"openings": (_w("a", "south", 8, "door", source="way:a south"),)}, b_width=2, at=8),
        _pair("fail-tee", "intentional failure: a window into the partition's T post", "partition",
              {"openings": (_w("a", "south", "13.5", source="window:on the tee"),)}),
        Fixture("hall3", "3x1 hall, three rooms in a row, one ridge", rooms=tuple(room(f"h{i}", 16 * i, 0, 16 * i + 16, 16)
                for i in range(3)), shared=(Shared("h0", "h1", "door", _q(8), source="way:h0-h1"),
                                            Shared("h1", "h2", "open")),
                openings=(_w("h1", "south", 24, "door", source="way:hall"), _w("h0", "south", 8), _w("h2", "south", 40)),
                size=(_q(48), c), roof="x", pivot=(_q(24), c), tags=("stage3",)),
        Fixture("block2x2", "2x2 building as two ranges joined by a drained valley",
                rooms=(room("front", 0, 16, 32, 32), room("back", 0, 0, 32, 16)),
                shared=(Shared("back", "front", "door", _q(16), source="way:front-back"),),
                openings=(_w("front", "south", 16, "door", source="way:front"),),
                size=(_q(32), _q(32)), roof="x", pivot=(_q(16), _q(32)), tags=("stage3",)),
        Fixture("block2x2-broad", "2x2 building under one broad roof (the excess ridge height to compare)",
                rooms=(room("front", 0, 16, 32, 32), room("back", 0, 0, 32, 16)),
                shared=(Shared("back", "front", "door", _q(16), source="way:front-back"),),
                openings=(_w("front", "south", 16, "door", source="way:front"),),
                size=(_q(32), _q(32)), roof="x", roof_span=_q(32), pivot=(_q(16), _q(32)), tags=("stage3",)),
        _pony(),
        Fixture("courtyard", "four ranges round an open courtyard",
                rooms=(room("n", 0, 0, 48, 16), room("s", 0, 32, 48, 48), room("w", 0, 16, 16, 32),
                       room("e", 32, 16, 48, 32)),
                shared=(Shared("n", "w", "open"), Shared("n", "e", "door", _q(40), source="way:n-e"),
                        Shared("s", "w", "door", _q(8), source="way:s-w"), Shared("e", "s", "open")),
                openings=(_w("s", "south", 24, "door", source="way:gate"), _w("s", "north", 24, "door", source="way:court")),
                size=(_q(48), _q(48)), roof="x", pivot=(_q(24), _q(48)), holes=((c, c, 2 * c, 2 * c),), tags=("stage3",)),
        Fixture("leanto", "a two-storey core with a one-storey lean-to on its south side",
                rooms=(room("core", 0, 0, 16, 16), room("core-up", 0, 0, 16, 16, 1), room("lean", 0, 16, 16, 32)),
                shared=(Shared("core", "lean", "door", _q(8), swing_into="lean", source="way:core-lean"),),
                openings=(_w("lean", "south", 8, "door", source="way:lean"),),
                size=(c, _q(32)), roof="x", pivot=(_q(8), _q(32)), tags=("stage3",),
                climbs=(C.Climb("stair", "core", "core-up", (_q(2), _q(4)), 90),)),
        Fixture("slope", "cottage on a slope: stepped footing, level threshold, steps",
                rooms=(room("cottage", 0, 0, c, c),), openings=(_w("cottage", "south", 8, "door", source="way:south"),),
                size=(c, c), roof="x", pivot=(c / 2, c), slope=_q("0.12"), tags=("stage3",)),
        Fixture("upper-real", "a playable upper floor over two rooms",
                rooms=(room("a", 0, 0, 16, 16), room("b", 16, 0, 32, 16), room("a-up", 0, 0, 16, 16, 1),
                       room("b-up", 16, 0, 32, 16, 1)),
                shared=(Shared("a", "b", "door", _q(8), source="way:a-b"),
                        Shared("a-up", "b-up", "door", _q(8), source="way:a-up-b-up")),
                openings=(_w("a", "south", 8, "door", source="way:a"), _w("a-up", "south", 8), _w("b-up", "south", 24)),
                size=(_q(32), c), roof="x", pivot=(_q(8), c), tags=("stage3",),
                climbs=(C.Climb("stair", "a", "a-up", (_q(2), _q(4)), 90),)),
        Fixture("upper-deco", "a decorative upper storey (look only) over two one-storey rooms",
                rooms=(room("a", 0, 0, 16, 16), room("b", 16, 0, 32, 16), room("up", 0, 0, 32, 16, 1, decorative=True)),
                shared=(Shared("a", "b", "door", _q(8), source="way:a-b"),),
                openings=(_w("a", "south", 8, "door", source="way:a"), _w("up", "south", 8), _w("up", "south", 24)),
                size=(_q(32), c), roof="x", pivot=(_q(8), c), tags=("stage3",)),
        Fixture("fail-valley", "intentional failure: a valley closed by two taller ranges",
                rooms=(room("w", 0, 0, 16, 32), room("w-up", 0, 0, 16, 32, 1), room("n", 16, 0, 48, 16),
                       room("s", 16, 16, 48, 32), room("e", 48, 0, 64, 32), room("e-up", 48, 0, 64, 32, 1)),
                size=(_q(64), _q(32)), roof="x", pivot=(_q(32), _q(32)), tags=("stage3",)),
    ]
    return {f.key: f for f in rows}


def _pony() -> Fixture:
    c = P.CELL
    rooms = (room("game", 0, 16, 16, 32), room("lounge", 16, 16, 32, 32), room("front", 32, 16, 48, 32),
             room("common", 16, 0, 32, 16), room("lodging", 32, 0, 48, 16))
    shared = (Shared("game", "lounge", "door", _q(24), swing_into="game", source="way:lounge-game (west door)"),
              Shared("front", "lounge", "door", _q(24), swing_into="lounge", source="way:front-lounge"),
              Shared("common", "lounge", "open", source="way:lounge-common (north passage)"),
              Shared("front", "lodging", "open", source="way:front-lodging (rounded opening)"),
              Shared("common", "lodging", "partition", source="no exit between the rear rooms"))
    openings = (_w("front", "south", 40, "door", source="way:square-front (door under the sign)"),
                _w("front", "east", 24, source="window:east to the stables"), _w("game", "north", 8, source="window:high north"),
                _w("lounge", "south", 24), _w("game", "south", 8), _w("common", "north", 24), _w("lodging", "north", 40))
    return Fixture("pony", "the five-cell Pony: 48 front, 32 rear wing, empty northwest cell, valley between ridges",
                   rooms=rooms, shared=shared, openings=openings, size=(_q(48), _q(32)), roof="x", porch="south",
                   chimney=(_q(24), _q(20)), pivot=(_q(40), _q(32)), holes=((0, 0, c, c),), tags=("stage3",))
