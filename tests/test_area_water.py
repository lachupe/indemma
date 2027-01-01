# tier: fast
import os
import sys
import unittest
from types import SimpleNamespace

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake.land import area_solve  # noqa: E402


class AreaSettle(unittest.TestCase):
    def test_a_dry_room_of_an_area_is_not_raised_over_the_water_outside_it(self):
        rooms = {"1": {"terrain": "FIELD", "x": 5, "y": 5}, "2": {"terrain": "WATER", "x": 6, "y": 5}}
        height = {"1": 20.0, "2": 30.0}
        g = SimpleNamespace(anywhere={(5, 5), (6, 5)}, at_cell={(5, 5): ["1"], (6, 5): ["2"]}, channel=set(), height=height,
                            prior_of=lambda x, y: 20.0, rooms=rooms, settings={}, silent=set(), spread={}, flows=[])
        run = SimpleNamespace(free=["1"], free_set={"1"}, infinity=1e9, inside=["1"], inside_set={"1"}, options={"settle_passes": 4},
                              over={"1": []}, relief=None, under={"1": []})
        area_solve._settle(g, run)
        self.assertEqual(height["1"], 20.0)


if __name__ == "__main__":
    unittest.main()
