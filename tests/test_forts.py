import json
import os
import re
import unittest

from bake.inputs import hand_layers
from tools.house_lab import forts

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def loaded(*path):
    with open(os.path.join(ROOT, "data", *path), encoding="utf-8") as handle:
        return json.load(handle)


class Forts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.spec = loaded("house_kit", "forts.json")["places"]
        cls.made = forts.made()

    def test_the_drawn_file_is_what_the_places_say(self):
        self.assertEqual(loaded("house_kit", "outer", "forts.json"), json.loads(json.dumps(self.made)))

    def test_each_place_quotes_the_words_it_is_built_from(self):
        for space, spec in self.spec.items():
            self.assertTrue(spec["from"], space)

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
            self.assertGreaterEqual(forts.box_of(standing)[0][1], -0.1, space)
            self.assertLess(row["low"][1], 0.0, space)

    def test_every_gate_stands_in_a_wall(self):
        for space, spec in self.spec.items():
            for piece in spec["blocks"]:
                gate = piece.get("gate")
                if gate:
                    wide = piece["size"][0 if gate["side"] in ("north", "south") else 1]
                    self.assertGreater(wide, gate["wide"] + 2.0, space)
                    self.assertGreater(piece["high"], gate["tall"] + 1.0, space)

    def test_a_parapet_lets_a_walker_look_out(self):
        self.assertLess(forts.BREAST, 1.1)
        self.assertLess(forts.BREAST + forts.MERLON, 1.6)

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
