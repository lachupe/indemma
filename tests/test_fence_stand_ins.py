import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(path):
    return json.loads((ROOT / path).read_text(encoding="utf-8"))


class FenceStandInTest(unittest.TestCase):
    def setUp(self):
        self.rule = read("data/render/fence_stand_ins.json")
        self.models = read("data/props/side_families.json")["families"]["fence"]["models"]
        self.sizes = read("data/props/imported_pieces.json")

    def ratio(self, name):
        row = self.sizes["pieces"][name]
        return row["width"] / row["height"]

    def test_no_fence_model_is_drawn_that_a_piece_would_smear(self):
        for name in self.models:
            drawn = self.rule["stand_ins"].get(name, name)
            if drawn not in self.rule["upright"]:
                self.assertLessEqual(self.ratio(drawn), self.rule["longest"], name)

    def test_a_stand_in_is_a_fence_of_the_family_and_stands_for_one(self):
        for name, drawn in self.rule["stand_ins"].items():
            self.assertIn(name, self.models)
            self.assertIn(drawn, self.models)
            self.assertNotIn(drawn, self.rule["stand_ins"])

    def test_the_client_draws_by_the_rule(self):
        source = (ROOT / "src/runtime/world/side_draw.gd").read_text(encoding="utf-8")
        self.assertIn('preload("res://data/render/fence_stand_ins.json")', source)


if __name__ == "__main__":
    unittest.main()
