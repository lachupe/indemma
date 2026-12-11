"""The faults of a house drawn on the land (bake/planes/house_faults.py), on made-up rooms shaped like s1128g's 12 house pads (2026-11-28):
  - a front stood beyond its room's side line (580 S, 815 N, 1896 N, 14019 N) is no fault;
  - a front stood inside its room whose model box reaches its room's walkable core (heights.json `core`) is fault `core` (9944 W: back 2.0,
    5.25 deep into a room whose core starts 5 units in; 98914 S: back 0.25, 4 deep, the core 3 units in);
  - an inside front that stops short of the core is no fault;
  - a front the game draws no model at (`no_ground`) is fault `no_model` (7816 E, 5284 N);
  - two drawn fronts into one space, or a front's box over another house's ground (another front, a house pad, a miniature's built
    plate), are fault `double`.

    python3 -m unittest tests.test_house_faults
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.planes import house_faults as hf  # noqa: E402

BOX = {"west": 0, "east": 40, "south": -20, "north": 20}
PLATE = {"c": [10.0, 10.0], "f": 5.0, "part": [16.0, 16.0], "middle": [10.0, 10.0]}


def core(inset=(2, 2, 2, 2)):
    """A room at cell (10, 10)'s core: its 8 x 8 fine points less `inset` points (west, east, north, south)."""
    w, e, n, s = inset
    return (80 + w, 88 - e, 80 + n, 88 - s)


def faults(buildings, cores=None, **more):
    plates = {name.split(":")[0]: dict(PLATE) for name in buildings}
    return hf.faults(buildings, plates, cores or {r: core() for r in plates}, BOX, **more)


class Core(unittest.TestCase):
    def test_beyond_the_line_is_no_fault(self):
        got = faults({"580:south": {"piece": "house", "along": 0.0, "width": 9.1, "depth": 7.62}})
        self.assertEqual(hf.counts(got), {"core": 0, "no_model": 0, "double": 0})

    def test_inside_into_the_core(self):
        got = faults({"9944:west": {"piece": "hut", "along": 0.0, "width": 5.71, "depth": 5.25, "inside": True, "back": 2.0}})
        self.assertEqual([n for n, _d in got["core"]], ["9944:west"])
        self.assertIn("reaches 2.2", got["core"][0][1])

    def test_inside_into_a_core_near_its_side(self):
        got = faults({"98914:south": {"piece": "house", "along": 0.0, "width": 4.71, "depth": 4.0, "inside": True, "back": 0.25}},
                     {"98914": core((2, 2, 2, 1))})
        self.assertEqual([n for n, _d in got["core"]], ["98914:south"])

    def test_inside_short_of_the_core(self):
        got = faults({"1:north": {"piece": "hut", "along": 0.0, "width": 5.0, "depth": 4.0, "inside": True, "back": 0.25}})
        self.assertEqual(got["core"], [])
        self.assertAlmostEqual(hf.core_free(PLATE, "n", core(), BOX), 5.0)

    def test_inside_beside_the_core(self):
        """A box along the side clear of the core's columns stands in no core, however deep."""
        got = faults({"1:north": {"piece": "hut", "along": 6.0, "width": 3.0, "depth": 7.0, "inside": True, "back": 0.25}})
        self.assertEqual(got["core"], [])


class NoModel(unittest.TestCase):
    def test_no_ground_draws_no_house(self):
        got = faults({"7816:east": {"piece": "hut", "along": 0.0, "width": 7.2, "depth": 6.62, "inside": True,
                                    "no_ground": "nothing levelled under it: it would hang 1.0 over the land"}})
        self.assertEqual([n for n, _d in got["no_model"]], ["7816:east"])
        self.assertEqual(got["core"], [], "a front with no model stands in no core")


class Double(unittest.TestCase):
    def test_two_fronts_into_one_space(self):
        rows = {"1:north": {"piece": "house", "width": 8.0, "depth": 6.0}, "2:south": {"piece": "house", "width": 8.0, "depth": 6.0}}
        got = hf.faults(rows, {"1": dict(PLATE), "2": dict(PLATE, c=[10.0, 14.0], middle=[10.0, 14.0])}, {}, BOX,
                        spaces={"1:north": "space:barn", "2:south": "space:barn"})
        self.assertEqual([n for n, _d in got["double"]], ["2:south"])

    def test_two_fronts_of_one_room_overlap(self):
        got = faults({"1:south": {"piece": "house", "width": 8.0, "depth": 7.0, "inside": True, "back": 0.25, "along": -4.0},
                      "1:west": {"piece": "house", "width": 7.0, "depth": 7.0, "inside": True, "back": 0.25, "along": -4.0}})
        self.assertEqual([n for n, _d in got["double"]], ["1:south"])

    def test_front_over_a_pad_or_a_miniature(self):
        row = {"1:north": {"piece": "house", "width": 8.0, "depth": 6.0}}
        pad = {"rooms": ["9"], "laid": True, "centre": [10.0, 10.8], "half": [3.0, 3.0]}
        self.assertEqual(len(faults(row, pads=[pad])["double"]), 1)
        far = dict(pad, centre=[10.0, 12.0])
        self.assertEqual(faults(row, pads=[far])["double"], [])
        self.assertEqual(len(faults(row, built=[("9", (9.8, 10.6, 10.2, 11.0))])["double"]), 1)


if __name__ == "__main__":
    unittest.main()
