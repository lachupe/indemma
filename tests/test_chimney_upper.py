import json
import math
import tempfile
import unittest
from itertools import pairwise
from pathlib import Path

import numpy as np

from tests.test_chimney_stair import hits
from tests.test_havens_quays import _component_signed_volumes, _read_single_mesh
from tools.house_lab import chimney_stair as stair
from tools.house_lab import chimney_upper as upper
from tools.house_lab import part_mesh

ROOT = Path(__file__).resolve().parents[1]
BODY = 0.613
TALL = 2.0
STEP = 0.6
EVEN = 1e-6


def world_corners(module, spec):
    mesh = _read_single_mesh(module.MODEL)
    points = mesh[0]["vertices"][mesh[0]["triangles"]].astype(float)
    return mesh, np.stack((-points[:, :, 0], points[:, :, 1], -points[:, :, 2]), axis=2) + module.middle_of(spec)


class ChimneyUpper(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.spec, cls.old = upper.read_spec(), stair.read_spec()
        cls.mesh, cls.corners = world_corners(upper, cls.spec)
        below = world_corners(stair, cls.old)[1] - np.array((0.0, cls.spec["lift"], 0.0))
        cls.ground = np.concatenate((cls.corners, below))

    def test_model_is_closed_reproducible_and_catalogued(self):
        with tempfile.TemporaryDirectory() as folder:
            made = Path(folder) / upper.MODEL.name
            upper.write_all(made)
            self.assertEqual(made.read_bytes(), upper.MODEL.read_bytes())
        self.assertEqual(part_mesh.turned_away(self.mesh), 0)
        self.assertEqual(part_mesh.open_edges(self.mesh), 0)
        self.assertGreater(min(_component_signed_volumes(self.mesh)), 0)
        piece = json.loads((ROOT / "data/props/imported_pieces.json").read_text())["pieces"][upper.PIECE]
        self.assertEqual(piece, upper.piece_record(self.spec))
        points = self.mesh[0]["vertices"]
        for axis, name in enumerate(("width", "height", "depth")):
            self.assertAlmostEqual(float(np.ptp(points[:, axis])), piece[name], delta=0.01)

    def test_risers_are_even_from_the_landing_to_the_road(self):
        rises = np.diff([0.0, *upper.tread_heights(self.spec), self.spec["deck"]["height"]])
        self.assertLess(float(np.ptp(rises)), EVEN)
        self.assertLess(float(rises.max()), 0.25)
        self.assertGreater(float(rises.min()), 0.0)

    def test_every_tread_and_haunch_is_built_into_a_core_that_stands_on_the_old_one(self):
        core, below = self.spec["core"], self.old["core"]
        inside = (self.spec["radius"]["core"] - core["recess"]) * math.cos(math.pi / core["sides"])
        lift = self.spec["lift"]
        old_inside = (self.old["radius"]["core"] - below["recess"]) * math.cos(math.pi / below["sides"])
        self.assertLessEqual(core["bottom"], below["top"] - lift)
        for solid in upper.solids_of(self.spec):
            if solid.part == "core":
                continue
            points = np.concatenate((solid.low, solid.high))
            reach = np.hypot(points[:, 0], points[:, 2])
            upper_core = (reach < inside) & (points[:, 1] >= core["bottom"]) & (points[:, 1] <= core["top"])
            old_core = (reach < old_inside) & (points[:, 1] >= below["bottom"] - lift) & (points[:, 1] <= below["top"] - lift)
            self.assertGreaterEqual(int((upper_core | old_core).sum()), 4, solid.part)

    def test_a_body_climbs_and_descends_on_stone_with_headroom(self):
        route = upper.climb_points(self.spec)[: -len(self.spec["leave"]) - 1]
        rim = [(0.0, 0.0), *((BODY * math.cos(t * math.pi / 8), BODY * math.sin(t * math.pi / 8)) for t in range(16))]
        for way in (route, route[::-1]):
            for a, b in pairwise(way):
                for share in np.linspace(0.0, 1.0, max(2, math.ceil(np.linalg.norm(b - a) / 0.25))):
                    x, y, z = a + (b - a) * share
                    self.assertGreaterEqual(math.hypot(x, z) - self.spec["radius"]["core"], BODY, (x, y, z))
                    for east, south in rim:
                        found = hits(self.ground, x + east, z + south)
                        under = found[found <= y + STEP]
                        self.assertTrue(len(under) and y - under.max() < STEP, (x + east, y, z + south))
                        over = found[found > y + STEP]
                        self.assertTrue(not len(over) or over.min() - y >= TALL, (x + east, y, z + south))


if __name__ == "__main__":
    unittest.main()
