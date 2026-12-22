import json
import os
import random
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
import feature_catalogue  # noqa: E402

from bake.side_pieces import side_bodies, side_pieces, tree_heights  # noqa: E402

COURSE = {"amp": 0.0, "wave": 10.0, "swell": 40.0, "phase": 1.0}
FIELDS = ("least", "usual", "most", "cap")


def side():
    return side_pieces.Geo("k", (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -2.0, 2.0, COURSE, 0.0, 16.0, True)


class OneTable(unittest.TestCase):
    def test_every_class_rises_from_least_to_cap(self):
        with open(os.path.join(ROOT, "data", "tree_heights.json"), encoding="utf-8") as handle:
            classes = json.load(handle)["classes"]
        self.assertEqual(classes, tree_heights.classes())
        for growth, row in classes.items():
            self.assertTrue(row and set(row) <= set(FIELDS), growth)
            tall = [row[field] for field in FIELDS if field in row]
            self.assertGreater(tall[0], 0.0, growth)
            self.assertEqual(tall, sorted(tall), growth)

    def test_the_side_pieces_take_their_usual_height_from_the_table(self):
        self.assertEqual(side_pieces.SPEC["lone_tree"][2], tree_heights.usual("side_piece_lone"))
        for kind, growth in (("steep_hillside", "side_piece_hillside"), ("forest_edge", "side_piece_wood_edge")):
            self.assertEqual(side_pieces.SPEC[kind][7], "tree", kind)
            self.assertEqual(side_pieces.SPEC[kind][9], tree_heights.usual(growth), kind)

    def test_the_drawn_side_trees_stand_in_their_class(self):
        classes = tree_heights.classes()
        lone, wood = [], []
        for seed in range(20):
            rng = random.Random(seed)
            lone += [p.h for p in side_pieces.lay_course(side(), rng, "lone_tree", 0.0, 16.0, raw=True) if p.mesh == "tree"]
            wood += [p.h for p in side_bodies.trees(side_pieces, side(), rng, -2.0, 2.0)]
        for growth, tall in (("side_piece_lone", lone), ("side_piece_wood", wood)):
            self.assertTrue(tall, growth)
            self.assertGreaterEqual(min(tall), classes[growth]["least"], growth)
            self.assertLessEqual(max(tall), classes[growth]["most"], growth)

    def test_the_catalogue_sizes_a_lone_tree_from_the_table(self):
        self.assertEqual(feature_catalogue.KINDS["lone_tree"][1]["h"], tree_heights.usual("lone_in_catalogue"))


if __name__ == "__main__":
    unittest.main()
