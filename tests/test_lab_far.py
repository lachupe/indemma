# tier: fast
import copy
import dataclasses
import unittest

from tools.house_lab import far, plan, town


def _houses():
    fixtures = {**plan.fixtures(), **town.fixtures()}
    return {k: f for k, f in fixtures.items() if not k.startswith("fail-") and f.rooms}


def _moved(model: dict, part: str, dy: float) -> dict:
    out = copy.deepcopy(model)
    p = next(p for p in out["placements"] if p["part"] == part)
    p["local"]["origin"] = [p["local"]["origin"][0], p["local"]["origin"][1] + dy, p["local"]["origin"][2]]
    return out


def _relative(hull: tuple, p: dict) -> tuple[list, list]:
    points, faces = hull
    return [[q[i] - p["local"]["origin"][i] for i in range(3)] for q in points], faces


def _ends(end: str) -> plan.Fixture:
    return dataclasses.replace(plan.fixtures()["cottage"], roof_ends=end)


class FarModel(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.houses = _houses()
        cls.models = {(k, 0): far.far_model(f, 0) for k, f in cls.houses.items()}

    def test_every_house_has_a_far_model_true_to_its_shape(self):
        for (key, heading), model in self.models.items():
            with self.subTest(house=key, heading=heading):
                self.assertEqual(far.far_faults(model), [])

    def test_the_far_model_is_a_tenth_of_the_pieces_or_fewer(self):
        for (key, heading), model in self.models.items():
            with self.subTest(house=key, heading=heading):
                self.assertLessEqual(len(model["placements"]) * 10, len(model["near"]["placements"]))

    def test_a_stepped_house_without_a_roof_has_a_far_block_for_every_part(self):
        for name, rooms in (("a wide room under a narrow one", (plan.room("g", 0, 0, 32, 16), plan.room("t", 0, 0, 16, 16, 1))),
                            ("a wide room under a tall one", (plan.room("a", 0, 0, 32, 16), plan.room("b", 0, 0, 16, 16, 1, levels=2)))):
            with self.subTest(house=name):
                stepped = plan.Fixture("stepped", name, rooms=rooms, family="castle", roof="battlements", size=(plan.P.q(32), plan.P.q(16)))
                self.assertEqual(far.far_faults(far.far_model(stepped)), [])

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
        roof = model["near"]["roof"]
        for p in model["placements"]:
            if p["part"] == "far_roof":
                f = next(f for f in roof["fields"] if f["key"] == p["source"]["field"])
                low = min(far.H.at(far.top_plane(roof, f), *q) for q in f["poly"])
                p["points"], p["faces"] = _relative(far.field_solid(roof, f, low + 0.3), p)
        self.assertTrue(any("is open above" in f for f in far.far_faults(model)))

    def test_one_roof_stands_on_one_floor_and_stops_at_its_gable_walls(self):
        model = self.models[("mages", 0)]
        roof = model["near"]["roof"]
        for r in roof["ranges"]:
            solids = [p for p in model["placements"] if p["part"] == "far_roof" and p["key"].startswith(f"far/{r['key']}/")]
            self.assertEqual(len({round(min(q[1] + p["local"]["origin"][1] for q in p["points"]), 3) for p in solids}), 1)
            self.assertTrue(far.gable_cuts(roof, r))

    def test_a_step_at_the_ridge_is_caught(self):
        model = copy.deepcopy(self.models[("mages", 0)])
        roof = model["near"]["roof"]
        p = next(p for p in model["placements"] if p["part"] == "far_roof")
        f = next(f for f in roof["fields"] if f["key"] == p["source"]["field"])
        p["points"], p["faces"] = _relative(far.field_solid(roof, f, far.range_floor(roof, f["range"]) - 0.3), p)
        self.assertTrue(any("steps at the ridge" in f for f in far.far_faults(model)))

    def test_a_far_roof_past_its_gable_wall_is_caught(self):
        model = copy.deepcopy(self.models[("mages", 0)])
        roof = model["near"]["roof"]
        p = next(p for p in model["placements"] if p["part"] == "far_roof")
        f = next(f for f in roof["fields"] if f["key"] == p["source"]["field"])
        whole = far.H.column([tuple(q) for q in f["poly"]], (far.range_floor(roof, f["range"]), 0.0, 0.0), [far.top_plane(roof, f)])
        p["points"], p["faces"] = _relative(whole, p)
        self.assertTrue(any("past its gable wall" in f for f in far.far_faults(model)))

    def test_a_roof_reaching_past_the_house_is_caught(self):
        model = copy.deepcopy(self.models[("cottage", 0)])
        p = next(p for p in model["placements"] if p["part"] == "far_roof")
        p["local"]["origin"] = [p["local"]["origin"][0] + 20.0, *p["local"]["origin"][1:]]
        self.assertTrue(any("reaches past the house" in f for f in far.far_faults(model)))

    def test_every_roof_end_has_its_far_solid(self):
        for end in ("hip", "half"):
            with self.subTest(end=end):
                model = far.far_model(_ends(end))
                self.assertEqual(far.far_faults(model), [])
                ends = [p for p in model["placements"] if p["part"] == "far_roof" and f"/{end}-" in p["key"]]
                self.assertTrue(ends)
                model["placements"] = [p for p in model["placements"] if p not in ends]
                self.assertTrue(any("has no far roof" in f for f in far.far_faults(model)))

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
