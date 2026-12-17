# tier: fast
import copy
import unittest

from tools.house_lab import far, plan, town

HEADINGS = (0, 90, 180, 270)


def _houses():
    fixtures = {**plan.fixtures(), **town.fixtures()}
    return {k: f for k, f in fixtures.items() if not k.startswith("fail-") and plan.build(f, 0)["rooms"]}


def _moved(model: dict, part: str, dy: float) -> dict:
    out = copy.deepcopy(model)
    p = next(p for p in out["placements"] if p["part"] == part)
    p["local"]["origin"] = [p["local"]["origin"][0], p["local"]["origin"][1] + dy, p["local"]["origin"][2]]
    return out


class FarModel(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.houses = _houses()
        cls.models = {(k, h): far.far_model(f, h) for k, f in cls.houses.items() for h in HEADINGS}

    def test_every_house_has_a_far_model_true_to_its_shape(self):
        for (key, heading), model in self.models.items():
            with self.subTest(house=key, heading=heading):
                self.assertEqual(far.far_faults(model), [])

    def test_the_far_model_is_a_tenth_of_the_pieces_or_fewer(self):
        for (key, heading), model in self.models.items():
            with self.subTest(house=key, heading=heading):
                self.assertLessEqual(len(model["placements"]) * 10, len(model["near"]["placements"]))

    def test_a_missing_block_is_caught(self):
        model = copy.deepcopy(self.models[("cottage", 0)])
        model["placements"] = [p for p in model["placements"] if p["part"] != "far_walls"]
        self.assertTrue(any("has no far block" in f for f in far.far_faults(model)))

    def test_a_block_too_tall_is_caught(self):
        self.assertTrue(any("far block runs" in f for f in far.far_faults(_moved(self.models[("cottage", 0)], "far_walls", 1.0))))

    def test_a_roof_off_its_height_is_caught(self):
        self.assertTrue(any("far roof" in f for f in far.far_faults(_moved(self.models[("block2x2", 0)], "far_roof", 0.05))))

    def test_a_gap_between_walls_and_roof_is_caught(self):
        model = copy.deepcopy(self.models[("block2x2", 0)])
        self.assertTrue(any(p["key"].endswith("-under") for p in model["placements"]))
        model["placements"] = [p for p in model["placements"] if not p["key"].endswith("-under")]
        self.assertTrue(any("is open above" in f for f in far.far_faults(model)))

    def test_a_roof_reaching_past_the_house_is_caught(self):
        model = copy.deepcopy(self.models[("cottage", 0)])
        for p in model["placements"]:
            if p["part"] == "far_roof" and p["shape"] == "prism":
                p["size"][2] += 4.0
        self.assertTrue(any("reaches past the house" in f for f in far.far_faults(model)))

    def test_a_flat_roof_off_its_parapet_is_caught(self):
        self.assertTrue(any("far roof" in f for f in far.far_faults(_moved(self.models[("fornost", 0)], "far_roof", 1.0))))

    def test_a_lost_flat_roof_is_caught(self):
        model = copy.deepcopy(self.models[("fornost", 0)])
        model["placements"] = [p for p in model["placements"] if p["part"] != "far_roof"]
        self.assertTrue(any("has no far roof" in f for f in far.far_faults(model)))

    def test_a_block_outside_the_house_is_caught(self):
        model = copy.deepcopy(self.models[("cottage", 0)])
        block = copy.deepcopy(next(p for p in model["placements"] if p["part"] == "far_walls"))
        block["local"]["origin"] = [block["local"]["origin"][0] + 100.0, *block["local"]["origin"][1:]]
        model["placements"].append(block)
        self.assertTrue(any("outside the house" in f for f in far.far_faults(model)))

    def test_a_lost_entrance_is_caught(self):
        model = copy.deepcopy(self.models[("cottage", 0)])
        model["placements"] = [p for p in model["placements"] if not p["source"].get("near", "").endswith("/leaf")]
        self.assertTrue(any("entrance is missing" in f for f in far.far_faults(model)))

    def test_a_lost_chimney_is_caught(self):
        model = copy.deepcopy(self.models[("cottage", 0)])
        self.assertTrue(any(p["part"] == "chimney" for p in model["placements"]))
        model["placements"] = [p for p in model["placements"] if p["part"] != "chimney"]
        self.assertIn("the chimney is missing at distance", far.far_faults(model))


if __name__ == "__main__":
    unittest.main()
