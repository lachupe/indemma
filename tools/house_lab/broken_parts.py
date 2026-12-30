from __future__ import annotations

import math
import sys
from itertools import pairwise
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from tools.house_lab import part_mesh
from tools.house_lab.log_parts import CORE, FINE, MIDDLE, Shape

FOLDER = ROOT / "assets" / "house_parts" / "homestead"
EAVE_OUT, RIDGE_LOW, RIDGE_TOP, SHOULDER, EAVE_IN, BELLY = (-3.461, -0.219), (-0.3, 3.336), (0.0, 3.569), 0.3, (-3.26, -0.4), (0.0, 3.221)
TORN_AT_END = 0.85


def plank(made: Shape, place, ws, starts, ends, deep: tuple[float, float], tone: float, level: float, tint=(1.0, 1.0, 1.0)) -> None:
    """One closed board in its own frame: u along the grain, w across, t through; `starts` and `ends` give each line across its own length, so a broken end is jagged."""
    zero = np.array(place(0.0, 0.0, 0.0))
    along, across, through = (np.array(place(*step)) - zero for step in ((1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)))
    drift = made.rng.uniform(0.0, 4.0)

    def face(spots, way, shade=1.0):
        points = [np.array(place(*spot)) for spot in spots]
        normal = sum((np.cross(b - points[0], c - points[0]) for b, c in pairwise(points[1:])), np.zeros(3))
        normal = normal if normal @ way >= 0 else -normal
        colour = tuple(tone * shade * t for t in tint)
        made.flat(points, normal, colour, level, [(u + drift, w + t + drift) for u, w, t in spots])

    near, far = deep
    for i in range(len(ws) - 1):
        a, b = ws[i], ws[i + 1]
        for t, way in ((near, -through), (far, through)):
            face([(starts[i], a, t), (starts[i + 1], b, t), (ends[i + 1], b, t), (ends[i], a, t)], way)
        face([(starts[i], a, near), (starts[i + 1], b, near), (starts[i + 1], b, far), (starts[i], a, far)], -along, 0.8)
        face([(ends[i], a, near), (ends[i + 1], b, near), (ends[i + 1], b, far), (ends[i], a, far)], along, 1.12)
    for i, way in ((0, -across), (len(ws) - 1, across)):
        face([(starts[i], ws[i], near), (ends[i], ws[i], near), (ends[i], ws[i], far), (starts[i], ws[i], far)], way, 0.85)


def splinters(rng, ws, about: float, reach: float) -> list[float]:
    """The jagged line of a break: a long splinter beside a deep bite, never level."""
    high = rng.randrange(len(ws))
    return [about + (reach if i == high else rng.uniform(-reach, reach * 0.35)) for i in range(len(ws))]


def broken_board_wall(name: str) -> Shape:
    made = Shape(name)
    rng = made.rng
    x, tops = -1.0, []
    stand = lambda u, w, t: (w, u, t)
    peak = rng.uniform(-0.5, 0.5)
    while x < 0.98:
        wide = min(rng.uniform(0.19, 0.3), 1.0 - x)
        wide = 1.0 - x if 1.0 - x - wide < 0.1 else wide
        a, b = x + 0.007, x + wide - 0.007
        ws = [a, a + (b - a) * rng.uniform(0.2, 0.45), a + (b - a) * rng.uniform(0.55, 0.8), b]
        about = -0.62 + 0.3 * math.sin((x + peak) * 2.6) + rng.uniform(-0.25, 0.2) + (rng.uniform(0.5, 0.95) if rng.random() < 0.14 else 0.0)
        top = splinters(rng, ws, about, rng.uniform(0.1, 0.24))
        low = -1.2 + rng.uniform(-0.03, 0.03)
        plank(made, stand, ws, [low] * 4, top, (-0.02, rng.uniform(0.035, 0.065)), rng.uniform(0.74, 1.0), MIDDLE)
        tops.append((x, x + wide, min(top)))
        x += wide
    marks = [-1.0, -0.6, -0.2, 0.2, 0.6, 1.0]
    under = [min(top for lo, hi, top in tops if hi >= a - 0.4 and lo <= a + 0.4) - 0.06 for a in marks]
    plank(made, stand, marks, [-1.2] * len(marks), under, (-0.1, 0.03), 0.8, CORE)
    return made


class Ground:
    CELL = 0.05

    def __init__(self):
        self.held: dict[tuple[int, int], float] = {}

    def spots(self, x, z, yaw, long, wide):
        ahead, side = (math.cos(yaw), math.sin(yaw)), (-math.sin(yaw), math.cos(yaw))
        for u in np.linspace(-long / 2, long / 2, int(long / self.CELL) + 2):
            for w in np.linspace(-wide / 2, wide / 2, int(wide / self.CELL) + 2):
                at = (round((x + ahead[0] * u + side[0] * w) / self.CELL), round((z + ahead[1] * u + side[1] * w) / self.CELL))
                yield float(u), at

    def lay(self, x, z, yaw, long, wide, thick) -> tuple[float, float]:
        """Where a stick comes to rest on what lies there: the height of its middle and its rise along itself."""
        under = [(u, self.held.get(at, -0.015)) for u, at in self.spots(x, z, yaw, long, wide)]
        rise = min(np.linspace(-0.22, 0.22, 45), key=lambda r: max(h - r * u for u, h in under))
        middle = max(h - rise * u for u, h in under)
        for u, at in self.spots(x, z, yaw, long, wide):
            self.held[at] = max(self.held.get(at, -0.015), middle + rise * u + thick)
        return middle, float(rise)


def lying(ground: Ground, x, z, yaw, long, wide, thick):
    middle, rise = ground.lay(x, z, yaw, long, wide, thick)
    tilt = math.atan(rise)
    ahead = np.array((math.cos(yaw) * math.cos(tilt), math.sin(tilt), math.sin(yaw) * math.cos(tilt)))
    side = np.array((-math.sin(yaw), 0.0, math.cos(yaw)))
    up = np.cross(side, ahead)
    start = np.array((x, middle - 0.005, z))
    return lambda u, w, t: tuple(start + ahead * u + side * w + up * t)


def fallen_boards(name: str) -> Shape:
    made = Shape(name)
    rng, ground = made.rng, Ground()

    def stick(x, z, yaw, long, wide, thick, tone, level):
        ws = [-wide / 2, -wide / 6, wide / 5, wide / 2]
        first, last = splinters(rng, ws, -long / 2 + 0.08, 0.14), splinters(rng, ws, long / 2 - 0.08, 0.14)
        plank(made, lying(ground, x, z, yaw, long, wide, thick), ws, first, last, (0.0, thick), tone, level)

    for i in range(3):
        stick(-0.6 + 0.6 * i + rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.55), rng.uniform(-0.45, 0.45) + (1.3 if i == 1 else 0.0), rng.uniform(1.2, 1.7), 0.15, 0.13, rng.uniform(0.6, 0.75), CORE)
    for i in range(11):
        stick(-0.85 + 1.7 * (i % 4) / 3 + rng.uniform(-0.2, 0.2), rng.uniform(-0.55, 1.0), rng.uniform(-0.8, 0.8), rng.uniform(0.7, 1.4), rng.uniform(0.18, 0.27), 0.045, rng.uniform(0.7, 1.0), MIDDLE)
    return made


def broken_timber(name: str) -> Shape:
    made = Shape(name)
    rng = made.rng
    ws = [-0.1, -0.04, 0.03, 0.1]
    ends = splinters(rng, ws, 0.86, 0.14)
    plank(made, lambda u, w, t: (u, w, t), ws, [-1.0] * 4, ends, (-0.08, 0.08), rng.uniform(0.62, 0.8), CORE)
    return made


def joined(mesh: dict) -> list[np.ndarray]:
    """The separate closed pieces of a mesh, each as its triangles."""
    spots: dict[tuple, int] = {}
    same = np.array([spots.setdefault(tuple(p), i) for i, p in enumerate(np.round(mesh["vertices"] / 1e-4).astype(int))])
    root = list(range(len(same)))

    def find(a):
        while root[a] != a:
            root[a] = root[root[a]]
            a = root[a]
        return a

    for a, b, c in same[mesh["triangles"]]:
        root[find(b)] = find(a)
        root[find(c)] = find(a)
    groups: dict[int, list] = {}
    for triangle in mesh["triangles"]:
        groups.setdefault(find(same[triangle[0]]), []).append(triangle)
    return [np.array(each) for each in groups.values()]


def torn_core(made: Shape, lo: float, hi: float, hand: float, tone, edge) -> None:
    outer = lambda c: RIDGE_LOW[1] - (c - SHOULDER) * (RIDGE_LOW[1] - EAVE_OUT[1]) / (-EAVE_OUT[0] - SHOULDER)
    inner = lambda c: BELLY[1] - c * (BELLY[1] - EAVE_IN[1]) / -EAVE_IN[0]
    shape = lambda c: [EAVE_OUT, RIDGE_LOW, RIDGE_TOP, (SHOULDER, RIDGE_LOW[1]), (c, outer(c)), (c, inner(c)), BELLY, EAVE_IN]
    caps = ((0, 1, 6), (0, 6, 7), (1, 2, 6), (2, 3, 6), (3, 4, 5), (3, 5, 6))
    spot = lambda x, p: (x, p[1], hand * p[0])
    flat = lambda points, out: made.flat(points, out, tone, CORE, [(p[0], p[1] + abs(p[2])) for p in points])
    stations = [(x, shape(c)) for x, c in edge]
    area = sum(a[0] * b[1] - b[0] * a[1] for a, b in pairwise(stations[0][1] + stations[0][1][:1]))
    for (x0, low), (x1, high) in pairwise(stations):
        for k in range(len(low)):
            a, b, c, d = low[k], low[(k + 1) % 8], high[(k + 1) % 8], high[k]
            out = math.copysign(1.0, area) * (b[1] - a[1]), math.copysign(1.0, area) * (a[0] - b[0])
            points = [spot(x0, a), spot(x0, b), spot(x1, c), spot(x1, d)]
            for three in (points[:3], [points[0], points[2], points[3]]):
                p, q, r = (np.array(v) for v in three)
                normal = np.cross(q - p, r - p)
                flat(three, normal if normal @ np.array((0.0, out[1], hand * out[0])) >= 0 else -normal)
    for x, points, way in ((lo, stations[0][1], -1.0), (hi, stations[-1][1], 1.0)):
        for three in caps:
            flat([spot(x, points[k]) for k in three], (way, 0.0, 0.0))


def torn_thatch(name: str, whole: str, hand: float) -> Shape:
    """A thatch of the homestead with one slope fallen: what lies on the standing side as it was, its body torn past the ridge and straw hanging from the tear.
    `hand` is the side of z that fell."""
    made = Shape(name)
    rng = made.rng
    mesh = part_mesh.read(FOLDER / f"{whole}.glb")[0]
    points, normals, tones, coords = mesh["vertices"], mesh["normals"], mesh["tones"], mesh["coords"]
    core, straw = None, []
    for piece in joined(mesh):
        used = np.unique(piece)
        if tones[used, 3].min() > 0.99:
            core = used
            continue
        if (hand * points[used, 2]).max() <= 0.65:
            for triangle in piece:
                ids = [made.vertex(points[i], normals[i], tuple(tones[i, :3]), float(tones[i, 3]), tuple(coords[i])) for i in triangle]
                made.faces.append(tuple(ids))
            straw.append(used)
    lo, hi = float(points[core, 0].min()), float(points[core, 0].max())
    count = max(3, round((hi - lo) / 0.25))
    edge = [(lo + (hi - lo) * i / count, TORN_AT_END if i in (0, count) else rng.uniform(0.66, 0.86) if i % 2 else rng.uniform(0.92, 1.25)) for i in range(count + 1)]
    torn_core(made, lo, hi, hand, tuple(tones[core, :3].mean(0)), edge)
    hay = np.concatenate([tones[used, :3] for used in straw]).mean(0)
    for x, c in edge[1:-1]:
        for _ in range(3):
            at = x + rng.uniform(-0.1, 0.1)
            top = 3.336 - (c - 0.3) * 1.125
            root = [np.array((at - 0.06, top - 0.08, hand * (c - 0.2))), np.array((at + 0.06, top - 0.06, hand * (c - 0.18))), np.array((at, top + 0.04, hand * (c - 0.22)))]
            tip = np.array((at + rng.uniform(-0.12, 0.12), top - rng.uniform(0.3, 0.7), hand * (c + rng.uniform(0.02, 0.3))))
            tone = tuple(hay * rng.uniform(0.75, 1.0))
            level = MIDDLE if rng.random() < 0.6 else FINE
            middle = (sum(root) + tip) / 4
            for three in ((root[0], root[1], root[2]), (root[0], root[1], tip), (root[1], root[2], tip), (root[2], root[0], tip)):
                normal = np.cross(three[1] - three[0], three[2] - three[0])
                normal = normal if normal @ (sum(three) / 3 - middle) >= 0 else -normal
                made.flat(three, normal, tone, level, [(p[0], p[1] + p[2]) for p in three])
    return made


def parts() -> dict[str, Shape]:
    made = [broken_board_wall(f"board-wall-broken-{each}") for each in "abc"]
    made += [fallen_boards(f"fallen-boards-{each}") for each in "abc"]
    made += [broken_timber(f"timber-broken-{each}") for each in "ab"]
    made += [torn_thatch("thatch-run-wide-torn-a", "thatch-run-wide-a", 1.0), torn_thatch("thatch-run-wide-torn-b", "thatch-run-wide-b", 1.0),
             torn_thatch("thatch-gable-wide-torn", "thatch-gable-wide", 1.0), torn_thatch("thatch-gable-wide-torn-far", "thatch-gable-wide", -1.0)]
    return {each.name: each for each in made}


def main() -> None:
    for name, shape in parts().items():
        path = FOLDER / f"{name}.glb"
        part = path.with_suffix(".new")
        part.write_bytes(shape.glb())
        part.replace(path)
        mesh = part_mesh.read(path)
        levels = np.concatenate([each["tones"][each["triangles"]][:, :, 3].min(1) for each in mesh])
        low, high = part_mesh.bounds(mesh)
        print(f"{name}: {len(levels)} near, {(levels > 0.5).sum()} middle, {(levels > 0.9).sum()} far, "
              f"open {sum(1 for _ in part_mesh.edges_left(mesh))}, {np.round(low, 2)} {np.round(high, 2)}")


if __name__ == "__main__":
    main()
