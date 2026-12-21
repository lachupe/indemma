from __future__ import annotations

import math
from dataclasses import dataclass
from fractions import Fraction

from tools.house_lab import parts as P
from tools.house_lab.wall_fit import Aperture, Diagnostic, End, aperture

EPS = Fraction(1, 1000)
DIRECTIONS = {0: "south", 90: "east", 180: "north", 270: "west"}
STEP = {0: (1, 0), 90: (0, -1), 180: (-1, 0), 270: (0, 1)}


@dataclass(frozen=True)
class Room:
    key: str
    x0: Fraction
    z0: Fraction
    x1: Fraction
    z1: Fraction
    storey: int = 0
    decorative: bool = False
    hall: str = ""
    levels: int = 1
    columns: str = ""
    drop: Fraction = Fraction(0)
    vault: str = ""

    def contains(self, x: Fraction, z: Fraction) -> bool:
        return self.x0 < x < self.x1 and self.z0 < z < self.z1


@dataclass(frozen=True)
class Shared:
    a: str
    b: str
    kind: str
    at: Fraction | None = None
    span: Fraction = P.q(4)
    swing_into: str = ""
    hinge: str = "low"
    source: str = ""


@dataclass(frozen=True)
class Opening:
    room: str
    side: str
    at: Fraction
    kind: str
    span: Fraction
    source: str
    hinge: str = "low"
    opening: P.Opening | None = None


@dataclass(frozen=True)
class Door:
    source: str
    swing: int
    hinge: str
    hidden: bool
    opening: P.Opening | None = None


@dataclass(frozen=True)
class Line:
    name: str
    start: tuple[Fraction, Fraction]
    end: tuple[Fraction, Fraction]
    storey: int
    kind: str
    rooms: tuple[str, ...]
    shell: str
    apertures: tuple[Aperture, ...]
    doors: tuple[Door, ...]
    ends: tuple[End, End]
    loop: int = -1

    @property
    def yaw(self) -> int:
        dx, dz = self.end[0] - self.start[0], self.end[1] - self.start[1]
        return round(math.degrees(math.atan2(-float(dz), float(dx)))) % 360

    @property
    def length(self) -> Fraction:
        return abs(self.end[0] - self.start[0]) + abs(self.end[1] - self.start[1])

    def along(self, x: Fraction, z: Fraction) -> Fraction:
        return abs(x - self.start[0]) + abs(z - self.start[1])

    def has(self, x: Fraction, z: Fraction) -> bool:
        lo_x, hi_x = sorted((self.start[0], self.end[0]))
        lo_z, hi_z = sorted((self.start[1], self.end[1]))
        return lo_x <= x <= hi_x and lo_z <= z <= hi_z


@dataclass(frozen=True)
class Vertex:
    at: tuple[Fraction, Fraction]
    storey: int
    kind: str
    rooms: tuple[str, ...]
    box: tuple[Fraction, Fraction, Fraction, Fraction] | None
    legs: tuple[tuple[str, tuple[Fraction, Fraction, Fraction, Fraction]], ...] = ()
    part: str | None = None
    through: bool = False

    def blocks(self, yaw: int) -> list[tuple[Fraction, Fraction, Fraction, Fraction]]:
        along = "x" if yaw % 180 == 0 else "z"
        found = [self.box] if self.box is not None else []
        return found + [leg for axis, leg in self.legs if axis != along]

    @property
    def key(self) -> str:
        prefix = "" if self.storey == 0 else f"s{self.storey}/"
        return f"{prefix}vertex/{float(self.at[0]):g},{float(self.at[1]):g}"


QUADRANTS = ((-1, -1), (1, -1), (-1, 1), (1, 1))
HALF_EDGES = {"n": (0, -1), "e": (1, 0), "s": (0, 1), "w": (-1, 0)}


def _q(v) -> Fraction:
    return P.q(v)


def room(key: str, x0, z0, x1, z1, storey: int = 0, decorative: bool = False, hall: str = "", levels: int = 1,
         columns: str = "", drop=0, vault: str = "") -> Room:
    return Room(key, _q(x0), _q(z0), _q(x1), _q(z1), storey, decorative, hall, levels, columns, _q(drop), vault)


def _edges(r: Room) -> list[tuple[tuple[Fraction, Fraction], tuple[Fraction, Fraction], str]]:
    return [((r.x0, r.z1), (r.x1, r.z1), "south"), ((r.x1, r.z1), (r.x1, r.z0), "east"),
            ((r.x1, r.z0), (r.x0, r.z0), "north"), ((r.x0, r.z0), (r.x0, r.z1), "west")]


def _yaw(a, b) -> int:
    dx, dz = b[0] - a[0], b[1] - a[1]
    return round(math.degrees(math.atan2(-float(dz), float(dx)))) % 360


def _normal(yaw: int) -> tuple[int, int]:
    return {0: (0, 1), 90: (1, 0), 180: (0, -1), 270: (-1, 0)}[yaw]


def _at(rooms: list[Room], x: Fraction, z: Fraction) -> Room | None:
    for r in rooms:
        if r.contains(x, z):
            return r
    return None


def overlaps(rooms: list[Room]) -> list[Diagnostic]:
    out = []
    for i, a in enumerate(rooms):
        for b in rooms[i + 1:]:
            if a.storey == b.storey and a.x0 < b.x1 and b.x0 < a.x1 and a.z0 < b.z1 and b.z0 < a.z1:
                out.append(Diagnostic("rooms_overlap", f"{a.key}|{b.key}", max(a.x0, b.x0), min(a.x1, b.x1), "room",
                                      f"{a.key} and {b.key} overlap on storey {a.storey}"))
    return out


def _pieces(rooms: list[Room]):
    exterior: list[tuple] = []
    shared: dict[tuple, list] = {}
    for r in rooms:
        for a, b, side in _edges(r):
            yaw = _yaw(a, b)
            ux, uz = STEP[yaw]
            nx, nz = _normal(yaw)
            cuts = {a, b}
            for o in rooms:
                for p in ((o.x0, o.z0), (o.x1, o.z0), (o.x1, o.z1), (o.x0, o.z1)):
                    if ux and p[1] == a[1] and min(a[0], b[0]) < p[0] < max(a[0], b[0]):
                        cuts.add(p)
                    if uz and p[0] == a[0] and min(a[1], b[1]) < p[1] < max(a[1], b[1]):
                        cuts.add(p)
            ordered = sorted(cuts, key=lambda p: (p[0] - a[0]) * ux + (p[1] - a[1]) * uz)
            for p, q in zip(ordered, ordered[1:]):
                mx, mz = (p[0] + q[0]) / 2, (p[1] + q[1]) / 2
                other = _at([o for o in rooms if o is not r], mx + nx * EPS, mz + nz * EPS)
                if other is None:
                    exterior.append((p, q, r.key, side))
                else:
                    pair = tuple(sorted((r.key, other.key)))
                    line = (mx, None) if ux == 0 else (None, mz)
                    key = (pair, ux == 0, p[0] if ux == 0 else p[1])
                    shared.setdefault(key, []).append((p, q, r.key))
    return exterior, shared


def _loops(exterior: list[tuple]) -> list[list[tuple]]:
    by_start = {}
    for e in exterior:
        by_start.setdefault(e[0], []).append(e)
    seen: set = set()
    loops = []
    for e in sorted(exterior, key=lambda e: (e[0][1], e[0][0], e[1][1], e[1][0])):
        if e in seen:
            continue
        loop = []
        cur = e
        while cur not in seen:
            seen.add(cur)
            loop.append(cur)
            nexts = by_start.get(cur[1], [])
            if len(nexts) != 1:
                nexts = sorted(nexts, key=lambda n: (_yaw(n[0], n[1]) - _yaw(cur[0], cur[1]) - 90) % 360)
            cur = nexts[0]
        loops.append(loop)
    return loops


def _merge(loop: list[tuple], table: dict) -> list[tuple]:
    yaws = [_yaw(e[0], e[1]) for e in loop]
    n = len(loop)

    def cut(i: int) -> bool:
        return yaws[i] != yaws[i - 1] or _cuts(table, loop[i][0])

    first = next(i for i in range(n) if cut(i))
    order = loop[first:] + loop[:first]
    runs: list[list] = []
    for e in order:
        joined = runs and _yaw(runs[-1][0], runs[-1][1]) == _yaw(e[0], e[1]) and not _cuts(table, e[0])
        if joined:
            runs[-1][1] = e[1]
            runs[-1][2].append(e)
        else:
            runs.append([e[0], e[1], [e]])
    return runs


def _cuts(table: dict, at) -> bool:
    vertex = table.get(at)
    return vertex is not None and vertex.kind != "along" and not vertex.through


def _wall_kind(spec: Shared | None) -> str:
    return spec.kind if spec else "partition"


def derive(rooms: list[Room], shared_specs: list[Shared], openings: list[Opening], family: str = P.DEFAULT_FAMILY,
           rock: bool = False, colonnaded: frozenset[str] = frozenset()) -> tuple[list[Line], list[Diagnostic]]:
    wrong = overlaps(rooms)
    if wrong:
        return [], wrong
    by_key = {r.key: r for r in rooms}
    lines: list[Line] = []
    storeys = sorted({r.storey for r in rooms})
    specs = {tuple(sorted((s.a, s.b))): s for s in shared_specs}
    vertices = vertices_of(rooms, family, colonnaded, shared_specs)
    tables = {storey: {at: v for (s, at), v in vertices.items() if s == storey} for storey in storeys}
    for storey in storeys:
        level = [r for r in rooms if r.storey == storey]
        above = [r for r in rooms if r.storey == storey + 1]
        exterior, shared = _pieces(level)
        prefix = "" if storey == 0 else f"s{storey}/"
        raw_runs = []
        for li, loop in enumerate(_loops(exterior)):
            for a, b, edges in _merge(loop, tables[storey]):
                raw_runs.append((li, a, b, edges))
        names = _names([(r[1], r[2]) for r in raw_runs], prefix)
        for (li, a, b, edges), name in zip(raw_runs, names):
            rooms_on = tuple(sorted({e[2] for e in edges}))
            shell = "dressing" if all(by_key[k].decorative for k in rooms_on) else ("rock" if rock else "full")
            lines.append(Line(name, a, b, storey, "exterior", rooms_on, shell, (), (),
                              (End("free", P.q(0)), End("free", P.q(0))), li))
        for (pair, vertical, coord), pieces in sorted(shared.items(), key=lambda kv: (kv[0][0], kv[0][1], kv[0][2])):
            if any(by_key[k].decorative for k in pair):
                continue
            spec = specs.get(pair)
            for a, b in _collinear(pieces, vertical):
                owner = _owner(pair, a, b, vertical, by_key, above)
                if vertical:
                    start, end = ((coord, a), (coord, b))
                else:
                    start, end = ((a, coord), (b, coord))
                yaw = _yaw(start, end)
                nx, nz = _normal(yaw)
                mx, mz = (start[0] + end[0]) / 2, (start[1] + end[1]) / 2
                left = _at(level, mx - nx * EPS, mz - nz * EPS)
                if left is None or left.key != owner:
                    start, end = end, start
                other = pair[1] if pair[0] == owner else pair[0]
                lines.append(Line(f"{prefix}{owner}|{other}", start, end, storey, _wall_kind(spec), (owner, other), "full",
                                  (), (), (End("free", P.q(0)), End("free", P.q(0)))))
    lines, more = _attach(lines, rooms, shared_specs, openings)
    wrong.extend(more)
    lines = trim_ends(lines, tables)
    return sorted(lines, key=lambda line: (line.storey, line.kind != "exterior", line.name)), wrong


def kind_of(quads: tuple, walls: dict[str, bool]) -> str | None:
    nw, ne, sw, se = quads
    occupied = sum(k != "" for k in quads)
    if occupied == 0 or (occupied == 4 and not any(walls.values())):
        return None
    if occupied == 1:
        return "outside"
    if occupied == 3:
        return "inside"
    if occupied == 2:
        if (nw != "" and se != "") or (ne != "" and sw != ""):
            return "cross"
        return "along" if len({k for k in quads if k}) == 1 else "tee"
    count = sum(walls.values())
    return {2: "along", 3: "tee"}.get(count, "cross")


def _post_box(kind: str, at, quads: tuple, walls: dict[str, bool], family: str, free_column: bool = False):
    x, z = at
    m = P.MEASURES[family]
    c = m.column if free_column else m.corner
    if kind in ("outside", "inside"):
        want = kind == "outside"
        index = next(i for i, k in enumerate(quads) if (k != "") == want)
        sx, sz = QUADRANTS[index] if kind == "outside" else tuple(-v for v in QUADRANTS[index])
        return (min(x, x + sx * c), min(z, z + sz * c), max(x, x + sx * c), max(z, z + sz * c))
    if kind == "cross":
        return (x - c, z - c, x + c, z + c)
    if kind == "tee":
        missing = next(name for name, wall in walls.items() if not wall)
        dx, dz = HALF_EDGES[missing]
        dx, dz = -dx, -dz
        if dx:
            return (min(x, x + dx * c), z - c, max(x, x + dx * c), z + c)
        return (x - c, min(z, z + dz * c), x + c, max(z, z + dz * c))
    return None


def vertices_of(rooms: list[Room], family: str = P.DEFAULT_FAMILY,
                colonnaded: frozenset[str] = frozenset(), shared=()) -> dict[tuple[int, tuple[Fraction, Fraction]], Vertex]:
    passages = {frozenset((s.a, s.b)) for s in shared if s.kind == "open"}
    out = {}
    for storey in sorted({r.storey for r in rooms}):
        level = [r for r in rooms if r.storey == storey]
        points = {p for r in level for p in ((r.x0, r.z0), (r.x1, r.z0), (r.x1, r.z1), (r.x0, r.z1))}
        for at in sorted(points):
            found = [_at(level, at[0] + sx * EPS, at[1] + sz * EPS) for sx, sz in QUADRANTS]
            quads = tuple(r.key if r else "" for r in found)
            nw, ne, sw, se = quads
            walls = {"n": nw != ne, "e": ne != se, "s": sw != se, "w": nw != sw}
            kind = kind_of(quads, walls)
            if kind is None:
                continue
            part = P.KITS[family].posts[kind]
            free_column = kind == "cross" and all(
                frozenset((quads[i], quads[j])) in passages
                for direction, (i, j) in HALF_EDGE_QUADS.items() if walls[direction])
            if kind == "cross" and not free_column and part == P.COLUMNS["square"]:
                part = P.KITS[family].posts["tee"]
            chosen = {r.columns for r in found if r is not None}
            if part == P.COLUMNS["square"] and len(chosen) == 1 and "" not in chosen:
                part = P.COLUMNS[chosen.pop()]
            through = kind in ("cross", "tee") and all(r is None or r.hall in colonnaded for r in found)
            if through:
                part = None
            box = _post_box(kind, at, quads, walls, family, free_column) if part is not None else None
            legs = _legs(at, quads) if kind == "inside" else _through_legs(at, walls, found) if through else ()
            out[(storey, at)] = Vertex(at, storey, kind, quads, box, legs, part if box is not None else None, through)
    return out


HALF_EDGE_QUADS = {"n": (0, 1), "e": (1, 3), "s": (2, 3), "w": (0, 2)}


def _through_legs(at, walls: dict[str, bool], found: list) -> tuple:
    x, z = at
    w = P.WALL_DEPTH
    face = _face(at, walls) if not all(walls.values()) else ()
    split = {name for name, (i, j) in HALF_EDGE_QUADS.items()
             if walls[name] and found[i] is not None and found[j] is not None and found[i].drop != found[j].drop}
    edges = tuple((axis, (x - w, z - w, x + w, z + w)) for axis, names in (("z", "ns"), ("x", "ew"))
                  if split & set(names))
    return face + edges


def _face(at, walls: dict[str, bool]) -> tuple:
    x, z = at
    missing = next(name for name, wall in walls.items() if not wall)
    dx, dz = HALF_EDGES[missing]
    w = P.WALL_DEPTH
    if dz:
        return (("x", (x - w, min(z, z - dz * w), x + w, max(z, z - dz * w))),)
    return (("z", (min(x, x - dx * w), z - w, max(x, x - dx * w), z + w)),)


def _legs(at, quads: tuple) -> tuple:
    x, z = at
    ex, ez = QUADRANTS[quads.index("")]
    w = P.WALL_DEPTH
    along_x = (min(x, x + ex * w), min(z, z - ez * w), max(x, x + ex * w), max(z, z - ez * w))
    along_z = (min(x, x - ex * w), min(z, z + ez * w), max(x, x - ex * w), max(z, z + ez * w))
    return (("x", along_x), ("z", along_z))


def _end_quads(line: Line, at_end: bool, kind: str) -> tuple:
    if kind not in ("outside", "inside"):
        return ()
    ux, uz = STEP[line.yaw]
    nx, nz = _normal(line.yaw)
    s = -1 if at_end else 1
    side = QUADRANTS.index((s * ux - nx, s * uz - nz))
    if kind == "outside":
        return tuple(line.name if i == side else "" for i in range(4))
    empty = QUADRANTS.index((-s * ux + nx, -s * uz + nz))
    return tuple("" if i == empty else line.name for i in range(4))


def run_vertices(lines: list[Line], family: str = P.DEFAULT_FAMILY) -> dict[tuple[int, tuple[Fraction, Fraction]], Vertex]:
    out = {}
    for line in lines:
        for at_end, node, end in ((False, line.start, line.ends[0]), (True, line.end, line.ends[1])):
            quads = _end_quads(line, at_end, end.kind)
            part = P.KITS[family].posts.get(end.kind)
            box = _post_box(end.kind, node, quads, {}, family) if part is not None else None
            out[(line.storey, node)] = Vertex(node, line.storey, end.kind, quads, box, (), part if box is not None else None)
    return out


def _names(pairs, prefix: str) -> list[str]:
    counts: dict[str, int] = {}
    for a, b in pairs:
        d = DIRECTIONS[_yaw(a, b)]
        counts[d] = counts.get(d, 0) + 1
    order: dict[str, list] = {}
    for idx, (a, b) in enumerate(pairs):
        order.setdefault(DIRECTIONS[_yaw(a, b)], []).append((a[1], a[0], idx))
    names = [""] * len(pairs)
    for d, rows in order.items():
        for n, (_, _, idx) in enumerate(sorted(rows)):
            names[idx] = f"{prefix}{d}" if counts[d] == 1 else f"{prefix}{d}-{n + 1}"
    return names


def _collinear(pieces: list, vertical: bool) -> list[tuple[Fraction, Fraction]]:
    spans = sorted({tuple(sorted((p[1], q[1]) if vertical else (p[0], q[0]))) for p, q, _ in pieces})
    out: list[list] = []
    for a, b in spans:
        if out and out[-1][1] == a:
            out[-1][1] = b
        else:
            out.append([a, b])
    return [(a, b) for a, b in out]


def _owner(pair, a, b, vertical: bool, by_key: dict, above: list[Room]) -> str:
    one, two = by_key[pair[0]], by_key[pair[1]]
    mid = (a + b) / 2

    def tall(r: Room) -> bool:
        if vertical:
            x = r.x0 + EPS if r.x0 >= (one.x1 if r is two else two.x1) - EPS else r.x1 - EPS
            return _at(above, x, mid) is not None
        z = r.z0 + EPS if r.z0 >= (one.z1 if r is two else two.z1) - EPS else r.z1 - EPS
        return _at(above, mid, z) is not None

    tall_one, tall_two = tall(one), tall(two)
    if tall_one != tall_two:
        return one.key if tall_one else two.key
    if one.drop != two.drop:
        return one.key if one.drop > two.drop else two.key
    if vertical:
        return one.key if one.x0 >= two.x1 - EPS else two.key
    return one.key if one.z1 <= two.z0 + EPS else two.key


def _attach(lines: list[Line], rooms: list[Room], shared_specs: list[Shared], openings: list[Opening]):
    wrong = []
    by_key = {r.key: r for r in rooms}
    out = []
    pending: dict[str, list[tuple[Aperture, Door | None]]] = {line.name: [] for line in lines}
    for o in openings:
        r = by_key[o.room]
        side = {"south": ((o.at, r.z1), True), "north": ((o.at, r.z0), True), "east": ((r.x1, o.at), False),
                "west": ((r.x0, o.at), False)}[o.side]
        (x, z), _ = side
        host = [line for line in lines if line.kind == "exterior" and line.storey == r.storey and o.room in line.rooms
                and DIRECTIONS[line.yaw] == o.side and line.has(x, z)]
        if not host:
            wrong.append(Diagnostic("opening_not_on_exterior", f"{o.room}/{o.side}", o.at, o.at, o.kind,
                                    f"{o.source} is not on an exterior wall of {o.room}"))
            continue
        line = host[0]
        door = Door(o.source, -1, o.hinge, False, o.opening) if o.kind == "door" else None
        pending[line.name].append((aperture(o.kind, line.along(x, z), o.span, o.source), door))
    for s in shared_specs:
        if s.kind not in ("door", "secret"):
            continue
        pair = tuple(sorted((s.a, s.b)))
        host = [line for line in lines if line.kind == s.kind and tuple(sorted(line.rooms)) == pair]
        if not host:
            wrong.append(Diagnostic("way_without_side", f"{s.a}|{s.b}", P.q(0), P.q(0), s.kind,
                                    f"{s.source} joins rooms that share no side"))
            continue
        line = host[0]
        vertical = line.start[0] == line.end[0]
        x, z = (line.start[0], s.at) if vertical else (s.at, line.start[1])
        if not line.has(x, z):
            wrong.append(Diagnostic("aperture_outside_run", line.name, s.at, s.at, s.kind,
                                    f"{s.source} is not on the side {line.name}"))
            continue
        swing = -1 if (s.swing_into or line.rooms[0]) == line.rooms[0] else 1
        pending[line.name].append((aperture(s.kind, line.along(x, z), s.span, s.source),
                                   Door(s.source, swing, s.hinge, s.kind == "secret")))
    for line in lines:
        rows = sorted(pending[line.name], key=lambda r: r[0].start)
        out.append(Line(line.name, line.start, line.end, line.storey, line.kind, line.rooms, line.shell,
                        tuple(a for a, _ in rows), tuple(d for _, d in rows if d is not None), line.ends,
                        line.loop))
    return out, wrong


def band(line: Line, t0: Fraction | None = None, t1: Fraction | None = None, depth: Fraction = P.WALL_DEPTH):
    t0 = P.q(0) if t0 is None else t0
    t1 = line.length if t1 is None else t1
    ux, uz = STEP[line.yaw]
    nx, nz = _normal(line.yaw)
    pts = []
    for t in (t0, t1):
        for zz in (-depth, P.q(0)):
            pts.append((line.start[0] + ux * t + nx * zz, line.start[1] + uz * t + nz * zz))
    xs, zs = [p[0] for p in pts], [p[1] for p in pts]
    return min(xs), min(zs), max(xs), max(zs)


def _area(a, b) -> bool:
    return min(a[2], b[2]) - max(a[0], b[0]) > EPS and min(a[3], b[3]) - max(a[1], b[1]) > EPS


def tables_of(table: dict) -> dict[int, dict]:
    out: dict[int, dict] = {}
    for (storey, at), v in table.items():
        out.setdefault(storey, {})[at] = v
    return out


def trim_ends(lines: list[Line], tables: dict[int, dict]) -> list[Line]:
    out = []
    for line in lines:
        table = tables[line.storey]
        ends = []
        for at_end, node in ((False, line.start), (True, line.end)):
            vertex = table.get(node)
            blocks = vertex.blocks(line.yaw) if vertex is not None else []
            ends.append(End(vertex.kind if vertex is not None else "free", _trim(line, blocks, at_end)))
        out.append(Line(line.name, line.start, line.end, line.storey, line.kind, line.rooms, line.shell, line.apertures,
                        line.doors, (ends[0], ends[1]), line.loop))
    return out


def _trim(line: Line, obstacles: list, at_end: bool) -> Fraction:
    length = line.length
    probe = P.q(2) if length > 4 else length / 2
    strip = band(line, length - probe, length) if at_end else band(line, P.q(0), probe)
    margin = P.q(0)
    for ob in obstacles:
        if not _area(strip, ob):
            continue
        ux, uz = STEP[line.yaw]
        corners = [(ob[0], ob[1]), (ob[2], ob[3])]
        if at_end:
            reach = min((c[0] - line.start[0]) * ux + (c[1] - line.start[1]) * uz for c in corners)
            margin = max(margin, length - reach)
        else:
            reach = max((c[0] - line.start[0]) * ux + (c[1] - line.start[1]) * uz for c in corners)
            margin = max(margin, reach)
    return margin
