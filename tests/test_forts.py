import json
import os
import re
import unittest

from bake.inputs import hand_layers
from tools.house_lab import forts, part_mesh

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def loaded(*path):
    with open(os.path.join(ROOT, "data", *path), encoding="utf-8") as handle:
        return json.load(handle)


def gates(spec):
    if isinstance(spec, dict):
        if "gate" in spec:
            yield spec
        for value in spec.values():
            yield from gates(value)
    elif isinstance(spec, list):
        for value in spec:
            yield from gates(value)


class Forts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.spec = loaded("house_kit", "forts.json")["places"]
        cls.pieces = loaded("house_kit", "parts.json")["pieces"]
        cls.made = forts.made()

    def test_the_drawn_file_is_what_the_places_say(self):
        self.assertEqual(loaded("house_kit", "outer", "forts.json"), json.loads(json.dumps(self.made)))

    def test_fort_plans_never_target_rejected_spaces(self):
        spaces = loaded("overlays", "layout_hand.json")["spaces"]
        for key in self.spec:
            space = key.partition("|")[0]
            self.assertNotEqual(spaces.get(space, {}).get("state"), "rejected", key)

    def test_each_place_quotes_the_words_it_is_built_from(self):
        for space, spec in self.spec.items():
            self.assertTrue(spec["from"], space)

    def test_each_shape_is_drawn_as_it_was_modelled(self):
        for space, spec in self.spec.items():
            for shape in spec["shapes"]:
                piece = self.pieces[forts.part_of(shape["file"])]
                low, high = part_mesh.bounds(forts.mesh_of(shape["file"]))
                self.assertEqual(piece["files"], ["fort/" + shape["file"]], space)
                for made, a, b in zip(piece["made"], low, high, strict=True):
                    self.assertAlmostEqual(made, float(b - a), delta=0.002, msg=shape["file"])

    def test_a_farther_level_never_holds_more(self):
        for space, plan in self.made["spaces"].items():
            near, middle, far = forts.triangles(plan["placements"])
            self.assertTrue(near >= middle >= far > 0, (space, near, middle, far))
            self.assertLess(far, near * 0.6, space)

    def test_only_the_plinth_reaches_under_the_doorstep(self):
        for space, row in self.made["spaces"].items():
            if row.get("gem"):
                continue
            standing = [piece for piece in row["placements"] if piece["part"] != "plinth"]
            self.assertGreaterEqual(forts.box_of(standing)[0][1], -0.05, space)
            self.assertLess(row["low"][1], -0.5, space)

    def test_a_doorstep_lies_before_its_shape(self):
        for space, row in self.made["spaces"].items():
            if "door_foot" in row:
                foot, low, size = row["door_foot"], row["low"], row["size"]
                self.assertTrue(low[2] - 0.5 <= foot[2] <= low[2] + size[2] * 0.25, space)

    def test_every_gate_stands_in_a_wall(self):
        for space, spec in self.spec.items():
            for block in gates(spec["shapes"]):
                gate, box = block["gate"], block["box"]
                wide = box[1] - box[0] if gate["side"] in ("north", "south") else box[3] - box[2]
                self.assertGreater(wide, gate["wide"] + 2.0, space)
                self.assertGreater(block["high"], gate["tall"] + 0.6, space)

    def test_a_brick_watchtower_has_one_door_and_wood_above_its_brick(self):
        towers = [shape for spec in self.spec.values() for shape in spec["shapes"] if shape["kind"] == "brick_watchtower"]
        self.assertTrue(towers)
        for shape in towers:
            surfaces = {each["surface"]: each["vertices"] for each in part_mesh.read(forts.FOLDER / (shape["file"] + ".glb"))}
            leaves = [row for plan in self.made["spaces"].values() for row in plan["placements"] if row["key"] == "door/" + shape["file"]]
            self.assertEqual(len(leaves), 1, shape["file"])
            self.assertLess(surfaces["body"][:, 1].max(), shape["high"] + 0.3, shape["file"])
            self.assertGreater(surfaces["accent"][:, 1].max(), shape["high"] + 7.0, shape["file"])
            left, right = shape["base"]
            self.assertLess(left + shape["door"]["wide"] / 2, 0.0, shape["file"])
            self.assertGreater(right - shape["door"]["wide"] / 2, 0.0, shape["file"])

    def test_no_place_tells_of_a_hidden_way(self):
        for space, spec in self.spec.items():
            self.assertIsNone(re.search(r"\b(secret|hidden|flagstone|trap ?door)\b", json.dumps(spec), re.I), space)

    def test_a_gem_that_is_a_plan_has_one_and_every_gem_plan_its_gem(self):
        gems = {row["space"]: row for row in hand_layers.gems() if row.get("plan")}
        plans = {space: plan for space, plan in self.made["spaces"].items() if plan.get("gem")}
        self.assertEqual(set(gems), set(plans))
        for space, plan in plans.items():
            for at, size in ((0, 0), (2, 1)):
                self.assertLessEqual(plan["size"][at], gems[space]["size"][size] + 1.5, space)


if __name__ == "__main__":
    unittest.main()
