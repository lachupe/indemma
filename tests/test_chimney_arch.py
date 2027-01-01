import json
import math
import tempfile
import unittest
from collections import defaultdict, deque
from itertools import pairwise
from pathlib import Path

import numpy as np

from bake.play_zones import inside
from tests.test_chimney_crossing import touching
from tests.test_chimney_stair import hits
from tests.test_havens_quays import _component_signed_volumes, _read_single_mesh
from tools.house_lab import chimney_arch as arch
from tools.house_lab import chimney_stair as stair
from tools.house_lab import chimney_upper as upper
from tools.house_lab import part_mesh

ROOT = Path(__file__).resolve().parents[1]
BODY = 0.613
TALL = 2.0
LEVEL = 0.25
STAIR_MOUTH = 0.45
WIDENED_HALF_DEPTH = 12.0
SPACING = 0.25
GRID = 0.1
RIM = [(0.0, 0.0), *((BODY * math.cos(t * math.pi / 8), BODY * math.sin(t * math.pi / 8)) for t in range(16))]
NORTH_ARM = ((-23.5, 0.0), (-12.0, -2.0), (-7.0, -8.2), (4.0, -8.3), (7.0, -4.5), (7.3, 0.0), (10.0, 0.0))
SOUTH_ARM = ((-23.5, 0.0), (-12.5, 2.0), (-8.9, 6.6), (-5.0, 9.7), (3.5, 9.6), (7.9, 5.9), (10.0, 4.0))
EAST_END, WEST_END = 7.999, -23.999
END_HALF = 8.0


def world_corners(module, spec):
    mesh = _read_single_mesh(module.MODEL)
    points = mesh[0]["vertices"][mesh[0]["triangles"]].astype(float)
    return mesh, np.stack((-points[:, :, 0], points[:, :, 1], -points[:, :, 2]), axis=2) + module.middle_of(spec)


def binned(corners):
    a, b, c = corners[:, 0], corners[:, 1], corners[:, 2]
    area = (b[:, 0] - a[:, 0]) * (c[:, 2] - a[:, 2]) - (b[:, 2] - a[:, 2]) * (c[:, 0] - a[:, 0])
    held = defaultdict(list)
    for triangle in corners[np.abs(area) > 1e-9]:
        low, high = np.floor(triangle.min(axis=0)).astype(int), np.floor(triangle.max(axis=0)).astype(int)
        for i in range(low[0], high[0] + 1):
            for j in range(low[2], high[2] + 1):
                held[i, j].append(triangle)
    return {key: np.array(triangles) for key, triangles in held.items()}


class ChimneyArch(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.spec, cls.upper, cls.old = arch.read_spec(), upper.read_spec(), stair.read_spec()
        cls.road = cls.spec["road"]["top"]
        cls.mesh, corners = world_corners(arch, cls.spec)
        below = world_corners(stair, cls.old)[1] - np.array((0.0, cls.upper["lift"], 0.0))
        cls.bins = binned(np.concatenate((corners, world_corners(upper, cls.upper)[1], below)))

    def heights(self, x, z):
        triangles = self.bins.get((math.floor(x), math.floor(z)))
        return np.empty(0) if triangles is None else hits(triangles, x, z)

    def surface(self, x, z, below):
        found = self.heights(x, z)
        found = found[found <= below]
        best = float(found.max()) if len(found) else -math.inf
        beyond = (x >= EAST_END or x <= WEST_END) and abs(z) <= END_HALF and below >= self.road
        return max(best, self.road) if beyond else best

    def stands(self, x, y, z):
        step, clear = 0.0, math.inf
        for east, south in RIM:
            step = max(step, abs(self.surface(x + east, z + south, y + 0.6) - y))
            over = self.heights(x + east, z + south)
            over = over[over > y + 0.6]
            if len(over):
                clear = min(clear, float(over.min()) - y)
        return step, clear

    def travel(self, route, most):
        for way in (route, route[::-1]):
            for a, b in pairwise(way):
                for share in np.linspace(0.0, 1.0, max(2, math.ceil(np.linalg.norm(b - a) / SPACING))):
                    x, y, z = a + (b - a) * share
                    step, clear = self.stands(x, y, z)
                    self.assertLess(step, most, (x, y, z))
                    self.assertGreaterEqual(clear, TALL, (x, y, z))
                    self.assertGreaterEqual(math.hypot(x, z) - self.spec["pier"]["radius"], BODY, (x, y, z))

    def test_model_is_closed_reproducible_and_catalogued(self):
        with tempfile.TemporaryDirectory() as folder:
            made = Path(folder) / arch.MODEL.name
            arch.write_all(made)
            self.assertEqual(made.read_bytes(), arch.MODEL.read_bytes())
        self.assertEqual(part_mesh.turned_away(self.mesh), 0)
        self.assertEqual(part_mesh.open_edges(self.mesh), 0)
        self.assertGreater(min(_component_signed_volumes(self.mesh)), 0)
        piece = json.loads((ROOT / "data/props/imported_pieces.json").read_text())["pieces"][arch.PIECE]
        self.assertEqual(piece, arch.piece_record(self.spec))
        points = self.mesh[0]["vertices"]
        for axis, name in enumerate(("width", "height", "depth")):
            self.assertAlmostEqual(float(np.ptp(points[:, axis])), piece[name], delta=0.01)

    def test_dimensions_fit_the_widened_rooms_and_the_pier(self):
        low, high = stair.box_of(arch.solids_of(self.spec))
        self.assertGreaterEqual(low[2], -WIDENED_HALF_DEPTH)
        self.assertLessEqual(high[2], WIDENED_HALF_DEPTH)
        middle = arch.middle_of(self.spec)
        for x0, z0, x1, z1 in arch.piece_record(self.spec)["gem"]["solid"]:
            for east, south in ((x0, z0), (x0, z1), (x1, z0), (x1, z1)):
                self.assertLessEqual(math.hypot(middle[0] - east, middle[2] - south), self.spec["pier"]["radius"])
        self.assertEqual(self.road, self.upper["deck"]["height"])
        self.assertLessEqual(self.spec["pier"]["bottom"], self.upper["core"]["top"])

    def test_every_stone_has_a_load_path_to_the_old_core_or_the_rock(self):
        lift = np.array((0.0, self.upper["lift"], 0.0))
        solids = [stair.Solid(s.low - lift, s.high - lift, s.colour, "old " + s.part) for s in stair.solids_of(self.old)]
        solids += [*upper.solids_of(self.upper), *arch.solids_of(self.spec)]
        points = [np.concatenate((s.low, s.high)) for s in solids]
        low, high = np.array([p.min(axis=0) for p in points]), np.array([p.max(axis=0) for p in points])
        west, east = self.spec["roots"][2][1], self.spec["roots"][0][0]
        reached = {n for n, s in enumerate(solids)
                   if s.part == "old core" or (s.part in ("root", "rib") and (high[n][0] >= east + 1 or low[n][0] <= west - 1))}
        edge = deque(reached)
        while edge:
            n = edge.popleft()
            for other in np.nonzero(((low <= high[n] + 0.002) & (high >= low[n] - 0.002)).all(axis=1))[0]:
                if int(other) not in reached and touching(solids[n], solids[other]):
                    reached.add(int(other))
                    edge.append(int(other))
        self.assertEqual([s.part for n, s in enumerate(solids) if n not in reached], [])

    def test_both_arms_are_travelled_both_ways(self):
        for arm in (NORTH_ARM, SOUTH_ARM):
            self.travel([np.array((x, self.road, z)) for x, z in arm], LEVEL)

    def test_the_stair_is_travelled_from_the_landing_to_the_road_and_back(self):
        landing, head = np.array((-16.0, 0.0, 0.0)), np.array((-14.0, self.road, 0.0))
        self.travel([landing, *upper.climb_points(self.upper), head], 0.6)

    def test_a_body_stands_anywhere_on_both_open_floors(self):
        for polygon in arch.zones(self.spec, BODY).values():
            points = np.array(polygon)
            for x in np.arange(points[:, 0].min() + 0.01, points[:, 0].max(), SPACING):
                for z in np.arange(points[:, 1].min() + 0.01, points[:, 1].max(), SPACING):
                    if not inside([tuple(p) for p in polygon], (x, z)):
                        continue
                    step, clear = self.stands(x, self.road, z)
                    mouth = -8 < x < -5 and 1.5 < z < 5
                    self.assertLessEqual(step, STAIR_MOUTH if mouth else LEVEL, (x, z))
                    self.assertGreaterEqual(clear, TALL, (x, z))

    def test_the_road_has_no_way_off_but_the_stair(self):
        seen, queue, falls = {(-200, 0)}, deque([(-200, 0)]), []
        while queue:
            i, j = queue.popleft()
            for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                cell = (i + di, j + dj)
                x, z = cell[0] * GRID + 0.003, cell[1] * GRID + 0.004
                if cell in seen or not WEST_END + 0.099 < x < EAST_END - 0.099:
                    continue
                found = self.heights(x, z)
                found = found[found < self.road + 1.3]
                top = float(found.max()) if len(found) else -math.inf
                angle = math.degrees(math.atan2(z, x))
                if top > self.road + 0.5 or (5.3 < math.hypot(x, z) < 7.9 and 120 < angle < self.spec["well"]["end_deg"]):
                    continue
                if top < self.road - 0.3:
                    falls.append((round(x, 1), round(z, 1)))
                    continue
                seen.add(cell)
                queue.append(cell)
        self.assertGreater(len(seen) * GRID * GRID, 300.0)
        self.assertEqual(falls[:6], [])


if __name__ == "__main__":
    unittest.main()
