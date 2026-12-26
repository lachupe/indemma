"""FIX.657: the shipped cave shell file reads whole as the game reads it. FIX.1769: the shell's roof clears every doorway of a built room
on the real map.

    python3 -m unittest tests.test_cave_shell_shipped
"""
# reads: world
import functools
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.cave_shell import checks, field, mesh, outline, rooms as R, secrets  # noqa: E402
from bake.tools import cave_shell_census as census  # noqa: E402

SHIPPED = os.path.join(ROOT, "data", "world", "cave_shell.bin")
EDGES = os.path.join(ROOT, "data", "world", "edges.json.gz")
PILOT = os.path.join(ROOT, "data", "cave_shell_pilot.json")


@functools.lru_cache(maxsize=None)
def place_of(frame):
    return R.load(frame, EDGES, None, PILOT)


def wall_parts(f):
    xs, ys = f.grid()
    cx = np.arange(xs[0], xs[-1] + mesh.GRID, mesh.GRID)
    cy = np.arange(ys[0], ys[-1] + mesh.GRID, mesh.GRID)
    points, _tri, _cell, rings = outline.cells(cx, cy, f(*np.meshgrid(cx, cy)))
    built = mesh.walls(f, [f.soften(points[ring]) for ring in rings], [np.ones(len(ring), bool) for ring in rings], mesh.SEED)[:-2]
    return dict(zip(("walls", "walls_high", "rim", "end", "end_high"), built))


def built_doorways(place, storey):
    rows = field.opening_rows(place, storey)
    main = field.StoreyField(place, storey) if rows else None
    for room, other, side in rows:
        ways = field.crossings(place, room, other, side)
        if not ways:
            continue
        step = field.inward(place, room, side)
        hidden = [way for way in place.secrets if way[0] == room and way[3] == other]
        f = secrets.field_of(place, room, hidden[0][1], other, main)[0] if hidden else main
        x0, y0, x1, y1 = side
        length = float(np.hypot(x1 - x0, y1 - y0))
        _runs, gaps = mesh.jamb_runs(f, side, step, None, ways)
        along = np.concatenate([np.array(ways)] + [np.linspace(a, b, int((b - a) / 0.25) + 2) for a, b in gaps if b > a]) / length
        px = x0 + (x1 - x0) * along + step[0] * mesh.JAMB_OFF
        py = y0 + (y1 - y0) * along + step[1] * mesh.JAMB_OFF
        yield room, other, f, px, py


def blind_ways(place):
    for room, step, _word, other in place.stubs:
        if R.end_of(place, room, other, step) == R.OUT_END:
            yield place.rooms[room], step, other


def shut_by_a_footprint(f, room, step):
    (sx, sy), (dx, dy) = R.side_point(room, step), step
    x, y = sx + dx * field.STUB_PAST, sy + dy * field.STUB_PAST
    return any(abs(x - r.centre[0]) <= r.half[0] and abs(y - r.centre[1]) <= r.half[1] for r in f.built)


def rock_over_floor(f, side, step, floor):
    x, y = np.array([side[0] + step[0] * field.STUB_PAST]), np.array([side[1] + step[1] * field.STUB_PAST])
    ground, ceiling = mesh.heights(f, x, y)
    return float(mesh.rock_top(f, x, y, f(x, y), mesh.SEED, ground, ceiling)[0][0]) - floor


def first_hit(parts, start, end):
    a, d = np.asarray(start, float), np.subtract(end, start)
    best = (np.inf, None)
    for name, (v, tri) in parts.items():
        for p, q, r in v[tri[census.segment_hits(start, end, v, tri)]]:
            normal = np.cross(q - p, r - p)
            best = min(best, (float(np.dot(p - a, normal) / np.dot(d, normal)), name), key=lambda row: row[0])
    return best[1]


class Shipped(unittest.TestCase):
    @unittest.skipUnless(os.path.exists(SHIPPED) and os.path.exists(EDGES), "no shipped cave shell")
    def test_no_blind_way_of_the_map_ends_in_lit_rock(self):
        ways, shut, on, low, lit, stray = 0, 0, 0, 0, [], []
        for frame in sorted(census.ShellFile(SHIPPED).frames):
            place = place_of(frame)
            for room, step, other in blind_ways(place):
                (sx, sy), (dx, dy) = R.side_point(room, step), step
                f = field.StoreyField(place, room.storey, window=(sx - R.CELL, sy - R.CELL, sx + R.CELL, sy + R.CELL))
                if f.beside_shell(room, other, step):
                    continue
                ways += 1
                parts = wall_parts(f)
                if shut_by_a_footprint(f, room, step):
                    shut += 1
                else:
                    far = field.STUB_PAST + mesh.CAP_WANDER
                    hits = {h: first_hit(parts, (sx - dx * 1.5, room.floor + h, -(sy - dy * 1.5)), (sx + dx * far, room.floor + h, -(sy + dy * far)))
                            for h in (1.1, 1.8)}
                    hollow_past = mesh.hollow_beyond(f, (sx, sy), step)
                    stands = rock_over_floor(f, (sx, sy), step, room.floor)
                    if any(hit not in ("end", "end_high", None) or (hit is None and not hollow_past and h < stands) for h, hit in hits.items()):
                        lit.append((room.id, step, other))
                    elif hollow_past:
                        on += 1
                    elif None in hits.values():
                        low += 1
                for name in ("end", "end_high"):
                    if name in parts:
                        v, tri = parts[name]
                        mid = v[tri].mean(axis=1)
                        if (f.near_lines(mid[:, 0], -mid[:, 2], f.way_ends) > mesh.CAP_WANDER + mesh.CAP_ASIDE).any():
                            stray.append((room.id, step, other))
        print("blind ways: %d, shut at the side by a room's footprint: %d, hollow carries on: %d, rock rolled down below eyes: %d, lit or holed: %d"
              % (ways, shut, on, low, len(lit)))
        self.assertEqual(stray, [], "dark away from any blind end")
        self.assertEqual(lit, [], "cave room, direction, the room the way leads to")

    @unittest.skipUnless(os.path.exists(SHIPPED), "no shipped cave shell")
    def test_the_shipped_shell_file_reads_whole(self):
        self.assertEqual(checks.file_faults(SHIPPED)[:10], [])

    @unittest.skipUnless(os.path.exists(SHIPPED) and os.path.exists(EDGES), "no shipped cave shell")
    def test_the_shells_roof_clears_every_doorway_of_a_built_room_on_the_map(self):
        low = []
        for frame in sorted(census.ShellFile(SHIPPED).frames):
            place = place_of(frame)
            for storey in place.storeys():
                for room, other, f, px, py in built_doorways(place, storey):
                    _floor, ceiling = mesh.heights(f, px, py)
                    roof = mesh.roof_field(f, px, py, f(px, py), ceiling, mesh.SEED)
                    threshold, limit = place.rooms[other].floor, mesh.roof_limit(f, px, py)
                    shut_by_a_floor_above = limit <= threshold
                    least = np.minimum(threshold + field.CROWN_LEAST, limit)
                    if (~shut_by_a_floor_above & (roof < least - 0.01)).any():
                        low.append((room, other, round(float((least - roof).max()), 2)))
        self.assertEqual(low, [], "cave room, built room, units the roof hangs into the doorway")


if __name__ == "__main__":
    unittest.main()
