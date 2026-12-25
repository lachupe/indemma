import os
import sys
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
from bake.edges import doorway_openings as kept  # noqa: E402
from bake.shared import surface_rank as sr  # noqa: E402
from bake.shared.grid import RING_SINK  # noqa: E402
from bake.side_pieces import city_ring, model_floor  # noqa: E402
from tools import doorway_openings as measured  # noqa: E402

WALKED = 10.0
LAID = [sr.offset(name) for name, rank in sr.LAYERS if rank is not None and name != model_floor.LAYER]


class Seated(unittest.TestCase):
    def seat(self, floor, foot, scale=1.0):
        with mock.patch.object(kept, "document", return_value={"floors": {"gate": floor} if floor else {}}):
            return model_floor.seated("gate", foot, WALKED, scale)

    def test_a_models_floor_never_lies_among_the_layers_of_the_walked_floor(self):
        for scale in (0.5, 1.0, 1.4):
            for step in range(0, 60):
                floor = [step * 0.01, step * 0.01 + 0.07]
                for sink in (0.0, RING_SINK):
                    foot = self.seat(floor, WALKED - sink, scale)
                    low, high = (foot + height * scale - WALKED for height in floor)
                    self.assertTrue(high < min(LAID) - 1e-9 or low >= max(LAID) + sr.STEP - 1e-9, (floor, sink, scale, low, high))
                    self.assertLessEqual(foot, WALKED - sink)

    def test_a_sill_over_the_floor_and_a_model_with_no_floor_stay(self):
        self.assertEqual(self.seat([0.26, 0.27], WALKED), WALKED)
        self.assertEqual(self.seat(None, WALKED - RING_SINK), WALKED - RING_SINK)

    def test_a_floor_already_under_the_walked_one_stays(self):
        self.assertEqual(self.seat([0.0, 0.05], WALKED - RING_SINK), WALKED - RING_SINK)


class Table(unittest.TestCase):
    def test_the_gatehouse_has_its_floor_measured(self):
        self.assertIn(city_ring.GATEHOUSE, kept.document()["floors"])

    def test_the_table_is_what_the_models_measure(self):
        if not os.path.exists(ROOT / "assets" / (city_ring.GATEHOUSE + ".glb")):
            self.skipTest("no models here")
        self.assertEqual(kept.document()["floors"], measured.floors(str(ROOT)))


if __name__ == "__main__":
    unittest.main()
