"""The side stage's batched readings (FEAT.517 round 2, worker E) give the answers of the one-at-a-time readings they replace:
side_pieces.ways_land_bad() is way_clear.way_land_bad() of each way, side_small.under_mouth() by its point index is the scan over every
mouth, side_city.gem_keys() by each gem's box is the scan over every edge."""
import math
import os
import random
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.side_pieces import way_clear
from bake.side_pieces import side_city, side_small as sm
from bake.side_pieces import side_pieces as sp  # noqa: E402
from bake.shared.grid import CELL_UNITS, FINE  # noqa: E402


class Batches(unittest.TestCase):
    def test_ways_land_bad_is_each_ways(self):
        rng = np.random.default_rng(7)
        fine = rng.normal(0.0, 0.4, (80, 80)).astype(np.float32)
        sheet = np.where(rng.random((80, 80)) < 0.2, 0.5, np.nan).astype(np.float32)
        for ground in (sp.Ground(fine, 0, 9, 10, 10), sp.Ground(fine, 0, 9, 10, 10, sheet=sheet)):
            ways = {}
            for i in range(40):
                a = rng.uniform(0, 2 * math.pi)
                ways["w%d" % i] = {"cx": rng.uniform(0, 150), "cy": rng.uniform(0, 140), "ax": math.cos(a), "ay": math.sin(a), "hl": rng.uniform(0.0, 9.0)}
            got = sp.ways_land_bad(ground, ways)
            for k, w in ways.items():
                self.assertEqual(got[k], way_clear.way_land_bad(ground, w["cx"], w["cy"], w["ax"], w["ay"], w["hl"]), k)

    def test_under_mouth_is_the_scan(self):
        rnd = random.Random(3)
        laid = {("r%d" % i, "n"): {(rnd.randrange(60), rnd.randrange(60)) for _ in range(400)} for i in range(6)}
        laid[("big", "e")] = {(j, i) for j in range(10, 30) for i in range(10, 30)}

        def scan(ends):
            (x0, y0), (x1, y1) = ends
            marks = [(int(math.floor((5 + 0.5 - (y0 + (y1 - y0) * t) / CELL_UNITS) * FINE)), int(math.floor(((x0 + (x1 - x0) * t) / CELL_UNITS - 0 + 0.5) * FINE)))
                     for t in (0.25, 0.5, 0.75)]
            return any(all(m in pts for m in marks) for pts in laid.values())
        hits = 0
        for _ in range(500):
            x, y = rnd.uniform(0, 7 * CELL_UNITS), rnd.uniform(-2 * CELL_UNITS, 5 * CELL_UNITS)
            ends = ((x, y), (x + rnd.choice((0.0, CELL_UNITS)), y + rnd.choice((0.0, CELL_UNITS))))
            want = scan(ends)
            hits += want
            self.assertEqual(sm.under_mouth({"key": "a:north|b:south", "kind": "closed"}, laid, ends, 0, 5), want)
        self.assertGreater(hits, 0)

    def test_gem_keys_is_the_scan(self):
        rooms = {"r%d_%d" % (x, y): {"x": x, "y": y} for x in range(12) for y in range(12)}
        edges = [{"key": "r%d_%d:east|r%d_%d:west" % (x, y, x + 1, y), "a": "r%d_%d" % (x, y), "b": "r%d_%d" % (x + 1, y), "dir_a": "east", "kind": "closed"}
                 for x in range(11) for y in range(12)]
        edges += [{"key": "r%d_%d:north|" % (x, y), "a": "r%d_%d" % (x, y), "dir_a": "north", "kind": "closed"} for x in range(12) for y in range(12)]
        edges[5]["kit_b"] = {"built": True}
        gems = [({(2, 2), (2, 3), (3, 3)}, {"r2_2"}), ({(8, 8)}, set()), (set(), {"r10_1"})]
        world = {"rooms": rooms, "gem_sides": gems}
        from bake.coarse_plan import plan_world as pw
        want = set()
        for cells, members in gems:
            want |= {e["key"] for e in edges if e.get("a") in members or e.get("b") in members}
            for e in edges if cells else ():
                if any((e.get("kit_" + k) or {}).get("built") for k in ("a", "b") if e.get(k) and e.get(k) not in members):
                    continue
                p, q = pw.corners_of(rooms[e["a"]], e["dir_a"])
                c = CELL_UNITS
                if side_city.along_dist(cells, p[0] * c - c / 2, p[1] * c - c / 2, q[0] * c - c / 2, q[1] * c - c / 2, side_city.GEM_MARGIN) <= side_city.GEM_MARGIN:
                    want.add(e["key"])
        self.assertTrue(want)
        self.assertEqual(side_city.gem_keys(world, edges), want)


if __name__ == "__main__":
    unittest.main()
