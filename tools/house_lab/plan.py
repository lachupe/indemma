from __future__ import annotations

import math
from dataclasses import dataclass, field
from fractions import Fraction

from tools.house_lab import parts as P
from tools.house_lab.wall_fit import Aperture, Fit, aperture, fit_run

SCHEMA = 1
ROUND = 4


@dataclass(frozen=True)
class Run:
    name: str
    start: tuple[Fraction, Fraction]
    end: tuple[Fraction, Fraction]
    apertures: tuple[Aperture, ...] = ()
    ends: tuple[bool, bool] = (True, True)

    @property
    def length(self) -> Fraction:
        dx, dz = self.end[0] - self.start[0], self.end[1] - self.start[1]
        return abs(dx) + abs(dz)

    @property
    def yaw(self) -> float:
        dx, dz = float(self.end[0] - self.start[0]), float(self.end[1] - self.start[1])
        return float(round(math.degrees(math.atan2(-dz, dx))) % 360)


@dataclass(frozen=True)
class Fixture:
    key: str
    about: str
    runs: tuple[Run, ...]
    size: tuple[Fraction, Fraction] = (P.q(0), P.q(0))
    roof: str = ""
    porch: str = ""
    chimney: tuple[str, Fraction] | None = None
    detail: tuple[str, Fraction] | None = None
    lamp: tuple[str, Fraction] | None = None
    pivot: tuple[Fraction, Fraction] = (P.q(0), P.q(0))
    tags: tuple[str, ...] = field(default=())


def rectangle(width: Fraction, depth: Fraction, openings: dict[str, list[Aperture]]) -> tuple[Run, ...]:
    corners = {"south": ((P.q(0), depth), (width, depth)), "east": ((width, depth), (width, P.q(0))),
               "north": ((width, P.q(0)), (P.q(0), P.q(0))), "west": ((P.q(0), P.q(0)), (P.q(0), depth))}
    return tuple(Run(name, a, b, tuple(openings.get(name, ()))) for name, (a, b) in corners.items())


def _cottage() -> Fixture:
    w = d = P.CELL
    door = aperture("door", w / 2, 4, "way:south (fixture door)")
    openings = {
        "south": [door],
        "east": [aperture("window", d / 2, 4, "window:east")],
        "west": [aperture("window", d / 2, 4, "window:west")],
        "north": [aperture("window", P.q(4), 4, "window:north-1"), aperture("window", P.q(12), 4, "window:north-2")],
    }
    return Fixture("cottage", "1x1 cottage: door south, ridge east-west, porch, chimney, sign", rectangle(w, d, openings),
                   size=(w, d), roof="x", porch="south", chimney=("north", P.q(11)), detail=("south", P.q("11.4")),
                   lamp=("south", P.q(13)), pivot=(w / 2, d), tags=("stage1",))


def _wall(key: str, about: str, openings: list[Aperture], ends=(False, False), length=None) -> Fixture:
    length = P.CELL if length is None else P.q(length)
    run = Run("south", (P.q(0), P.q(0)), (length, P.q(0)), tuple(openings), ends)
    return Fixture(key, about, (run,), size=(length, P.q(0)), pivot=(length / 2, P.q(0)), tags=("stage2",))


def fixtures() -> dict[str, Fixture]:
    rows = [
        _cottage(),
        _wall("wall16-solid", "16-unit solid wall", []),
        _wall("wall16-centred", "16-unit wall, centred 4-unit door surround", [aperture("door", 8, 4, "way:south")]),
        _wall("wall16-gate", "16-unit wall, centred 4.4 reserved span (gate)", [aperture("door", 8, "4.4", "way:south")]),
        _wall("wall16-offset", "16-unit wall, displaced entrance at 11", [aperture("door", 11, 4, "way:south")]),
        _wall("wall16-windows", "16-unit wall, two windows",
              [aperture("window", 6, 4, "window:1"), aperture("window", 10, 4, "window:2")]),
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
    ]
    return {f.key: f for f in rows}


def _rot(heading: float, x: float, z: float) -> tuple[float, float]:
    a = math.radians(heading)
    c, s = round(math.cos(a), 12), round(math.sin(a), 12)
    return c * x + s * z, -s * x + c * z


class Builder:
    def __init__(self, fixture: Fixture, heading: int, variants: dict[str, str], detail: bool):
        self.fixture = fixture
        self.heading = heading % 360
        self.variants = variants
        self.detail = detail
        self.placements: list[dict] = []
        self.sockets: list[dict] = []
        self.markers: list[dict] = []

    def world(self, x: float, y: float, z: float) -> list[float]:
        px, pz = float(self.fixture.pivot[0]), float(self.fixture.pivot[1])
        wx, wz = _rot(self.heading, x - px, z - pz)
        return [round(wx, ROUND), round(y, ROUND), round(wz, ROUND)]

    def add(self, key: str, part: str, shape: str, role: str, layer: str, source: dict, centre, size, yaw: float = 0.0,
            pitch: float = 0.0, variant: str = "block") -> None:
        self.placements.append({
            "key": key, "part": part, "variant": variant, "shape": shape, "role": role, "layer": layer, "source": source,
            "local": {"origin": [round(float(v), ROUND) for v in centre], "yaw": round(yaw % 360, ROUND), "pitch": round(pitch, ROUND)},
            "origin": self.world(*[float(v) for v in centre]), "yaw": round((yaw + self.heading) % 360, ROUND),
            "pitch": round(pitch, ROUND), "size": [round(float(v), ROUND) for v in size],
        })

    def run_point(self, run: Run, t: float, z: float) -> tuple[float, float]:
        sx, sz = float(run.start[0]), float(run.start[1])
        a = math.radians(run.yaw)
        ux, uz = round(math.cos(a), 12), round(-math.sin(a), 12)
        nx, nz = round(math.sin(a), 12), round(math.cos(a), 12)
        return sx + ux * t + nx * z, sz + uz * t + nz * z

    def box_on_run(self, run: Run, key: str, part: str, role: str, layer: str, source: dict, t0: float, t1: float,
                   z0: float, z1: float, y0: float, y1: float, variant: str = "block") -> None:
        if t1 - t0 <= 1e-9 or z1 - z0 <= 1e-9 or y1 - y0 <= 1e-9:
            return
        cx, cz = self.run_point(run, (t0 + t1) / 2, (z0 + z1) / 2)
        self.add(key, part, "box", role, layer, source, (cx, (y0 + y1) / 2, cz), (t1 - t0, y1 - y0, z1 - z0), run.yaw,
                 variant=variant)


def _segment_solids(b: Builder, run: Run, result: Fit, index: int) -> None:
    seg = result.segments[index]
    part = P.PARTS[seg.part]
    low = float(P.CORNER) if run.ends[0] else 0.0
    high = float(run.length - P.CORNER) if run.ends[1] else float(run.length)
    t0, t1 = max(float(seg.start), low), min(float(seg.end), high)
    base = f"{run.name}/{float(seg.start):g}-{float(seg.end):g}"
    variant = b.variants.get(base, part.variants[0])
    if variant not in part.variants:
        raise ValueError(f"{base}: {seg.part} has no variant {variant} (has {', '.join(part.variants)})")
    source = {"run": run.name, "interval": [float(seg.start), float(seg.end)], "part": seg.part, "from": seg.source,
              "rule": "reserved aperture" if part.opening else ("fill bay" if part.length else "residual infill")}
    depth, skin, top = float(P.WALL_DEPTH), float(P.SKIN), float(P.STOREY)
    b.markers.append({"key": f"{base}/joint", "kind": "joint", "at": b.world(*_xyz(b.run_point(run, float(seg.start), 0.0), 0.0))})
    b.add(f"{base}/anchor", seg.part, "anchor", "anchor", "walls", source,
          _xyz(b.run_point(run, float(seg.start + seg.end) / 2, 0.0), 0.0), (float(seg.width), 0.0, 0.0), run.yaw,
          variant=variant)
    if part.opening is None:
        b.box_on_run(run, f"{base}/exterior", seg.part, "exterior", "walls", source, t0, t1, -skin, 0.0, 0.0, top, variant)
        b.box_on_run(run, f"{base}/interior", seg.part, "interior", "walls", source, t0, t1, -depth, -skin, 0.0, top, variant)
        if variant == "beam":
            b.box_on_run(run, f"{base}/beam", seg.part, "exterior", "walls", source, t0, t1, 0.0, 0.2, top * 0.5 - 0.15,
                         top * 0.5 + 0.15, variant)
        return
    o = part.opening
    mid = float(seg.start + seg.end) / 2
    c0, c1 = mid - float(o.clear) / 2, mid + float(o.clear) / 2
    sill, head = float(o.sill), float(o.head)
    proj = float(part.projection[0]) if variant != "deep" else float(part.projection[0]) * 2
    b.box_on_run(run, f"{base}/jamb-left", seg.part, "frame", "walls", source, t0, c0, -depth, proj, 0.0, top, variant)
    b.box_on_run(run, f"{base}/jamb-right", seg.part, "frame", "walls", source, c1, t1, -depth, proj, 0.0, top, variant)
    b.box_on_run(run, f"{base}/lintel", seg.part, "frame", "walls", source, c0, c1, -depth, proj, head, top, variant)
    b.box_on_run(run, f"{base}/sill", seg.part, "frame", "walls", source, c0, c1, -depth, proj, 0.0, sill, variant)
    b.box_on_run(run, f"{base}/clear", seg.part, "clear", "walls", source, c0, c1, -depth, 0.0, sill, head, variant)
    if part.family == "aperture" and sill == 0.0:
        b.box_on_run(run, f"{base}/threshold", seg.part, "solid", "floor", source, c0 - 0.2, c1 + 0.2, proj, proj + 0.8,
                     0.0, 0.15, variant)
        b.box_on_run(run, f"{base}/approach", seg.part, "reserve", "reserve", dict(source, rule="clear approach"),
                     c0, c1, proj + 0.8, proj + 3.8, 0.15, head)
    else:
        b.box_on_run(run, f"{base}/shutter-swing-left", seg.part, "reserve", "reserve", dict(source, rule="shutter swing"),
                     c0 - float(o.clear) / 2, c0, proj, proj + float(o.clear) / 2, sill, head)
        b.box_on_run(run, f"{base}/shutter-swing-right", seg.part, "reserve", "reserve", dict(source, rule="shutter swing"),
                     c1, c1 + float(o.clear) / 2, proj, proj + float(o.clear) / 2, sill, head)


def _xyz(point: tuple[float, float], y: float) -> tuple[float, float, float]:
    return point[0], y, point[1]


def _corner(b: Builder, run: Run) -> None:
    if not run.ends[0]:
        return
    c, top = float(P.CORNER), float(P.STOREY)
    source = {"run": run.name, "interval": [0.0, c], "part": "corner_post", "from": f"{run.name}/start",
              "rule": "a run owns the corner at its start"}
    b.box_on_run(run, f"{run.name}/corner", "corner_post", "solid", "walls", source, 0.0, c, -c, 0.0, 0.0, top)
    b.markers.append({"key": f"{run.name}/corner-axes", "kind": "axes", "at": b.world(*_xyz(b.run_point(run, 0.0, 0.0), 0.0)),
                      "yaw": (run.yaw + b.heading) % 360})


def _roof(b: Builder) -> None:
    f = b.fixture
    if not f.roof:
        return
    w, d = (float(f.size[0]), float(f.size[1])) if f.roof == "x" else (float(f.size[1]), float(f.size[0]))
    half, top = d / 2, float(P.STOREY)
    rise = float(P.RISE) * half / (float(P.CELL) / 2)
    slope = math.atan2(rise, half)
    eave, verge, thick = float(P.EAVE), float(P.VERGE), float(P.ROOF_THICK)
    run_len = (half + eave) / math.cos(slope)

    def place(key, part, shape, role, layer, source, centre, size, yaw=0.0, pitch=0.0):
        x, y, z = centre
        if f.roof == "z":
            x, z = z, w - x
            yaw += 90.0
        b.add(key, part, shape, role, layer, source, (x, y, z), size, yaw, pitch)

    for side, sign in (("south", 1.0), ("north", -1.0)):
        ez = half + sign * (half + eave)
        ey = top - eave * math.tan(slope)
        rz, ry = half, top + rise
        cz = (ez + rz) / 2 + sign * math.sin(slope) * thick / 2
        cy = (ey + ry) / 2 + math.cos(slope) * thick / 2
        source = {"rule": "roof plane over the footprint", "side": side, "span": d, "rise": round(rise, ROUND),
                  "pitch_deg": round(math.degrees(slope), ROUND)}
        place(f"roof/plane-{side}", "roof_plane", "box", "cutaway", "roof", source, (w / 2, cy, cz),
              (w + 2 * verge, thick, run_len), 0.0 if sign > 0 else 180.0, math.degrees(slope))
        b.markers.append({"key": f"roof/eave-{side}", "kind": "line",
                          "at": b.world(*_line_point(f, w / 2, ey, ez)), "length": w + 2 * verge})
    for end, x in (("west", float(P.WALL_DEPTH) / 2), ("east", w - float(P.WALL_DEPTH) / 2)):
        place(f"roof/gable-{end}", "gable", "prism", "cutaway", "roof", {"rule": "gable closes the end triangle", "end": end},
              (x, top + rise / 2, half), (d, rise, float(P.WALL_DEPTH)), 90.0)
    place("roof/ridge", "ridge", "box", "cutaway", "roof", {"rule": "ridge caps the peak", "axis": f.roof},
          (w / 2, top + rise + float(P.RIDGE_SIZE) / 2, half), (w + 2 * verge, float(P.RIDGE_SIZE), float(P.RIDGE_SIZE)))
    b.markers.append({"key": "roof/ridge-line", "kind": "line", "at": b.world(*_line_point(f, w / 2, top + rise, half)),
                      "length": w + 2 * verge})
    if f.chimney:
        side, along = f.chimney
        cz = half - d / 4 if side == "north" else half + d / 4
        x = float(along)
        roof_y = top + rise * (1 - abs(cz - half) / half)
        b.sockets.append({"key": "roof/chimney", "purpose": "chimney", "at": b.world(*_line_point(f, x, roof_y, cz)),
                          "source": {"rule": "chimney socket on the roof plane", "side": side, "along": x}})
        place("roof/chimney", "chimney", "box", "cutaway", "roof", {"rule": "chimney stands on its socket", "socket": "roof/chimney"},
              (x, (top + top + rise + 1.2) / 2, cz), (1.2, rise + 1.2, 1.2))


def _line_point(f: Fixture, x: float, y: float, z: float) -> tuple[float, float, float]:
    if f.roof == "z":
        return z, y, float(f.size[1]) - x
    return x, y, z


def _floor(b: Builder) -> None:
    f = b.fixture
    w, d = float(f.size[0]), float(f.size[1])
    if d <= 0:
        b.add("floor/strip", "floor", "box", "solid", "floor", {"rule": "ground strip under a lone wall"},
              (w / 2, -float(P.FLOOR_DEPTH) / 2, -1.0), (w, float(P.FLOOR_DEPTH), 6.0))
        return
    b.add("floor/storey-0", "floor", "box", "solid", "floor", {"rule": "finished floor over the footprint", "storey": 0},
          (w / 2, -float(P.FLOOR_DEPTH) / 2, d / 2), (w, float(P.FLOOR_DEPTH), d))
    b.markers.append({"key": "footprint", "kind": "outline", "at": [b.world(x, 0.0, z) for x, z in ((0, 0), (w, 0), (w, d), (0, d))]})


def _porch(b: Builder, runs: dict[str, Run], fits: dict[str, Fit]) -> None:
    f = b.fixture
    if not f.porch:
        return
    run = runs[f.porch]
    doors = [s for s in fits[run.name].segments if P.PARTS[s.part].family == "aperture" and P.PARTS[s.part].opening.sill == 0]
    door = doors[0]
    mid = float(door.start + door.end) / 2
    width, depth, top = 6.0, 3.0, float(P.STOREY)
    source = {"rule": "porch on the door's true centre", "door": f"{run.name}/{float(door.start):g}-{float(door.end):g}"}
    t0, t1 = mid - width / 2, mid + width / 2
    b.box_on_run(run, "porch/envelope", "porch", "reserve", "reserve", dict(source, rule="porch envelope"), t0, t1, 0.2, depth,
                 0.0, top)
    b.box_on_run(run, "porch/deck", "porch", "solid", "floor", source, t0, t1, 1.0, depth, 0.0, 0.2)
    for name, t in (("left", t0 + 0.2), ("right", t1 - 0.2)):
        b.box_on_run(run, f"porch/post-{name}", "post", "solid", "porch", source, t - 0.2, t + 0.2, depth - 0.4, depth, 0.2,
                     top - 1.1)
    lean = math.atan2(0.6, depth)
    cx, cz = b.run_point(run, mid, depth / 2 + 0.1)
    b.add("porch/roof", "lean_to", "box", "cutaway", "roof", dict(source, rule="lean-to over the porch"),
          (cx, top - 0.9, cz), (width + 0.4, 0.2, depth / math.cos(lean) + 0.4), run.yaw, math.degrees(lean))


def _detail(b: Builder, runs: dict[str, Run]) -> None:
    f = b.fixture
    if f.lamp:
        run = runs[f.lamp[0]]
        x, z = b.run_point(run, float(f.lamp[1]), 6.0)
        b.add("street/lamp", "lamp", "box", "reserve", "reserve", {"rule": "street lamp position kept clear", "run": run.name},
              (x, 2.0, z), (0.6, 4.0, 0.6), run.yaw)
    if f.detail and b.detail:
        run = runs[f.detail[0]]
        t = float(f.detail[1])
        b.sockets.append({"key": "detail/sign", "purpose": "sign bracket", "at": b.world(*_xyz(b.run_point(run, t, 0.0), 3.4)),
                          "source": {"run": run.name, "along": t}})
        x, z = b.run_point(run, t, 0.9)
        b.add("detail/sign", "sign_board", "box", "detail", "detail", {"rule": "removable detail on its socket", "socket": "detail/sign"},
              (x, 3.0, z), (1.4, 0.7, 0.1), run.yaw + 90.0)


def build(fixture: Fixture, heading: int = 0, variants: dict[str, str] | None = None, detail: bool = True) -> dict:
    b = Builder(fixture, heading, dict(variants or {}), detail)
    runs = {r.name: r for r in fixture.runs}
    fits = {r.name: fit_run(r.name, r.length, list(r.apertures), r.ends) for r in fixture.runs}
    diagnostics = [d.row() for r in fixture.runs for d in fits[r.name].diagnostics]
    run_rows = []
    for r in fixture.runs:
        result = fits[r.name]
        sx, sz = float(r.start[0]), float(r.start[1])
        ex, ez = float(r.end[0]), float(r.end[1])
        run_rows.append({"key": r.name, "length": float(r.length), "yaw": (r.yaw + b.heading) % 360,
                         "start": b.world(sx, 0.0, sz), "end": b.world(ex, 0.0, ez), "ends": list(r.ends),
                         "segments": [{"start": float(s.start), "end": float(s.end), "part": s.part, "from": s.source}
                                      for s in result.segments]})
        if result.ok:
            _corner(b, r)
            for i in range(len(result.segments)):
                _segment_solids(b, r, result, i)
    if not diagnostics:
        _floor(b)
        _roof(b)
        _porch(b, runs, fits)
        _detail(b, runs)
    b.markers.append({"key": "pivot", "kind": "pivot", "at": b.world(float(fixture.pivot[0]), 0.0, float(fixture.pivot[1]))})
    return {
        "schema": SCHEMA, "fixture": fixture.key, "about": fixture.about, "heading": b.heading,
        "variants": dict(sorted(b.variants.items())), "detail": detail,
        "inputs": {"cell": float(P.CELL), "level": float(P.LEVEL), "storey": float(P.STOREY), "rise": float(P.RISE),
                   "wall_depth": float(P.WALL_DEPTH), "corner": float(P.CORNER), "folk": P.FOLK["folk"]},
        "runs": run_rows, "diagnostics": diagnostics,
        "placements": sorted(b.placements, key=lambda p: p["key"]),
        "sockets": sorted(b.sockets, key=lambda s: s["key"]),
        "markers": sorted(b.markers, key=lambda m: m["key"]),
    }
