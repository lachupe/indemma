import json
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import way_opening  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from tools import doorway_openings, model_doors  # noqa: E402


def quad(x0, x1, y0, y1, z):
    return [[[x0, y0, z], [x1, y0, z], [x1, y1, z]], [[x0, y0, z], [x1, y1, z], [x0, y1, z]]]


def house(half_at, top=2.0):
    tris = quad(-2.0, 2.0, 0.0, 4.0, -1.0) + quad(-0.6, 0.6, 0.0, top, 0.6) + quad(-2.0, 2.0, top, 4.0, 1.0)
    for row in range(40):
        low, high = top * row / 40.0, top * (row + 1) / 40.0
        half = half_at((low + high) / 2.0)
        tris += quad(-2.0, -half, low, high, 1.0) + quad(half, 2.0, low, high, 1.0)
    return np.array(tris, dtype=float)


def table():
    with open(os.path.join(ROOT, "data", "model_doors.json"), encoding="utf-8") as handle:
        return json.load(handle)["models"]


SHOWN = ("town/meshy-mannish/Overgrown_Watchtower", "props/meshy-ks2/Tower_Small_Mannish",
         "props/meshy-entrances/Cave_Door_Lantern_Gate", "props/meshy-mapedits-b/Stables_Wooden_Hamlet")


class Doorway(unittest.TestCase):
    def test_a_measured_doorway_says_its_shape(self):
        square = house(lambda y: 0.6)
        arch = house(lambda y: 0.6 if y < 1.4 else 0.6 * max(0.0, 1.0 - ((y - 1.4) / 0.6) ** 2) ** 0.5)
        self.assertEqual([model_doors.hollow(tris)[0]["shape"] for tris in (square, arch)], ["square", "arch"])

    def test_the_doorway_stands_where_the_edge_of_its_mouth_stands_and_not_out_at_what_flares_before_it(self):
        jambs = quad(-1.0, -0.6, 0.0, 1.5, 1.8) + quad(0.6, 1.0, 0.0, 1.5, 1.8)
        found = model_doors.hollow(np.concatenate([house(lambda y: 0.6), np.array(jambs, dtype=float)]))[0]
        self.assertEqual((found["width"], found["z"]), (1.2, 1.0))

    def test_the_far_side_seen_over_a_broken_wall_is_no_edge_of_the_mouth(self):
        broken = quad(-2.0, 2.0, 0.0, 6.0, -1.0) + quad(-2.0, -0.6, 0.0, 2.0, 1.0) + quad(0.6, 2.0, 0.0, 2.0, 1.0)
        broken += quad(-0.6, 0.6, 0.0, 2.0, 0.6) + quad(-2.0, 2.0, 5.0, 6.0, 1.0) + quad(-2.0, 2.0, 0.0, 6.0, -1.4)
        found = model_doors.hollow(np.array(broken, dtype=float))[0]
        self.assertEqual((found["width"], found["z"]), (1.2, 1.0))

    def test_every_doorway_of_the_table_has_its_shape(self):
        openings = {key: entry.get("doorway") or entry.get("bare", {}).get("opening") for key, entry in table().items()}
        shapes = {key: opening.get("shape") for key, opening in openings.items() if opening}
        self.assertEqual([key for key, shape in shapes.items() if shape not in ("arch", "square")], [])
        self.assertEqual(shapes["props/meshy-mapedits/Temple_Ancient_Stone"], "square")
        self.assertEqual(shapes["props/meshy-ks2/Tower_Small_Elven"], "arch")

    def test_a_painted_or_modelled_door_is_a_fact_of_the_model(self):
        got = table()
        for key in SHOWN:
            self.assertEqual(got[key].get("shown"), ["front"], key)
            self.assertNotIn("doorway", got[key], key)

    def test_a_doorway_measured_by_hand_says_who_measured_it(self):
        got = table()["town/meshy-mannish/Stone_Watchtower"].get("doorway", {})
        self.assertEqual(got.get("shape"), "square")
        self.assertTrue(got.get("by"))

    def test_the_table_keeps_no_fact_nobody_reads(self):
        self.assertEqual([key for key, entry in table().items() if "stands" in entry], [])

    def test_the_leaf_hung_in_an_arched_doorway_is_a_measured_house_leaf_without_a_frame(self):
        measured = doorway_openings.leaves()
        for name in ("plain", "plain_stone"):
            leaf = wall_kits.leaf_from({"leaf": name})
            file = way_opening.model_name(leaf)
            path = os.path.join(ROOT, "assets", file + ".glb")
            self.assertTrue(file.startswith("house_parts/"), file)
            self.assertTrue(os.path.isfile(path), file)
            got = measured[file]
            self.assertEqual(got["shape"], "arch", file)
            for side, said in zip(("width", "height", "depth"), leaf["size"], strict=True):
                self.assertAlmostEqual(got[side], said, delta=0.01, msg=file)
            self.assertFalse(doorway_openings.surround(doorway_openings.triangles(path)).any(), file)


if __name__ == "__main__":
    unittest.main()
